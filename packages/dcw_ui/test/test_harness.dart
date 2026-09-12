import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Wraps a widget in the real app theme, so a test exercises the same tokens
/// production does rather than Flutter's defaults.
Widget harness(
  Widget child, {
  Brightness brightness = Brightness.light,
  double textScale = 1.0,
}) {
  return MaterialApp(
    theme: brightness == Brightness.light ? DcwTheme.light() : DcwTheme.dark(),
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
