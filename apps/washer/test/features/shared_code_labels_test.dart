import 'package:dcw_core/dcw_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:washer/features/earnings/payout_status_label.dart';
import 'package:washer/features/status/status_screen.dart';
import 'package:washer/src/l10n/app_strings.dart';
import 'package:washer/src/l10n/app_strings_en.dart';
import 'package:washer/src/l10n/app_strings_hi.dart';

/// The copy that used to live on shared models, checked in both languages.
///
/// See the customer app's twin of this file, and DECISIONS.md D116.
void main() {
  final catalogues = {'en': AppStringsEn(), 'hi': AppStringsHi()};

  void forEachLanguage(void Function(String tag, AppStrings s) body) {
    catalogues.forEach(body);
  }

  group('payout status', () {
    test('every status the payouts table uses has a label', () {
      forEachLanguage((tag, s) {
        for (final status in [
          'pending',
          'processing',
          'processed',
          'reversed',
          'failed',
        ]) {
          expect(payoutStatusLabel(s, status), isNotEmpty, reason: tag);
          expect(payoutStatusLabel(s, status), isNot(status), reason: tag);
        }
      });
    });

    test('a washer can tell queued from paid at a glance', () {
      forEachLanguage((tag, s) {
        final distinct = [
          'pending',
          'processing',
          'processed',
          'reversed',
          'failed',
        ].map((status) => payoutStatusLabel(s, status)).toSet();
        expect(distinct, hasLength(5), reason: tag);
      });
    });

    test('an unknown status shows itself', () {
      // A washer asking where their money is can quote the raw word to
      // support. "Unknown" tells nobody anything.
      expect(payoutStatusLabel(catalogues['en']!, 'on_hold'), 'on_hold');
    });
  });

  group('washer status', () {
    test('every blocked state says something, in both languages', () {
      forEachLanguage((tag, s) {
        for (final status in WasherStatus.values) {
          if (status == WasherStatus.active) continue;
          final (headline, detail) = blockedCopy(s, status);
          expect(headline, isNotEmpty, reason: '$tag: ${status.name}');
          expect(detail, isNotEmpty, reason: '$tag: ${status.name}');
        }
      });
    });

    test('and says something different for each', () {
      // "You cannot work" is useless: a washer needs to know whether to wait,
      // act, or call someone.
      forEachLanguage((tag, s) {
        final seen = WasherStatus.values
            .where((status) => status != WasherStatus.active)
            .map((status) => blockedCopy(s, status).toString())
            .toSet();
        expect(seen, hasLength(4), reason: tag);
      });
    });

    test('an active washer has nothing to be told', () {
      expect(blockedCopy(catalogues['en']!, WasherStatus.active), ('', ''));
    });
  });
}
