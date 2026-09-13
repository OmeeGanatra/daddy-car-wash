import 'dart:io';

import 'package:dcw_lints/dcw_lints.dart';
import 'package:test/test.dart';

void main() {
  late Directory temp;

  setUp(() => temp = Directory.systemTemp.createTempSync('dcw_copy'));
  tearDown(() => temp.deleteSync(recursive: true));

  /// Writes [source] where the check looks, and returns what it found.
  List<DesignSystemViolation> check(String source) {
    final dir = Directory('${temp.path}/packages/dcw_data/lib/src/models')
      ..createSync(recursive: true);
    final file = File('${dir.path}/model.dart')..writeAsStringSync(source);
    return const SharedCopyCheck().scanFile(file.path);
  }

  group('what is copy', () {
    test('a switch of sentences', () {
      final found = check('''
class Booking {
  String get statusLabel => switch (status) {
    'a' => 'Not submitted',
    _ => 'Awaiting payment',
  };
}
''');
      expect(found, hasLength(1));
      expect(found.single.rule, 'dcw_no_copy_in_shared_code');
    });

    test('a single capitalised word', () {
      // Status chips are one word each, and each one is a different word in
      // the other language.
      expect(check("class A { String get l => 'Queued'; }"), hasLength(1));
    });

    test('a unit set off from its value by a space', () {
      // "45 min" is prose. The min is मिनट in Hindi.
      expect(
        check(r"class A { String get d => '$minutes min'; }"),
        hasLength(1),
      );
    });

    test('a word wrapped around an interpolated value', () {
      expect(
        check(r"class A { String get s => 'near $landmark'; }"),
        hasLength(1),
      );
    });

    test('a sentence carried out in a record', () {
      // How the cancellation copy escaped the first sweep: the member returned
      // (int, String) rather than String.
      expect(
        check("class A { (int, String) t() => (1, 'Free cancellation.'); }"),
        hasLength(1),
      );
    });

    test('one report per member, not one per arm', () {
      final found = check('''
class A {
  String get l => switch (x) {
    1 => 'One thing',
    2 => 'Another thing',
    _ => 'A third thing',
  };
}
''');
      expect(found, hasLength(1));
    });
  });

  group('what is not copy', () {
    test('a message key', () {
      expect(check("class A { String get k => 'errorNotFound'; }"), isEmpty);
    });

    test('a wire value', () {
      expect(check("class A { String get w => 'job_earning'; }"), isEmpty);
    });

    test('a composed identifier', () {
      // No space: the text runs straight into its value, which is how a code
      // is built and not how a sentence is written.
      expect(check(r"class A { String get c => 'booking:$id'; }"), isEmpty);
      expect(check(r"class A { String get c => 'validation.$f'; }"), isEmpty);
      expect(check(r"class A { String get c => '${rate}x'; }"), isEmpty);
    });

    test('pure interpolation', () {
      expect(check(r"class A { String get v => '$make $model'; }"), isEmpty);
    });

    test('a symbol', () {
      expect(check(r"class A { String get g => '${bps ~/ 100}%'; }"), isEmpty);
    });

    test('toString, which only a debugger reads', () {
      expect(
        check(r"class A { @override String toString() => 'Ok($value)'; }"),
        isEmpty,
      );
    });

    test('a member that returns something other than a String', () {
      expect(check("class A { int get n => 'x'.length; }"), isEmpty);
    });

    test('a waiver with a reason', () {
      expect(
        check('''
class A {
  String get algorithm =>
      // dcw-lint-ignore: dcw_no_copy_in_shared_code — JWT algorithm name,
      // a wire value that happens to be spelled in capitals.
      'HS256';
}
'''),
        isEmpty,
      );
    });
  });

  group('what is out of scope', () {
    test('an app, which is where copy belongs', () {
      final dir = Directory('${temp.path}/apps/customer/lib')
        ..createSync(recursive: true);
      final file = File('${dir.path}/screen.dart')
        ..writeAsStringSync("class A { String get l => 'Not submitted'; }");
      expect(const SharedCopyCheck().appliesTo(file.path), isFalse);
    });

    test('generated code', () {
      expect(
        const SharedCopyCheck().appliesTo(
          '/x/packages/dcw_data/lib/src/models/a.freezed.dart',
        ),
        isFalse,
      );
    });

    test('a fake, whose strings are fixtures', () {
      expect(
        const SharedCopyCheck().appliesTo(
          '/x/packages/dcw_data/lib/src/repositories/fakes.dart',
        ),
        isFalse,
      );
    });
  });
}
