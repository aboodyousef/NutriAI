/// High-level failure categories used by the Scanner presentation layer.
enum ScannerFailureType {
  permissionDenied,
  permissionRestricted,
  cameraUnavailable,
  cameraInitializationFailed,
  captureFailed,
  galleryFailed,
  unknown,
}

/// A recoverable Scanner failure with a user-safe message.
class ScannerException implements Exception {
  const ScannerException({required this.type, required this.message});

  final ScannerFailureType type;
  final String message;

  @override
  String toString() => 'ScannerException($type): $message';
}
