import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../../../shared/routing/app_routes.dart';
import '../../data/datasources/camera_data_source.dart';
import '../../domain/entities/meal_image.dart';
import '../../domain/exceptions/scanner_exception.dart';
import '../../domain/repositories/scanner_repository.dart';
import '../models/scanner_status.dart';

/// Presentation state and actions for the AI Food Scanner.
///
/// Camera and gallery work is delegated to use cases. The controller exposes a
/// read-only camera controller handle only so the preview widget can render the
/// live feed.
class ScannerController extends GetxController with WidgetsBindingObserver {
  ScannerController({
    required CameraDataSource cameraDataSource,
    required ScannerRepository repository,
  }) : _cameraDataSource = cameraDataSource,
       _repository = repository;

  final CameraDataSource _cameraDataSource;
  final ScannerRepository _repository;

  final Rx<ScannerStatus> status = ScannerStatus.initializing.obs;
  final Rxn<MealImage> selectedImage = Rxn<MealImage>();
  final RxnString message = RxnString();

  bool _isClosed = false;
  bool _isInitializingCamera = false;
  bool _releaseCameraOnNextPause = false;
  bool _resumeCameraOnNextActive = false;
  int _operation = 0;
  Worker? _imageReadyWorker;

  CameraController? get cameraController => _cameraDataSource.controller;

  bool get isCameraReady => cameraController?.value.isInitialized ?? false;

  bool get canCapture => status.value == ScannerStatus.ready && isCameraReady;

