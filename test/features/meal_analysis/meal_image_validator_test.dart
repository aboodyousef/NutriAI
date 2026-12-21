import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:nutriai/features/meal_analysis/data/services/meal_image_validator.dart';
import 'package:nutriai/features/meal_analysis/domain/repositories/meal_image_validator.dart';
import 'package:nutriai/features/scanner/domain/entities/meal_image.dart';

const List<int> _pngHeader = <int>[
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0,
  0,
  0,
  0,
];

const List<int> _jpegHeader = <int>[0xFF, 0xD8, 0xFF, 0xE0, 0, 0, 0, 0];

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('nutriai_image_test');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  Future<File> writeFile(String name, List<int> bytes) async {
    final file = File('${tempDir.path}${Platform.pathSeparator}$name');
    await file.writeAsBytes(bytes);
    return file;
  }

  group('LocalMealImageValidator', () {
    test(
      'detects a PNG from its bytes even with a misleading extension',
      () async {
        final file = await writeFile('meal.jpg', _pngHeader);

        final validated = await const LocalMealImageValidator().validate(
          MealImage(path: file.path, source: MealImageSource.gallery),
        );

        expect(validated.mimeType, 'image/png');
        expect(validated.extension, 'png');
        expect(validated.sizeBytes, _pngHeader.length);
        expect(validated.source, MealImageSource.gallery);
      },
    );

    test('accepts JPEG bytes', () async {
      final file = await writeFile('meal.bin', _jpegHeader);

      final validated = await const LocalMealImageValidator().validate(
        MealImage(path: file.path, source: MealImageSource.camera),
      );

      expect(validated.mimeType, 'image/jpeg');
      expect(validated.extension, 'jpg');
      expect(validated.source, MealImageSource.camera);
    });

    test('rejects content that only claims to be an image', () async {
      final file = await writeFile('meal.png', 'not an image'.codeUnits);

      await expectLater(
        const LocalMealImageValidator().validate(
          MealImage(path: file.path, source: MealImageSource.gallery),
        ),
        throwsA(isA<MealImageValidationException>()),
      );
    });

    test('rejects an empty photo', () async {
      final file = await writeFile('empty.png', const <int>[]);

      await expectLater(
        const LocalMealImageValidator().validate(
          MealImage(path: file.path, source: MealImageSource.gallery),
        ),
        throwsA(isA<MealImageValidationException>()),
      );
    });

    test('rejects a photo above the configured size limit', () async {
      final file = await writeFile('large.png', _pngHeader);

      await expectLater(
        const LocalMealImageValidator(
          maxBytes: 4,
        ).validate(MealImage(path: file.path, source: MealImageSource.gallery)),
        throwsA(isA<MealImageValidationException>()),
      );
    });

    test('rejects a missing file without throwing a platform error', () async {
      await expectLater(
        const LocalMealImageValidator().validate(
          MealImage(
            path: '${tempDir.path}${Platform.pathSeparator}missing.png',
            source: MealImageSource.gallery,
          ),
        ),
        throwsA(isA<MealImageValidationException>()),
      );
    });

    test('rejects an empty path', () async {
      await expectLater(
        const LocalMealImageValidator().validate(
          const MealImage(path: '   ', source: MealImageSource.gallery),
        ),
        throwsA(isA<MealImageValidationException>()),
      );
    });
  });
}
