import 'dart:io';

import 'package:dcw_lints/dcw_lints.dart';
import 'package:test/test.dart';

void main() {
  late Directory temp;

  setUp(() => temp = Directory.systemTemp.createTempSync('dcw_lints'));
  tearDown(() => temp.deleteSync(recursive: true));

  /// Writes [source] to a file and returns the violations found in it.
  List<DesignSystemViolation> check(String source, {String name = 'screen'}) {
    final file = File('${temp.path}/$name.dart')..writeAsStringSync(source);
    return const DesignSystemCheck().scanFile(file.path);
  }

  group('colour detection', () {
    test('catches an implicit-const constructor call', () {
      // A syntactic parse sees this as a method invocation, not a constructor.
      // Missing this shape was a real bug in the first implementation.
      final found = check('const c = Color(0xFFFF0000);');
      expect(found, hasLength(1));
      expect(found.single.rule, 'dcw_no_raw_color');
    });

    test('catches an explicit const constructor call', () {
      expect(check('const c = const Color(0xFF00FF00);'), hasLength(1));
    });

    test('catches a new expression', () {
      expect(check('final c = new Color(0xFF00FF00);'), hasLength(1));
    });

    test('catches named constructors', () {
      expect(check('final c = Color.fromARGB(255, 1, 2, 3);'), hasLength(1));
      expect(check('final c = Color.fromRGBO(1, 2, 3, 1);'), hasLength(1));
    });

    test('catches the Material palette', () {
      expect(check('final c = Colors.red;'), hasLength(1));
      expect(check('final c = Colors.black54;'), hasLength(1));
    });

    test('reports the line it occurred on', () {
      final found = check('// one\n// two\nfinal c = Colors.red;\n');
      expect(found.single.line, 3);
    });

    test('carries a correction, not just a complaint', () {
      expect(
        check('final c = Colors.red;').single.correction,
        contains('context.colors'),
      );
    });
  });

  group('text style detection', () {
    test('catches TextStyle construction', () {
      final found = check('const t = TextStyle(fontSize: 12);');
      expect(found, hasLength(1));
      expect(found.single.rule, 'dcw_no_raw_text_style');
    });

    test('allows copyWith on an existing style', () {
      // Varying one property of a token is the sanctioned escape hatch.
      expect(
        check('final t = context.text.bodyMedium.copyWith(fontSize: 12);'),
        isEmpty,
      );
    });
  });

  group('waivers', () {
    const reason = 'an icon font glyph is not typography';

    test('a waiver with a reason silences its rule', () {
      expect(
        check(
          '// dcw-lint-ignore: dcw_no_raw_text_style — $reason\n'
          'const t = TextStyle(fontSize: 12);',
        ),
        isEmpty,
      );
    });

    test('a waiver only silences the rule it names', () {
      // Otherwise one waiver quietly covers a second, unrelated problem that
      // arrives on the same line six months later.
      final found = check(
        '// dcw-lint-ignore: dcw_no_raw_color — $reason\n'
        'const t = TextStyle(fontSize: 12);',
      );
      expect(found.single.rule, 'dcw_no_raw_text_style');
    });

    test('a waiver without a reason silences nothing', () {
      expect(
        check(
          '// dcw-lint-ignore: dcw_no_raw_text_style\n'
          'const t = TextStyle(fontSize: 12);',
        ),
        hasLength(1),
      );
    });

    test('a reason too short to be an argument silences nothing', () {
      expect(
        check(
          '// dcw-lint-ignore: dcw_no_raw_text_style — because\n'
          'const t = TextStyle(fontSize: 12);',
        ),
        hasLength(1),
      );
    });

    test('the reason may run past the line the waiver is on', () {
      expect(
        check(
          '// dcw-lint-ignore: dcw_no_raw_text_style — $reason,\n'
          '// and here is the rest of the argument for it.\n'
          'const t = TextStyle(fontSize: 12);',
        ),
        isEmpty,
      );
    });

    test('a waiver separated by a blank line does not reach', () {
      expect(
        check(
          '// dcw-lint-ignore: dcw_no_raw_text_style — $reason\n'
          '\n'
          'const t = TextStyle(fontSize: 12);',
        ),
        hasLength(1),
      );
    });
  });

  group('what must not be flagged', () {
    test('token usage', () {
      expect(check('final c = context.colors.brand;'), isEmpty);
    });

    test('an unrelated method call that happens to take a hex literal', () {
      expect(check('final x = compute(0xFFFF0000);'), isEmpty);
    });

    test('a lowercase identifier that is not a type', () {
      expect(check('final c = color(1);'), isEmpty);
    });

    test('a class whose name merely contains Color', () {
      expect(check('final c = ColorScheme.fromSeed(seedColor: x);'), isEmpty);
    });
  });

  group('exemptions', () {
    const checker = DesignSystemCheck();

    test('the design system itself defines the tokens', () {
      expect(checker.isExempt('/repo/packages/dcw_ui/lib/tokens.dart'), isTrue);
    });

    test('tests may assert against literal colours', () {
      expect(checker.isExempt('/repo/apps/customer/test/a_test.dart'), isTrue);
      expect(checker.isExempt('/repo/packages/x/lib/a_test.dart'), isTrue);
    });

    test('generated files are not hand-written', () {
      expect(checker.isExempt('/repo/lib/models.freezed.dart'), isTrue);
      expect(checker.isExempt('/repo/lib/models.g.dart'), isTrue);
    });

    test('vendored plugin sources are not ours to police', () {
      // Flutter symlinks plugin sources under ios/.symlinks, and their example
      // apps are full of raw colours. Scanning them produced a false positive
      // that failed a real build.
      expect(
        checker.isExempt(
          '/repo/apps/customer/ios/.symlinks/plugins/x/example/lib/main.dart',
        ),
        isTrue,
      );
      expect(checker.isExempt('/repo/apps/customer/ios/Pods/x/y.dart'), isTrue);
    });

    test('ordinary app code is not exempt', () {
      expect(
        checker.isExempt('/repo/apps/customer/lib/booking_screen.dart'),
        isFalse,
      );
    });
  });

  group('directory scanning', () {
    test('finds violations across a tree and sorts them', () {
      Directory('${temp.path}/lib').createSync();
      File(
        '${temp.path}/lib/b.dart',
      ).writeAsStringSync('final c = Colors.red;');
      File(
        '${temp.path}/lib/a.dart',
      ).writeAsStringSync('const t = TextStyle(fontSize: 1);');

      final found = const DesignSystemCheck().scanDirectories([temp.path]);
      expect(found, hasLength(2));
      expect(found.first.path, endsWith('a.dart'));
    });

    test('a missing directory is not an error', () {
      expect(
        const DesignSystemCheck().scanDirectories(['/nonexistent-path']),
        isEmpty,
      );
    });
  });
}
