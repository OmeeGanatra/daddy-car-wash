import 'dart:ui' as ui;

import 'package:customer/features/map/map_pins.dart';
import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final colors = DcwColors.light();

  /// Painting and decoding both wait on the real rasteriser, which the fake
  /// clock inside `testWidgets` never advances. Without `runAsync` these tests
  /// do not fail — they hang.
  Future<MapPin> pin(WidgetTester tester, {double ratio = 3}) async =>
      (await tester.runAsync(
        () => MapPin.paint(
          icon: Icons.home_rounded,
          fill: colors.brand,
          glyph: colors.onBrand,
          shadow: colors.scrim,
          devicePixelRatio: ratio,
        ),
      ))!;

  Future<ui.Image> decode(WidgetTester tester, MapPin painted) async =>
      (await tester.runAsync(() => decodeImageFromList(painted.bytes)))!;

  testWidgets('a pin is a PNG', (tester) async {
    // The bytes go straight to the platform as an image. A silently empty one
    // is the failure mode this whole class exists to avoid: Mapbox draws
    // nothing for an image it cannot decode and reports nothing either.
    final painted = await pin(tester);

    expect(painted.bytes, isNotEmpty);
    expect(
      painted.bytes.take(8),
      [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A],
      reason: 'PNG magic number',
    );
  });

  testWidgets('a pin decodes at the painted resolution', (tester) async {
    final painted = await pin(tester);
    final image = await decode(tester, painted);
    addTearDown(image.dispose);

    expect(image.width, (MapPin.diameter * 3).ceil());
    expect(image.height, (MapPin.diameter * 3).ceil());
  });

  testWidgets('iconSize brings the pin back to its logical size', (
    tester,
  ) async {
    // Painted at the device ratio and scaled back down, so the pin is crisp
    // rather than three times too big on a 3x phone.
    for (final ratio in [1.0, 2.0, 3.0]) {
      final painted = await pin(tester, ratio: ratio);
      final image = await decode(tester, painted);
      addTearDown(image.dispose);

      expect(
        image.width * painted.iconSize,
        closeTo(MapPin.diameter, 1),
        reason: 'at ${ratio}x',
      );
    }
  });

  testWidgets('a pin is actually drawn on', (tester) async {
    // A canvas that recorded nothing still encodes to a valid PNG of the right
    // size — transparent. The centre pixel is inside the filled circle.
    final painted = await pin(tester);
    final image = await decode(tester, painted);
    addTearDown(image.dispose);

    // Raw RGBA is toByteData's default, four bytes a pixel, alpha last.
    final pixels = (await tester.runAsync(image.toByteData))!;
    final middle = (image.height ~/ 2) * image.width + image.width ~/ 2;
    expect(
      pixels.getUint8(middle * 4 + 3),
      greaterThan(0),
      reason: 'the centre of the pin is opaque',
    );
  });
}
