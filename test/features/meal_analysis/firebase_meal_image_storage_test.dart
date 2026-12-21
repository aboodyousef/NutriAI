import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nutriai/features/meal_analysis/data/repositories/firebase_meal_image_storage.dart';
import 'package:nutriai/features/meal_analysis/domain/entities/validated_meal_image.dart';
import 'package:nutriai/features/meal_analysis/domain/repositories/meal_image_storage.dart';
import 'package:nutriai/features/scanner/domain/entities/meal_image.dart';

class _FakeMealImageObject implements MealImageObject {
  _FakeMealImageObject({this.urlError, this.deleteError});

  Object? urlError;
  Object? deleteError;
  int putCalls = 0;
  int deleteCalls = 0;
  String? path;

  @override
  Future<void> putFile(dynamic file, dynamic metadata) async {
    putCalls += 1;
  }

  @override
  Future<String> getDownloadURL() async {
    final failure = urlError;
    if (failure != null) {
      throw failure;
    }
    return 'https://example.com/meal.png';
  }

  @override
  Future<void> delete() async {
    deleteCalls += 1;
    final failure = deleteError;
    if (failure != null) {
      throw failure;
    }
  }
}

ValidatedMealImage _image() {
  return const ValidatedMealImage(
    path: '/tmp/meal.png',
    mimeType: 'image/png',
    extension: 'png',
    sizeBytes: 100,
    source: MealImageSource.camera,
  );
}

void main() {
  group('FirebaseMealImageStorage', () {
    test('deletes an uploaded object when the download URL fails', () async {
      final original = FirebaseException(
        plugin: 'firebase_storage',
        code: 'unavailable',
        message: 'offline',
      );
      final object = _FakeMealImageObject(urlError: original);
      final storage = FirebaseMealImageStorage(objectFactory: (_) => object);

      await expectLater(
        storage.upload(userId: 'user-1', image: _image()),
        throwsA(
          isA<MealImageStorageException>()
              .having(
                (error) => error.message,
                'message',
                contains('download link'),
              )
              .having((error) => error.cause, 'cause', same(original)),
        ),
      );

      expect(object.putCalls, 1);
      expect(object.deleteCalls, 1);
    });

    test('a cleanup failure does not replace the original URL error', () async {
      final original = FirebaseException(
        plugin: 'firebase_storage',
        code: 'unavailable',
        message: 'offline',
      );
      final object = _FakeMealImageObject(
        urlError: original,
        deleteError: StateError('cleanup failed'),
      );
      final storage = FirebaseMealImageStorage(objectFactory: (_) => object);

      await expectLater(
        storage.upload(userId: 'user-1', image: _image()),
        throwsA(
          isA<MealImageStorageException>().having(
            (error) => error.cause,
            'cause',
            same(original),
          ),
        ),
      );

      expect(object.deleteCalls, 1);
    });

    test('deletes only owned meal image paths', () async {
      final object = _FakeMealImageObject();
      final storage = FirebaseMealImageStorage(
        objectFactory: (path) {
          object.path = path;
          return object;
        },
      );

      await storage.deleteOwnedImage(
        userId: 'user-1',
        storagePath: 'meal_images/user-1/2026_meal.png',
      );

      expect(object.deleteCalls, 1);
      expect(object.path, 'meal_images/user-1/2026_meal.png');
    });

    test('ignores foreign and legacy image paths', () async {
      final object = _FakeMealImageObject();
      final storage = FirebaseMealImageStorage(
        objectFactory: (path) {
          object.path = path;
          return object;
        },
      );

      await storage.deleteOwnedImage(
        userId: 'user-1',
        storagePath: 'meal_images/user-2/2026_meal.png',
      );
      await storage.deleteOwnedImage(
        userId: 'user-1',
        storagePath: 'https://example.com/meal.png',
      );
      await storage.deleteOwnedImage(userId: 'user-1', storagePath: '');

      expect(object.deleteCalls, 0);
    });
  });
}
