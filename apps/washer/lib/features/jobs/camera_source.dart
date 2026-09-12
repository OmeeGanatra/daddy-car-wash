import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

/// Where a job photograph comes from.
///
/// An interface rather than a direct ImagePicker call so a widget test can
/// exercise the capture-and-upload path without a camera. Tests that stub this
/// are testing the gate logic, which is the part that can be wrong.
// A one-method interface on purpose: it exists to be swapped for a fake in
// tests, which a top-level function cannot be.
// ignore: one_member_abstracts
abstract interface class CameraSource {
  /// Bytes of a freshly taken photograph, or null if the washer backed out.
  Future<List<int>?> capture();
}

class ImagePickerCameraSource implements CameraSource {
  ImagePickerCameraSource([ImagePicker? picker])
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<List<int>?> capture() async {
    final file = await _picker.pickImage(
      source: ImageSource.camera,
      // Evidence, not art. A 4000px original is a slow upload on a patchy
      // connection at a customer's gate, and proves nothing more than this.
      maxWidth: 1600,
      imageQuality: 80,
    );
    if (file == null) return null;
    return file.readAsBytes();
  }
}

final Provider<CameraSource> cameraSourceProvider = Provider<CameraSource>(
  (ref) => ImagePickerCameraSource(),
);
