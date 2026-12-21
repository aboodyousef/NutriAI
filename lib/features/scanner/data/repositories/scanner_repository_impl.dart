import '../datasources/camera_data_source.dart';
import '../datasources/gallery_data_source.dart';
import '../../domain/entities/meal_image.dart';
import '../../domain/repositories/scanner_repository.dart';

/// Coordinates camera and gallery data sources behind the domain contract.
class ScannerRepositoryImpl implements ScannerRepository {
  const ScannerRepositoryImpl({
    required CameraDataSource cameraDataSource,
    required GalleryDataSource galleryDataSource,
  }) : _cameraDataSource = cameraDataSource,
       _galleryDataSource = galleryDataSource;

  final CameraDataSource _cameraDataSource;
  final GalleryDataSource _galleryDataSource;

  @override
  Future<void> initializeCamera() => _cameraDataSource.initialize();

  @override
  Future<MealImage> capturePhoto() async {
    final path = await _cameraDataSource.capturePhoto();

    return MealImage(path: path, source: MealImageSource.camera);
  }

  @override
  Future<MealImage?> pickFromGallery() async {
    final path = await _galleryDataSource.pickImage();

    if (path == null) {
      return null;
    }

    return MealImage(path: path, source: MealImageSource.gallery);
  }

  @override
  Future<void> disposeCamera() => _cameraDataSource.dispose();
}
