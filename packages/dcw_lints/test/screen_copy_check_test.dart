import 'dart:io';

import 'package:dcw_lints/dcw_lints.dart';
import 'package:test/test.dart';

void main() {
  late Directory temp;

  setUp(() => temp = Directory.systemTemp.createTempSync('dcw_screen'));
  tearDown(() => temp.deleteSync(recursive: true));

  /// Writes [source] into a screen and returns what the check found.
  List<DesignSystemViolation> check(String source) {
    const path = 'apps/customer/lib/features/home/home_screen.dart';
    final file = File('${temp.path}/$path')
      ..createSync(recursive: true)
      ..writeAsStringSync(source);
    return const ScreenCopyCheck().scanFile(file.path);
  }

  group('copy a reader reads', () {
    test('a literal handed to a widget', () {
      final found = check("Widget b() => const Text('Book a wash');");
      expect(found, hasLength(1));
      expect(found.single.rule, 'dcw_no_copy_in_screens');
      expect(found.single.snippet, contains('Book a wash'));
    });

    test('a switch of labels, which is how five step titles hid', () {
      // The exact shape of the bug: an enum extension returning English while
      // the ARB held all five translations. See DECISIONS.md D135.
      final found = check('''
extension on Step {
  String get title => switch (this) {
    Step.vehicle => 'Which car?',
    Step.review => 'Review and pay',
  };
}
''');
      expect(found, hasLength(2));
    });

    test('a word set off from a value by a space', () {
      // "45 min" is "45 मिनट". The space is what makes it prose.
      expect(check(r"String d(int m) => '$m min';"), hasLength(1));
    });

    test(
      'a Semantics label, which nobody looking at the screen would catch',
      () {
        final found = check(
          "Widget b() => const Semantics(label: 'Verification code');",
        );
        expect(found, hasLength(1));
      },
    );

    test('a single capitalised word', () {
      expect(check("Widget b() => const Text('Skip');"), hasLength(1));
    });
  });

  group('what is not copy', () {
    test('a widget key', () {
      expect(
        check("Widget b() => const Text('x', key: Key('Book Button'));"),
        isEmpty,
      );
    });

    test('an exception message, which only a stack trace shows', () {
      expect(
        check("void f() { throw StateError('Provider must be overridden'); }"),
        isEmpty,
      );
    });

    test('an asset path and a route', () {
      expect(check("const a = 'assets/images/splash.png';"), isEmpty);
      expect(check("const r = '/bookings/detail';"), isEmpty);
    });

    test('a wire value or a key', () {
      expect(check("const s = 'washer_en_route';"), isEmpty);
      expect(check("const k = 'bookStepVehicle';"), isEmpty);
    });

    test('an identifier run straight into its value', () {
      // No space, so it is a composed identifier rather than a sentence.
      expect(check(r"String f(String id) => 'booking:$id';"), isEmpty);
    });

    test('a date format pattern, which is intl grammar', () {
      expect(check("final f = DateFormat('EEE d MMM');"), isEmpty);
    });
  });

  group('where it looks', () {
    test('the generated catalogue is where copy belongs', () {
      expect(
        const ScreenCopyCheck().appliesTo(
          '/repo/apps/customer/lib/src/l10n/app_strings_en.dart',
        ),
        isFalse,
      );
    });

    test('a build-configuration error is read by a developer', () {
      // "Missing: DCW_SUPABASE_URL" is for whoever is running the build.
      expect(
        const ScreenCopyCheck().appliesTo(
          '/repo/apps/customer/lib/bootstrap.dart',
        ),
        isFalse,
      );
    });

    test('the design system is held to it too, having its own catalogue', () {
      expect(
        const ScreenCopyCheck().appliesTo(
          '/repo/packages/dcw_ui/lib/src/components/dcw_button.dart',
        ),
        isTrue,
      );
    });

    test('a package with no catalogue to reach is left to the shared rule', () {
      expect(
        const ScreenCopyCheck().appliesTo(
          '/repo/packages/dcw_data/lib/src/models/booking.dart',
        ),
        isFalse,
      );
    });

    test('tests are not screens', () {
      expect(
        const ScreenCopyCheck().appliesTo(
          '/repo/apps/customer/test/features/home_test.dart',
        ),
        isFalse,
      );
    });
  });

  test('a waiver with a reason is honoured', () {
    expect(
      check('''
// dcw-lint-ignore: dcw_no_copy_in_screens — the brand name is the same word
// in every language.
const name = 'Daddy Car Wash';
'''),
      isEmpty,
    );
  });

  test('a waiver without a reason is not', () {
    // A waiver has to be argued rather than pasted.
    expect(
      check('''
// dcw-lint-ignore: dcw_no_copy_in_screens — no
const name = 'Daddy Car Wash';
'''),
      hasLength(1),
    );
  });
}
