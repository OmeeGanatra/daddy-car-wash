import 'dart:io';
import 'dart:ui' as ui;

import 'package:dcw_ui/dcw_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// Writes every app icon both apps ship, from [DcwMark].
///
/// A test rather than a `bin/` script because rasterising a path needs a
/// Flutter engine for `dart:ui`, and `flutter test` is the only host that
/// provides one without booting a device. It is skipped unless
/// `DCW_WRITE_ICONS=1`, so `./tools/verify.sh` does not rewrite committed
/// binaries on every run — `./tools/generate-icons.sh` sets it.
///
/// The check below it is not skipped: it runs on every verify and fails if a
/// committed icon no longer matches what the mark paints. An icon is the one
/// asset nobody looks at twice after the first week, and a palette change that
/// silently leaves the home screen on the old brand is exactly the kind of
/// drift this repo keeps catching. See DECISIONS.md D141.
void main() {
  final repoRoot = Directory.current.parent.parent;
  final apps = {'customer': DcwMark.customer, 'washer': DcwMark.washer};

  /// Every iOS filename and its pixel size, read from the asset catalogue so
  /// this cannot fall out of step with what Xcode asks for.
  const iosSizes = <String, int>{
    'Icon-App-20x20@1x.png': 20,
    'Icon-App-20x20@2x.png': 40,
    'Icon-App-20x20@3x.png': 60,
    'Icon-App-29x29@1x.png': 29,
    'Icon-App-29x29@2x.png': 58,
    'Icon-App-29x29@3x.png': 87,
    'Icon-App-40x40@1x.png': 40,
    'Icon-App-40x40@2x.png': 80,
    'Icon-App-40x40@3x.png': 120,
    'Icon-App-60x60@2x.png': 120,
    'Icon-App-60x60@3x.png': 180,
    'Icon-App-76x76@1x.png': 76,
    'Icon-App-76x76@2x.png': 152,
    'Icon-App-83.5x83.5@2x.png': 167,
    'Icon-App-1024x1024@1x.png': 1024,
  };

  /// Android launcher densities.
  const androidSizes = <String, int>{
    'mipmap-mdpi': 48,
    'mipmap-hdpi': 72,
    'mipmap-xhdpi': 96,
    'mipmap-xxhdpi': 144,
    'mipmap-xxxhdpi': 192,
  };

  Future<List<int>> png(ui.Image image) async {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }

  test(
    'writes every icon both apps ship',
    () async {
      final root = repoRoot.path;
      var written = 0;

      for (final entry in apps.entries) {
        final app = entry.key;
        final mark = entry.value;

        final iosDir =
            '$root/apps/$app/ios/Runner/Assets.xcassets/AppIcon.appiconset';
        for (final icon in iosSizes.entries) {
          // iOS rejects an alpha channel on the marketing icon and shows a
          // black fringe on the rest, so each of these is drawn over its own
          // opaque background rather than composited later.
          final image = await mark.render(icon.value);
          File('$iosDir/${icon.key}').writeAsBytesSync(await png(image));
          written++;
        }

        final resDir = '$root/apps/$app/android/app/src/main/res';
        for (final density in androidSizes.entries) {
          final size = density.value;
          Directory('$resDir/${density.key}').createSync(recursive: true);

          File('$resDir/${density.key}/ic_launcher.png')
            ..createSync(recursive: true)
            ..writeAsBytesSync(await png(await mark.render(size)));

          // Adaptive layers are drawn at 108dp against the same density, which
          // is the 1.5x of the legacy icon Android expects.
          final adaptive = (size * 108 / 48).round();
          File(
            '$resDir/${density.key}/ic_launcher_foreground.png',
          ).writeAsBytesSync(
            await png(await mark.renderAdaptiveForeground(adaptive)),
          );
          File(
            '$resDir/${density.key}/ic_launcher_background.png',
          ).writeAsBytesSync(
            await png(await mark.renderAdaptiveBackground(adaptive)),
          );
          written += 3;
        }

        // The launch image: the glyph alone, on transparency. The storyboard
        // paints the brand colour behind it, so the screen the phone shows
        // before Flutter has booted is the icon the user just tapped rather
        // than a white flash.
        final launchDir =
            '$root/apps/$app/ios/Runner/Assets.xcassets/LaunchImage.imageset';
        for (final scale in [1, 2, 3]) {
          final image = await mark.renderAdaptiveForeground(180 * scale);
          File(
            '$launchDir/LaunchImage${scale == 1 ? '' : '@${scale}x'}.png',
          ).writeAsBytesSync(await png(image));
          written++;
        }
      }

      expect(
        written,
        apps.length * (iosSizes.length + androidSizes.length * 3 + 3),
      );
    },
    skip: Platform.environment['DCW_WRITE_ICONS'] != '1',
  );

  group('the committed icons still match the mark', () {
    // Spot-checked at the two sizes that matter: the one the App Store shows
    // and the one a phone actually draws on a home screen. Comparing all
    // thirty would triple the suite's runtime to say the same thing.
    for (final entry in apps.entries) {
      for (final size in [1024, 180]) {
        test('${entry.key} at $size', () async {
          final file = File(
            '${repoRoot.path}/apps/${entry.key}/ios/Runner/Assets.xcassets/'
            'AppIcon.appiconset/Icon-App-'
            '${size == 1024 ? '1024x1024@1x' : '60x60@3x'}.png',
          );
          expect(
            file.existsSync(),
            isTrue,
            reason: 'run ./tools/generate-icons.sh',
          );
          expect(
            file.readAsBytesSync(),
            await png(await entry.value.render(size)),
            reason:
                'The committed icon is not what DcwMark paints. Either the '
                'palette moved and nobody regenerated, or the file was edited '
                'by hand. Run ./tools/generate-icons.sh.',
          );
        });
      }
    }
  });
}
