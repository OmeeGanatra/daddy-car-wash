import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// A map pin, painted by us rather than taken from the style's sprite.
///
/// The sprite looked like the obvious source and is a trap. light-v11 carries
/// 119 icons, the names changed at v11 — `car-15` is now `car` — and `marker`
/// is a grey dot rather than a pin. An icon name the sprite has not got draws
/// nothing and throws nothing, so the map comes up correct and empty. Mapbox
/// can revise a style whenever it likes; these two images cannot vanish.
///
/// Painted at the device pixel ratio and drawn back down through `iconSize`,
/// so a pin is as crisp as the rest of the screen.
class MapPin {
  const MapPin._(this.bytes, this.iconSize);

  /// PNG bytes, ready for `PointAnnotationOptions.image`.
  final Uint8List bytes;

  /// What to pass as `iconSize` so the pin lands at [diameter] logical pixels.
  final double iconSize;

  /// Logical size of a pin on screen. Big enough to hit with a thumb, small
  /// enough that two of them 500 m apart are still two.
  static const diameter = 40.0;

  /// [fill] and [glyph] are semantic roles resolved by the caller, which has
  /// the theme; nothing here reaches for the palette.
  static Future<MapPin> paint({
    required IconData icon,
    required Color fill,
    required Color glyph,
    required Color shadow,
    required double devicePixelRatio,
  }) async {
    final side = diameter * devicePixelRatio;
    final centre = Offset(side / 2, side / 2);
    // Room inside the canvas for the ring and the shadow under it.
    final radius = side / 2 - 3 * devicePixelRatio;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final circle = Path()
      ..addOval(Rect.fromCircle(center: centre, radius: radius));

    // Pale maps and white buildings: without a shadow the pin dissolves into
    // whatever is under it.
    canvas
      ..drawShadow(circle, shadow, 2 * devicePixelRatio, false)
      ..drawPath(circle, Paint()..color = fill)
      ..drawPath(
        circle,
        Paint()
          ..color = glyph
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5 * devicePixelRatio,
      );

    final label = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        // dcw-lint-ignore: dcw_no_raw_text_style — an icon font glyph painted
        // onto a canvas is not typography: every property here is geometry or
        // the font the IconData names, and there is no token to inherit.
        style: TextStyle(
          fontSize: radius,
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          color: glyph,
        ),
      ),
    )..layout();
    label.paint(
      canvas,
      centre - Offset(label.width / 2, label.height / 2),
    );

    final image = await recorder.endRecording().toImage(
      side.ceil(),
      side.ceil(),
    );
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return MapPin._(
        data!.buffer.asUint8List(),
        1 / devicePixelRatio,
      );
    } finally {
      image.dispose();
    }
  }
}
