import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';

import '../../domain/exceptions/scanner_exception.dart';

/// Wraps the `camera` plugin so presentation code never manages camera
/// initialization, permissions, or resource cleanup directly.
class CameraDataSource {
  static const Duration _initializeTimeout = Duration(seconds: 10);
  static const Duration _captureTimeout = Duration(seconds: 15);
  static const Duration _disposeTimeout = Duration(seconds: 5);

  CameraController? _controller;
  Future<void>? _disposeFuture;
  int _generation = 0;

  /// The active controller used by the preview widget, if initialization
  /// completed successfully.
  CameraController? get controller => _controller;

  /// Starts the back camera, falling back to the first available camera.
  Future<void> initialize() async {
    // Wait for any teardown that is still in flight before binding a new
    // camera. CameraX does not tolerate overlapping bind/unbind operations.
    await dispose();

    final generation = ++_generation;
    CameraController? pendingController;

    try {
      final cameras = await availableCameras().timeout(_initializeTimeout);

      if (generation != _generation) {
        return;
      }

      if (cameras.isEmpty) {
        throw const ScannerException(
          type: ScannerFailureType.cameraUnavailable,
          message:
              'No camera is available on this device. Choose a meal photo '
              'from your gallery instead.',
        );
      }

      final camera = cameras.firstWhere(
        (candidate) => candidate.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      pendingController = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: false,
      );

      try {
        await pendingController.initialize().timeout(_initializeTimeout);
      } on TimeoutException {
        final controllerToDispose = pendingController;
        pendingController = null;

        // CameraController.dispose() waits for initialization to finish. Keep
        // the cleanup alive in the background instead of blocking the UI on a
        // camera that may never finish starting.
        unawaited(
          _enqueueDisposal(() => _disposeController(controllerToDispose)),
        );

        if (generation != _generation) {
          return;
        }

        throw const ScannerException(
          type: ScannerFailureType.cameraInitializationFailed,
          message:
              'The camera took too long to start. Try again, or choose a meal '
              'photo from your gallery.',
        );
      }

      if (generation != _generation) {
        final controllerToDispose = pendingController;
        pendingController = null;

        await _enqueueDisposal(() => _disposeController(controllerToDispose));
        return;
      }

      _controller = pendingController;
      pendingController = null;
    } on ScannerException {
      rethrow;
    } on CameraException catch (error) {
      final controllerToDispose = pendingController;
      pendingController = null;

      if (controllerToDispose != null) {
        await _enqueueDisposal(() => _disposeController(controllerToDispose));
      }

      if (generation != _generation) {
        return;
      }

      throw _mapCameraException(
        error,
        fallbackType: ScannerFailureType.cameraInitializationFailed,
        fallbackMessage: 'We could not start the camera. Please try again.',
      );
    } on TimeoutException {
      final controllerToDispose = pendingController;
      pendingController = null;

      if (controllerToDispose != null) {
        await _enqueueDisposal(() => _disposeController(controllerToDispose));
      }

      if (generation != _generation) {
        return;
      }

      throw const ScannerException(
        type: ScannerFailureType.cameraInitializationFailed,
        message:
            'The camera took too long to start. Try again, or choose a meal '
            'photo from your gallery.',
      );
    } catch (_) {
      final controllerToDispose = pendingController;
      pendingController = null;

      if (controllerToDispose != null) {
        await _enqueueDisposal(() => _disposeController(controllerToDispose));
      }

      if (generation != _generation) {
        return;
      }

      throw const ScannerException(
        type: ScannerFailureType.cameraInitializationFailed,
        message: 'We could not start the camera. Please try again.',
      );
    }
  }

  /// Takes a still photo and returns its local path.
  Future<String> capturePhoto() async {
    final controller = _controller;

    if (controller == null || !controller.value.isInitialized) {
      throw const ScannerException(
        type: ScannerFailureType.cameraUnavailable,
        message: 'The camera is not ready. Please try again.',
      );
    }

    try {
      final photo = await controller.takePicture().timeout(_captureTimeout);
      return photo.path;
    } on TimeoutException {
      throw const ScannerException(
        type: ScannerFailureType.captureFailed,
        message:
            'The camera took too long to take that photo. Please try again, '
            'or choose a meal photo from your gallery.',
      );
    } on CameraException catch (error) {
      throw _mapCameraException(
        error,
        fallbackType: ScannerFailureType.captureFailed,
        fallbackMessage:
            'We could not capture that photo. Please hold steady and try again.',
      );
    } catch (_) {
      throw const ScannerException(
        type: ScannerFailureType.captureFailed,
        message:
            'We could not capture that photo. Please hold steady and try again.',
      );
    }
  }

  /// Releases the camera and makes any in-flight initialization stale.
  Future<void> dispose() {
    _generation += 1;

    final controller = _controller;
    _controller = null;

    if (controller == null) {
      return _disposeFuture ?? Future<void>.value();
    }

    return _enqueueDisposal(() => _disposeController(controller));
  }

  /// Serializes camera teardown and bounds how long callers wait for it.
  Future<void> _enqueueDisposal(Future<void> Function() dispose) {
    final previousDisposal = _disposeFuture;

    final disposal = () async {
      if (previousDisposal != null) {
        try {
          await previousDisposal.timeout(_disposeTimeout);
        } catch (_) {
          // A previous teardown is already best-effort.
        }
      }

      await dispose();
    }();

    _disposeFuture = disposal;
    unawaited(
      disposal.whenComplete(() {
        if (identical(_disposeFuture, disposal)) {
          _disposeFuture = null;
        }
      }),
    );

    return disposal;
  }

  Future<void> _disposeController(CameraController controller) async {
    try {
      await controller.dispose().timeout(_disposeTimeout);
    } catch (error) {
      // The platform may already have released the camera. Do not let cleanup
      // errors mask the capture/initialization result shown to the user.
      debugPrint('CameraDataSource: camera disposal did not complete: $error');
    }
  }

  ScannerException _mapCameraException(
    CameraException error, {
    required ScannerFailureType fallbackType,
    required String fallbackMessage,
  }) {
    switch (error.code) {
      case 'CameraAccessDenied':
      case 'cameraPermission':
        return const ScannerException(
          type: ScannerFailureType.permissionDenied,
          message:
              'Camera access is required to scan your meal. Allow camera '
              'access and try again.',
        );
      case 'CameraAccessDeniedWithoutPrompt':
        return const ScannerException(
          type: ScannerFailureType.permissionDenied,
          message:
              'Camera access is turned off. Enable it in your device settings, '
              'then try again.',
        );
      case 'CameraAccessRestricted':
        return const ScannerException(
          type: ScannerFailureType.permissionRestricted,
          message:
              'Camera access is restricted on this device. You can still '
              'choose a meal photo from your gallery.',
        );
      case 'CameraNotFound':
      case 'cameraNotFound':
        return const ScannerException(
          type: ScannerFailureType.cameraUnavailable,
          message:
              'No camera is available on this device. Choose a meal photo '
              'from your gallery instead.',
        );
      default:
        return ScannerException(type: fallbackType, message: fallbackMessage);
    }
  }
}
