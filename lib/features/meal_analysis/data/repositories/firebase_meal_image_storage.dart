import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';

import 'package:nutriai/features/meal_analysis/domain/entities/validated_meal_image.dart';
import 'package:nutriai/features/meal_analysis/domain/repositories/meal_image_storage.dart';
import 'package:nutriai/features/meal_history/domain/repositories/meal_image_cleaner.dart';

/// The single Storage object operations used by one upload.
///
/// This seam lets the failure/cleanup sequence be tested without a live
/// Firebase app or network.
abstract interface class MealImageObject {
  Future<void> putFile(File file, SettableMetadata metadata);

  Future<String> getDownloadURL();

  Future<void> delete();
}

class _FirebaseMealImageObject implements MealImageObject {
  const _FirebaseMealImageObject(this._reference);

  final Reference _reference;

  @override
  Future<void> putFile(File file, SettableMetadata metadata) async {
    await _reference.putFile(file, metadata);
  }

  @override
  Future<String> getDownloadURL() => _reference.getDownloadURL();

  @override
  Future<void> delete() => _reference.delete();
}

/// Firebase Storage implementation scoped to `meal_images/{uid}/...`.
///
/// Object names are generated locally so user filenames cannot escape the
/// owner's folder. No API key, download token, or image bytes are logged.
class FirebaseMealImageStorage implements MealImageStorage, MealImageCleaner {
  FirebaseMealImageStorage({
    FirebaseStorage? storage,
    Uuid? uuid,
    MealImageObject Function(String path)? objectFactory,
  }) : _storage = storage,
       _uuid = uuid ?? const Uuid(),
       _objectFactory = objectFactory;

  final FirebaseStorage? _storage;
  final Uuid _uuid;
  final MealImageObject Function(String path)? _objectFactory;

  FirebaseStorage get _bucket => _storage ?? FirebaseStorage.instance;

  MealImageObject _object(String path) =>
      _objectFactory?.call(path) ?? _FirebaseMealImageObject(_bucket.ref(path));

  @override
  Future<UploadedMealImage> upload({
    required String userId,
    required ValidatedMealImage image,
  }) async {
    final owner = userId.trim();
    if (owner.isEmpty || owner.contains('/') || owner.contains('\\')) {
      throw const MealImageStorageException(
        'Sign in again before uploading a meal photo.',
      );
    }

    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final objectName = '${timestamp}_${_uuid.v4()}.${image.extension}';
    final path = 'meal_images/$owner/$objectName';
    final object = _object(path);

    try {
      await object.putFile(
        File(image.path),
        SettableMetadata(
          contentType: image.mimeType,
          cacheControl: 'public,max-age=31536000',
        ),
      );
    } on FirebaseException catch (error) {
      throw MealImageStorageException(
        'The meal photo could not be uploaded. Check your connection and try again.',
        cause: error,
      );
    } on FileSystemException catch (error) {
      throw MealImageStorageException(
        'The meal photo could not be read. Choose it again.',
        cause: error,
      );
    }

    try {
      final downloadUrl = await object.getDownloadURL();

      return UploadedMealImage(
        storagePath: path,
        downloadUrl: downloadUrl,
        mimeType: image.mimeType,
        sizeBytes: image.sizeBytes,
      );
    } on FirebaseException catch (error) {
      // putFile succeeded, so the object exists and would otherwise be
      // orphaned. Clean it up without masking the URL error.
      final removed = await _deleteAfterFailedUpload(object);
      final note = removed
          ? ''
          : ' The uploaded photo could not be removed automatically.';
      throw MealImageStorageException(
        'The meal photo was uploaded but its download link could not be '
        'created.$note',
        cause: error,
      );
    } catch (_) {
      await _deleteAfterFailedUpload(object);
      rethrow;
    }
  }

  Future<bool> _deleteAfterFailedUpload(MealImageObject object) async {
    try {
      await object.delete();
      return true;
    } catch (_) {
      // Best effort only: the original upload/URL error must win.
      return false;
    }
  }

  @override
  Future<void> delete(String storagePath) async {
    final path = storagePath.trim();
    if (path.isEmpty) {
      return;
    }

    try {
      await _object(path).delete();
    } on FirebaseException catch (error) {
      if (error.code == 'object-not-found') {
        return;
      }

      throw MealImageStorageException(
        'The meal photo could not be removed from Storage.',
        cause: error,
      );
    }
  }

  @override
  Future<void> deleteOwnedImage({
    required String userId,
    required String storagePath,
  }) async {
    final owner = userId.trim();
    final path = storagePath.trim();
    final prefix = 'meal_images/$owner/';

    if (owner.isEmpty ||
        owner.contains('/') ||
        owner.contains('\\') ||
        path.isEmpty ||
        !path.startsWith(prefix) ||
        path.contains('..') ||
        path.contains('\\')) {
      // Legacy local paths, download URLs, and foreign owners are ignored.
      return;
    }

    await delete(path);
  }
}
