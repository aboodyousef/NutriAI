import 'package:get/get.dart';

import '../../data/datasources/camera_data_source.dart';
import '../../data/datasources/gallery_data_source.dart';
import '../../data/repositories/scanner_repository_impl.dart';
import '../controllers/scanner_controller.dart';

/// Dependency registration for the Scanner feature.
class ScannerBinding extends Bindings {
  @override
  void dependencies() {
    final cameraDataSource = CameraDataSource();
    final repository = ScannerRepositoryImpl(
      cameraDataSource: cameraDataSource,
      galleryDataSource: GalleryDataSource(),
    );

    Get.lazyPut<ScannerController>(
      () => ScannerController(
        cameraDataSource: cameraDataSource,
        repository: repository,
      ),
    );
  }
}