  bool get isBusy =>
      status.value == ScannerStatus.initializing ||
      status.value == ScannerStatus.processing;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _imageReadyWorker = ever<ScannerStatus>(status, (value) {
      if (value == ScannerStatus.imageReady) {
        _openMealAnalysis();
      }
    });
    unawaited(initializeCamera());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_isClosed) {
      return;
    }

    if (state == AppLifecycleState.resumed) {
      if (_resumeCameraOnNextActive) {
        _resumeCameraOnNextActive = false;
        if (!isCameraReady) {
          unawaited(initializeCamera());
        }
      }
      return;
    }

    if (state == AppLifecycleState.detached) {
      _releaseCameraOnNextPause = false;
      _releaseCameraInBackground();
      return;
    }

    // The gallery picker runs in another activity. Release the camera only
    // after this app is no longer visible, instead of blocking the picker
    // launch or tearing down while the activity is still on screen.
    if (_releaseCameraOnNextPause &&
        (state == AppLifecycleState.hidden ||
            state == AppLifecycleState.paused)) {
      _releaseCameraOnNextPause = false;
      _releaseCameraInBackground();
    }

    if (status.value == ScannerStatus.ready) {
      _resumeCameraOnNextActive = true;
      _releaseCameraInBackground();
    }
  }

  /// Prepares the camera and handles permission or availability failures.
  Future<void> initializeCamera() async {
    if (_isClosed || _isInitializingCamera) {
      return;
    }

    _isInitializingCamera = true;
    final operation = ++_operation;
    status.value = ScannerStatus.initializing;
    message.value = null;
    selectedImage.value = null;

    try {
      await _repository.initializeCamera();

      if (_isStale(operation)) {
        return;
      }

      status.value = ScannerStatus.ready;
    } on ScannerException catch (error) {
      if (_isStale(operation)) {
        return;
      }
      _applyFailure(error);
    } catch (_) {
      if (_isStale(operation)) {
        return;
      }
      _applyFailure(
        const ScannerException(
          type: ScannerFailureType.cameraInitializationFailed,
          message: 'We could not start the camera. Please try again.',
        ),
      );
    } finally {
      _isInitializingCamera = false;
    }
  }

  /// Captures a meal photo from the live preview.
  Future<void> capturePhoto() async {
    if (_isClosed || !canCapture) {
      return;
    }

    final operation = ++_operation;
    status.value = ScannerStatus.processing;
    message.value = null;

    try {
      final image = await _repository.capturePhoto();

      if (_isStale(operation)) {
        return;
      }

      // Publish the photo before releasing the camera. CameraX teardown can
      // take several seconds on a loaded device, and the UI must never stay
      // stuck on "Preparing Photo..." while that cleanup runs.
      selectedImage.value = image;
      status.value = ScannerStatus.imageReady;
      _releaseCameraInBackground();
    } on ScannerException catch (error) {
      if (_isStale(operation)) {
        return;
      }
      _releaseCameraInBackground();
      _applyFailure(error);
    } catch (_) {
      if (_isStale(operation)) {
        return;
      }
      _releaseCameraInBackground();
      _applyFailure(
        const ScannerException(
          type: ScannerFailureType.captureFailed,
          message:
              'We could not capture that photo. Please hold steady and try '
              'again.',
        ),
      );
    }
  }

  /// Opens the photo library. Cancellation restores the previous screen state.
  Future<void> pickFromGallery() async {
    if (_isClosed || isBusy) {
      return;
    }

    final previousStatus = status.value;
    final previousImage = selectedImage.value;
    final previousMessage = message.value;
    final operation = ++_operation;

    status.value = ScannerStatus.processing;
    message.value = null;
    _releaseCameraOnNextPause = true;

    try {
      // Do not tear the camera down before opening the picker. The picker
      // immediately backgrounds this activity, and waiting for CameraX to
      // unbind here only delays the picker while leaving the UI stuck on
      // "Preparing Photo...".
      final image = await _repository.pickFromGallery();
      _releaseCameraOnNextPause = false;

      if (_isStale(operation)) {
        return;
      }

      if (image == null) {
        if (previousStatus == ScannerStatus.ready && isCameraReady) {
          status.value = previousStatus;
          selectedImage.value = previousImage;
          message.value = previousMessage;
          return;
        }

        if (previousStatus == ScannerStatus.ready) {
          await initializeCamera();
          return;
        }

        status.value = previousStatus;
        selectedImage.value = previousImage;
        message.value = previousMessage;
        return;
      }

      selectedImage.value = image;
      status.value = ScannerStatus.imageReady;
      _releaseCameraInBackground();
    } on ScannerException catch (error) {
      _releaseCameraOnNextPause = false;
      if (_isStale(operation)) {
        return;
      }
      _releaseCameraInBackground();
      _applyFailure(error);
    } catch (_) {
      _releaseCameraOnNextPause = false;
      if (_isStale(operation)) {
        return;
      }
      _releaseCameraInBackground();
      _applyFailure(
        const ScannerException(
          type: ScannerFailureType.galleryFailed,
          message:
              'We could not open your photo library. Please check your '
              'gallery access and try again.',
        ),
      );
    }
  }

  /// Returns to the live camera after reviewing a photo.
  void scanAnotherMeal() {
    if (_isClosed || isBusy) {
      return;
    }

    selectedImage.value = null;
    message.value = null;
    unawaited(initializeCamera());
  }

  /// Retries camera initialization after a permission or hardware failure.
  void retryCamera() {
    if (_isClosed || isBusy) {
      return;
    }

    unawaited(initializeCamera());
  }

  /// Opens the Meal Analysis Results screen with the acquired photo.
  ///
  /// The [MealImage] is passed directly as a typed route argument so Results
  /// reads the exact same image without copying it into shared mutable state.
  void _openMealAnalysis() {
    final image = selectedImage.value;

    if (_isClosed || image == null) {
      return;
    }

    // The status change happens inside the capture and gallery try blocks.
    // Defer navigation to a microtask so a route error is surfaced as a real
    // navigation failure instead of being caught and rewritten as a scanner
    // failure.
    scheduleMicrotask(() {
      if (_isClosed ||
          status.value != ScannerStatus.imageReady ||
          !identical(selectedImage.value, image)) {
        return;
      }

      Get.toNamed<void>(
        AppRoutes.mealAnalysis,
        arguments: image,
        preventDuplicates: true,
      );
    });
  }

  bool _isStale(int operation) => _isClosed || operation != _operation;

  void _applyFailure(ScannerException error) {
    message.value = error.message;

    if (error.type == ScannerFailureType.permissionDenied ||
        error.type == ScannerFailureType.permissionRestricted) {
      status.value = ScannerStatus.permissionDenied;
      return;
    }

    if (error.type == ScannerFailureType.cameraUnavailable) {
      status.value = ScannerStatus.cameraUnavailable;
      return;
    }

    status.value = ScannerStatus.error;
  }

  void _releaseCameraInBackground() {
    unawaited(() async {
      try {
        await _repository.disposeCamera();
      } catch (error) {
        debugPrint(
          'ScannerController: camera disposal did not complete: $error',
        );
      }
    }());
  }

  @override
  void onClose() {
    _isClosed = true;
    _releaseCameraOnNextPause = false;
    _operation += 1;
    _imageReadyWorker?.dispose();
    _imageReadyWorker = null;
    WidgetsBinding.instance.removeObserver(this);
    _releaseCameraInBackground();
    super.onClose();
  }
}
