import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dcw_ui/src/tokens/dcw_colors.dart';
import 'package:flutter/painting.dart';

/// The Daddy Car Wash mark: a droplet with a clean gleam cut out of it.
///
/// One silhouette and one cut, because the size this has to survive is 40
/// logical pixels on a home screen, where anything with three elements turns
/// to mush. The droplet carries the product — water, a wash — and the gleam is
/// the finish being sold. No car: at 40px a car is a smudge, and the name is
/// sitting underneath the icon anyway.
///
/// Drawn rather than shipped as a bitmap so it cannot drift from
/// [DcwPalette]: the icons on both home screens and the brand in the app come
/// out of the same two constants, and regenerating is one command. See
/// DECISIONS.md D141.
class DcwMark {
  const DcwMark({required this.background, required this.foreground});

  /// The customer app: cyan on deep navy. Calm, premium, the thing you open
  /// on a sofa.
  static const customer = DcwMark(
    background: DcwPalette.navy900,
    foreground: DcwPalette.cyan500,
  );

  /// The washer app: inverted. A working tool, high-visibility, and instantly
  /// told apart from the customer app on a phone that has both — which is
  /// every phone in the office and every TestFlight build.
  static const washer = DcwMark(
    background: DcwPalette.cyan500,
    foreground: DcwPalette.navy900,
  );

  final Color background;
  final Color foreground;

  /// Paints the mark filling a [size] x [size] square.
  ///
  /// Full-bleed and square. iOS masks its own corners and Android's adaptive
  /// launcher masks whatever the device maker chose, so rounding it here would
  /// round it twice.
  void paint(Canvas canvas, double size) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size, size),
      Paint()..color = background,
    );
    paintGlyphOnly(canvas, size);
  }

  /// The droplet alone, on whatever is already there.
  ///
  /// Android's adaptive icon wants the shape on its own layer so the launcher
  /// can parallax it against the background, and the two layers are masked
  /// separately.
  void paintGlyphOnly(Canvas canvas, double size, {double scale = 1.0}) {
    final glyph = Paint()
      ..color = foreground
      ..isAntiAlias = true;

    // Proportions are all fractions of the canvas, so every size is the same
    // drawing rather than a resampled version of one.
    final cx = size * 0.5;
    final bulbR = size * 0.205 * scale;
    final cy = size * 0.575 + (size * 0.205 - bulbR) * 0.5;
    final apexY = cy - size * 0.415 * scale;

    // The gleam is punched in the background colour rather than drawn in a
    // lighter tint: two colours total means the icon survives being printed,
    // embroidered on a polo shirt, or rendered by a launcher that tints it.
    canvas
      ..drawPath(_droplet(cx, cy, bulbR, apexY), glyph)
      ..drawPath(
        _gleam(cx, cy, bulbR),
        Paint()
          ..color = background
          ..isAntiAlias = true,
      );
  }

  /// A teardrop: a circle for the bulb, two curves drawn up to a point.
  Path _droplet(double cx, double cy, double r, double apexY) {
    final rise = cy - apexY;
    return Path()
      ..moveTo(cx, apexY)
      // Out to the widest point on the right, then round the bottom.
      ..cubicTo(
        cx + r * 1.02,
        apexY + rise * 0.46,
        cx + r,
        cy - r * 0.42,
        cx + r,
        cy,
      )
      // Screen coordinates, so the default (clockwise) sweep from the
      // right-hand side is the bottom half.
      ..arcToPoint(Offset(cx - r, cy), radius: Radius.circular(r))
      ..cubicTo(
        cx - r,
        cy - r * 0.42,
        cx - r * 1.02,
        apexY + rise * 0.46,
        cx,
        apexY,
      )
      ..close();
  }

  /// The glint, high on the bulb's upper-left shoulder.
  ///
  /// A narrow tilted sliver, which is what light on a wet curved surface
  /// actually looks like. The first version of this was a fat crescent and it
  /// read as a bite taken out of the droplet — a highlight has to be thin
  /// enough that the eye reads it as light rather than as a hole.
  ///
  /// It thins away to nothing below about 40px, which is correct: what
  /// survives is the silhouette, and a silhouette is what an icon is.
  Path _gleam(double cx, double cy, double r) {
    final sliver = Path()
      ..addOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: r * 0.19,
          height: r * 0.60,
        ),
      );
    return sliver.transform(
      _rotateThenTranslate(
        radians: -_gleamTilt,
        // High and outboard, on the shoulder. Nearer the middle it stops
        // being light on a curve and becomes a seed in a fruit.
        dx: cx - r * 0.45,
        dy: cy - r * 0.54,
      ),
    );
  }

  /// Tilted off vertical so the glint follows the bulb's curve rather than
  /// sitting on it like a tally mark.
  static const _gleamTilt = 0.62;

  /// A 4x4 transform, column-major, the way `Path.transform` wants it.
  ///
  /// Built by hand rather than with `Matrix4`: that lives in `vector_math`,
  /// which this package does not depend on, and a rotation about the origin
  /// followed by a translation is twelve numbers.
  static Float64List _rotateThenTranslate({
    required double radians,
    required double dx,
    required double dy,
  }) {
    final c = math.cos(radians);
    final s = math.sin(radians);
    return Float64List.fromList(<double>[
      c, s, 0, 0, //
      -s, c, 0, 0, //
      0, 0, 1, 0, //
      dx, dy, 0, 1, //
    ]);
  }

  /// Renders the mark to PNG bytes at [size] x [size] device pixels.
  ///
  /// Needs a Flutter engine for `dart:ui`, which is why the generator that
  /// calls this runs under `flutter test`.
  Future<ui.Image> render(int size) async {
    final recorder = ui.PictureRecorder();
    paint(Canvas(recorder), size.toDouble());
    return recorder.endRecording().toImage(size, size);
  }

  /// The adaptive-icon foreground layer: the glyph on transparency.
  ///
  /// Scaled to sit inside Android's safe zone. A launcher may mask this to a
  /// circle that touches the middle 66% of the layer, so anything outside that
  /// is liable to be cut off.
  Future<ui.Image> renderAdaptiveForeground(int size) async {
    final recorder = ui.PictureRecorder();
    paintGlyphOnly(
      Canvas(recorder),
      size.toDouble(),
      scale: _adaptiveSafeScale,
    );
    return recorder.endRecording().toImage(size, size);
  }

  /// Android reserves the outer quarter of an adaptive layer for masking and
  /// parallax; 0.62 keeps the droplet inside the circle every launcher mask
  /// contains, with room to move.
  static const _adaptiveSafeScale = 0.62;

  /// A flat square of the background colour, for the adaptive background
  /// layer.
  Future<ui.Image> renderAdaptiveBackground(int size) async {
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawRect(
      Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
      Paint()..color = background,
    );
    return recorder.endRecording().toImage(size, size);
  }
}
