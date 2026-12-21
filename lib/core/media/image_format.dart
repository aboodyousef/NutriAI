/// Image formats accepted for meal photos.
class DetectedImageFormat {
  const DetectedImageFormat({required this.mimeType, required this.extension});

  final String mimeType;
  final String extension;
}

/// Detects an image format from its leading bytes.
///
/// Only formats accepted by the analysis provider and Storage pipeline are
/// recognized. File extensions alone are never trusted.
DetectedImageFormat? detectImageFormat(List<int> bytes) {
  if (_startsWith(bytes, const <int>[0xFF, 0xD8, 0xFF])) {
    return const DetectedImageFormat(mimeType: 'image/jpeg', extension: 'jpg');
  }

  if (_startsWith(bytes, const <int>[
    0x89,
    0x50,
    0x4E,
    0x47,
    0x0D,
    0x0A,
    0x1A,
    0x0A,
  ])) {
    return const DetectedImageFormat(mimeType: 'image/png', extension: 'png');
  }

  if (bytes.length >= 12 &&
      _ascii(bytes, 0, 4) == 'RIFF' &&
      _ascii(bytes, 8, 4) == 'WEBP') {
    return const DetectedImageFormat(mimeType: 'image/webp', extension: 'webp');
  }

  if (bytes.length >= 12 && _ascii(bytes, 4, 4) == 'ftyp') {
    final brand = _ascii(bytes, 8, 4);
    if (const <String>{'heic', 'heix', 'hevc', 'hevx'}.contains(brand)) {
      return const DetectedImageFormat(
        mimeType: 'image/heic',
        extension: 'heic',
      );
    }
    if (const <String>{'mif1', 'msf1'}.contains(brand)) {
      return const DetectedImageFormat(
        mimeType: 'image/heif',
        extension: 'heif',
      );
    }
  }

  return null;
}

bool _startsWith(List<int> bytes, List<int> signature) {
  if (bytes.length < signature.length) {
    return false;
  }

  for (var index = 0; index < signature.length; index++) {
    if (bytes[index] != signature[index]) {
      return false;
    }
  }

  return true;
}

String _ascii(List<int> bytes, int offset, int length) {
  if (bytes.length < offset + length) {
    return '';
  }

  return String.fromCharCodes(bytes.sublist(offset, offset + length));
}
