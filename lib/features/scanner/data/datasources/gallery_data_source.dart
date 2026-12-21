import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../domain/exceptions/scanner_exception.dart';

/// Wraps the `image_picker` plugin for gallery selection.
class GalleryDataSource {
  GalleryDataSource({ImagePicker? imagePicker})
    : _imagePicker = imagePicker ?? ImagePicker();

  final ImagePicker _imagePicker;

  /// Opens the photo library and returns the selected image path.
  ///
  /// Returns `null` when the user cancels the picker.
  Future<String?> pickImage() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
        maxWidth: 2048.0,
        requestFullMetadata: false,
      );

      return image?.path;
    } on PlatformException {
      throw const ScannerException(
        type: ScannerFailureType.galleryFailed,
        message:
            'We could not open your photo library. Please check your gallery '
            'access and try again.',
      );
    } catch (_) {
      throw const ScannerException(
        type: ScannerFailureType.galleryFailed,
        message:
            'We could not open your photo library. Please check your gallery '
            'access and try again.',
      );
    }
  }
}
