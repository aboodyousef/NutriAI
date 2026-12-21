/// High-level states for the Scanner screen.
enum ScannerStatus {
  /// The camera is being prepared.
  initializing,

  /// The live camera preview is ready for capture.
  ready,

  /// A capture or gallery selection is in progress.
  processing,

  /// A photo has been acquired and is ready for a future analysis step.
  imageReady,

  /// Camera permission was denied or restricted.
  permissionDenied,

  /// No usable camera exists on this device.
  cameraUnavailable,

  /// A recoverable failure occurred.
  error,
}
