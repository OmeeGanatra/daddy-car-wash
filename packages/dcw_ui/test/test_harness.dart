import 'package:dcw_ui/dcw_ui.dart';
import 'package:dcw_ui/src/l10n/dcw_strings_en.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Wraps a widget in the real app theme, so a test exercises the same tokens
/// production does rather than Flutter's defaults.
///
/// The catalogue delegate is here for the same reason the theme is: several of
/// these components read their own copy — a button's loading hint, a chip's
/// "why not" — and a harness without it exercises a configuration no app ships.
Widget harness(
  Widget child, {
  Brightness brightness = Brightness.light,
  double textScale = 1.0,
  Locale locale = const Locale('en'),
}) {
  return MaterialApp(
    theme: brightness == Brightness.light ? DcwTheme.light() : DcwTheme.dark(),
    locale: locale,
    localizationsDelegates: DcwStrings.localizationsDelegates,
    supportedLocales: DcwStrings.supportedLocales,
    home: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
      child: Scaffold(body: Center(child: child)),
    ),
  );
}

/// Asserts a widget meets the platform minimum tap target on both axes.
Future<void> expectMeetsTapTarget(WidgetTester tester, Finder finder) async {
  final size = tester.getSize(finder);
  expect(
    size.height,
    greaterThanOrEqualTo(DcwSize.minTapTarget),
    reason: 'height ${size.height} is below the 44pt minimum tap target',
  );
  expect(
    size.width,
    greaterThanOrEqualTo(DcwSize.minTapTarget),
    reason: 'width ${size.width} is below the 44pt minimum tap target',
  );
}

/// The English catalogue, for tests that need to name what a widget should
/// say without spelling the words out a second time.
final en = DcwStringsEn();
