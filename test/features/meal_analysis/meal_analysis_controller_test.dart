import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:nutriai/core/firebase/models/auth_user.dart';
import 'package:nutriai/features/auth/domain/entities/account_profile.dart';
import 'package:nutriai/features/auth/presentation/controllers/auth_controller.dart';
import 'package:nutriai/features/meal_analysis/domain/entities/food_nutrition_reference.dart';
import 'package:nutriai/features/meal_analysis/domain/entities/food_recognition_result.dart';
import 'package:nutriai/features/meal_analysis/domain/entities/recognized_food.dart';
import 'package:nutriai/features/meal_analysis/domain/entities/usda_food.dart';
import 'package:nutriai/features/meal_analysis/domain/entities/validated_meal_image.dart';
import 'package:nutriai/features/meal_analysis/domain/exceptions/food_recognition_exception.dart';
import 'package:nutriai/features/meal_analysis/domain/exceptions/food_reference_exception.dart';
import 'package:nutriai/features/meal_analysis/domain/repositories/food_recognition_provider.dart';
import 'package:nutriai/features/meal_analysis/domain/repositories/food_reference_repository.dart';
import 'package:nutriai/features/meal_analysis/domain/repositories/meal_image_storage.dart';
import 'package:nutriai/features/meal_analysis/domain/repositories/meal_image_validator.dart';
import 'package:nutriai/features/meal_analysis/presentation/controllers/meal_analysis_controller.dart';
import 'package:nutriai/features/meal_history/domain/entities/meal.dart';
import 'package:nutriai/features/meal_history/domain/repositories/meal_repository.dart';
import 'package:nutriai/features/scanner/domain/entities/meal_image.dart';

import '../../helpers/fake_auth_repository.dart';

class _FakeRecognitionProvider implements FoodRecognitionProvider {
  _FakeRecognitionProvider({this.result});

  FoodRecognitionResult? result;
  Object? error;
  int calls = 0;

  @override
  String get providerId => 'test-ai';

  @override
  String get modelId => 'test-model';

  @override
  String get promptVersion => 'test-prompt-v1';

  @override
  Future<FoodRecognitionResult> recognizeFoods(String imagePath) async {
    calls += 1;
    final failure = error;
    if (failure != null) {
      throw failure;
    }

    return result!;
  }
}

class _FakeReferenceRepository implements FoodReferenceRepository {
  List<UsdaFoodSummary> searchResults = const <UsdaFoodSummary>[];
  Map<String, UsdaFoodDetails> details = <String, UsdaFoodDetails>{};
  Object? searchError;
  int searchCalls = 0;
  int detailCalls = 0;
  Future<List<UsdaFoodSummary>> Function(String query)? onSearch;
  Future<UsdaFoodDetails?> Function(String fdcId)? onGetFood;

  @override
  Future<List<UsdaFoodSummary>> searchFoods(
    String query, {
    int pageSize = 8,
  }) async {
    searchCalls += 1;
    final failure = searchError;
    if (failure != null) {
      throw failure;
    }

    final handler = onSearch;
    if (handler != null) {
      return handler(query);
    }

    return searchResults;
  }

  @override
  Future<UsdaFoodDetails?> getFood(String fdcId) async {
    detailCalls += 1;
    final handler = onGetFood;
    if (handler != null) {
      return handler(fdcId);
    }

    return details[fdcId];
  }
}

class _FakeImageStorage implements MealImageStorage {
  int uploadCalls = 0;
  int deleteCalls = 0;
  String? deletedPath;
  Future<UploadedMealImage> Function()? onUpload;

  @override
  Future<UploadedMealImage> upload({
    required String userId,
    required ValidatedMealImage image,
  }) async {
    uploadCalls += 1;
    final handler = onUpload;
    if (handler != null) {
      return handler();
    }

    return const UploadedMealImage(
      storagePath: 'meal_images/user-1/meal.png',
      downloadUrl: 'https://example.com/meal.png',
      mimeType: 'image/png',
      sizeBytes: 100,
    );
  }

  @override
  Future<void> delete(String storagePath) async {
    deleteCalls += 1;
    deletedPath = storagePath;
  }
}

class _FakeImageValidator implements MealImageValidator {
  Object? error;

  @override
  Future<ValidatedMealImage> validate(MealImage image) async {
    final failure = error;
    if (failure != null) {
      throw failure;
    }

    return ValidatedMealImage(
      path: image.path,
      mimeType: 'image/png',
      extension: 'png',
      sizeBytes: 100,
      source: image.source,
    );
  }
}

class _FakeMealRepository implements MealRepository {
  int createCount = 0;
  Meal? lastCreated;
  Object? createError;
  Future<Meal> Function(Meal meal)? onCreate;

  @override
  Future<Meal> createMeal(Meal meal) async {
    createCount += 1;
    lastCreated = meal;
    final failure = createError;
    if (failure != null) {
      throw failure;
    }

    final handler = onCreate;
    if (handler != null) {
      return handler(meal);
    }

    return meal.copyWith(id: 'meal-$createCount');
  }

  @override
  Future<void> updateMeal(Meal meal) async {}

  @override
  Future<void> deleteMeal(String mealId) async {}

  @override
  Future<Meal?> getMealById(String mealId) async => null;

  @override
  Future<List<Meal>> getUserMeals({
    DateTime? start,
    DateTime? end,
    int limit = 50,
    DateTime? before,
    String? beforeId,
  }) async => const <Meal>[];

  @override
  Stream<List<Meal>> watchMealsForDay(DateTime day, {int limit = 200}) =>
      const Stream<List<Meal>>.empty();
}

FoodRecognitionResult _recognition({
  List<RecognizedFood> foods = const <RecognizedFood>[
    RecognizedFood(
      name: 'Grilled chicken breast',
      confidence: 0.9,
      quantity: 150,
      unit: 'g',
    ),
  ],
}) {
  return FoodRecognitionResult(
    foods: foods,
    visibleIngredients: const <String>['chicken', 'olive oil'],
    providerId: 'test-ai',
    modelId: 'test-model',
    promptVersion: 'test-prompt-v1',
    recognizedAt: DateTime(2026, 1, 2, 12),
  );
}

UsdaFoodDetails _chickenDetails() {
  return const UsdaFoodDetails(
    fdcId: '12345',
    description: 'Chicken breast, grilled',
    dataType: 'Foundation',
    nutrientsPer100Grams: FoodNutrientProfile(
      calories: 165,
      proteinGrams: 31,
      carbohydrateGrams: 0,
      fatGrams: 3.6,
    ),
  );
}

UsdaFoodDetails _riceDetails() {
  return const UsdaFoodDetails(
    fdcId: '999',
    description: 'Rice, cooked',
    dataType: 'Foundation',
    nutrientsPer100Grams: FoodNutrientProfile(
      calories: 130,
      proteinGrams: 2.7,
      carbohydrateGrams: 28,
      fatGrams: 0.3,
    ),
  );
}

UsdaFoodDetails _roastedChickenDetails() {
  return const UsdaFoodDetails(
    fdcId: 'manual-chicken',
    description: 'Chicken breast, roasted',
    dataType: 'Foundation',
    nutrientsPer100Grams: FoodNutrientProfile(
      calories: 170,
      proteinGrams: 32,
      carbohydrateGrams: 0,
      fatGrams: 4,
    ),
  );
}

UsdaFoodDetails _steamedRiceDetails() {
  return const UsdaFoodDetails(
    fdcId: 'manual-rice',
    description: 'Rice, steamed',
    dataType: 'Foundation',
    nutrientsPer100Grams: FoodNutrientProfile(
      calories: 135,
      proteinGrams: 2.8,
      carbohydrateGrams: 29,
      fatGrams: 0.4,
    ),
  );
}

void main() {
  group('MealAnalysisController', () {
    late FakeAuthRepository authRepository;
    late AuthController authController;
    late _FakeMealRepository mealRepository;
    late _FakeRecognitionProvider recognitionProvider;
    late _FakeReferenceRepository referenceRepository;
    late _FakeImageStorage imageStorage;
    late _FakeImageValidator imageValidator;
    late MealImage image;

    setUp(() async {
      authRepository = FakeAuthRepository(
        nextProfile: const AccountProfile(
          uid: 'user-1',
          email: 'ada@example.com',
          displayName: 'Ada',
        ),
      );
      authController = createAuthController(authRepository);
      authController.onInit();

      await authRepository.emitAuthState(
        const AuthUser(uid: 'user-1', email: 'ada@example.com'),
      );
      await authController.waitForInitialSession(
        timeout: const Duration(seconds: 1),
      );

      mealRepository = _FakeMealRepository();
      recognitionProvider = _FakeRecognitionProvider(result: _recognition());
      referenceRepository = _FakeReferenceRepository()
        ..searchResults = const <UsdaFoodSummary>[
          UsdaFoodSummary(
            fdcId: '12345',
            description: 'Chicken breast, grilled',
            dataType: 'Foundation',
          ),
        ]
        ..details = <String, UsdaFoodDetails>{'12345': _chickenDetails()};
      imageStorage = _FakeImageStorage();
      imageValidator = _FakeImageValidator();
      image = const MealImage(
        path: '/tmp/meal.png',
        source: MealImageSource.camera,
      );
    });

    tearDown(() async {
      authController.onClose();
      await authRepository.dispose();
    });

    MealAnalysisController createController() {
      return MealAnalysisController(
        recognitionProvider: recognitionProvider,
        foodReferenceRepository: referenceRepository,
        imageStorage: imageStorage,
        imageValidator: imageValidator,
        mealRepository: mealRepository,
        authController: authController,
      );
    }

    Future<MealAnalysisController> analyze() async {
      final controller = createController();
      controller.mealImage.value = image;
      await controller.requestAnalysis();
      return controller;
    }

    test(
      'runs upload, recognition, matching, review, and confirmed save',
      () async {
        final controller = await analyze();

        expect(imageStorage.uploadCalls, 1);
        expect(recognitionProvider.calls, 1);
        expect(referenceRepository.searchCalls, 1);
        expect(referenceRepository.detailCalls, 1);
        expect(controller.analysisError.value, isNull);
        expect(controller.items, hasLength(1));

        final item = controller.items.single;
        expect(item.hasMatch, isTrue);
        expect(item.match!.fdcId, '12345');
        expect(item.grams, 150);
        expect(item.nutrients.calories, closeTo(247.5, 0.001));
        expect(controller.analysis.value!.nutrition!.calories, 248);
        expect(controller.hasConfirmed.value, isFalse);

        await controller.saveMeal();

        expect(mealRepository.createCount, 0);
        expect(controller.saveError.value, isNotNull);

        controller.confirmMeal();
        await controller.saveMeal();

        expect(mealRepository.createCount, 1);
        final meal = mealRepository.lastCreated!;
        expect(meal.imageUrl, 'https://example.com/meal.png');
        expect(meal.imageStoragePath, 'meal_images/user-1/meal.png');
        expect(meal.status, MealStatus.analyzed);
        expect(meal.confirmedByUser, isTrue);
        expect(meal.confirmedAt, isNotNull);
        expect(meal.aiProvider, 'test-ai');
        expect(meal.aiModel, 'test-model');
        expect(meal.aiPromptVersion, 'test-prompt-v1');
        expect(meal.aiConfidence, closeTo(0.9, 0.001));
        expect(meal.nutritionSource, UsdaFoodDetails.sourceName);
        expect(meal.foodItems, hasLength(1));
        expect(meal.foodItems.single.fdcId, '12345');
        expect(meal.foodItems.single.grams, 150);
        expect(meal.foodItems.single.calories, 248);
        expect(meal.calories, 248);
        expect(controller.savedMeal.value, isNotNull);
        expect(controller.canSave, isFalse);

        controller.onClose();
        expect(imageStorage.deleteCalls, 0);
      },
    );

    test('blocks a confirmed meal from being saved twice', () async {
      final controller = await analyze();
      controller.confirmMeal();

      await controller.saveMeal();
      await controller.saveMeal();

      expect(mealRepository.createCount, 1);
      controller.onClose();
    });

    test('a failed recognition still saves an honest pending meal', () async {
      recognitionProvider.error = const FoodRecognitionException(
        type: FoodRecognitionFailureType.missingApiKey,
        message: 'Missing key',
      );

      final controller = await analyze();

      expect(controller.analysisError.value, 'Missing key');
      expect(controller.items, isEmpty);
      expect(controller.analysis.value, isNull);
      expect(imageStorage.uploadCalls, 1);
      expect(controller.canSave, isTrue);

      await controller.saveMeal();

      final meal = mealRepository.lastCreated!;
      expect(meal.status, MealStatus.pending);
      expect(meal.calories, isNull);
      expect(meal.proteinGrams, isNull);
      expect(meal.confirmedByUser, isFalse);
      expect(meal.foodItems, isEmpty);
      expect(meal.aiProvider, isNull);
      controller.onClose();
    });

    test(
      'a missing USDA key leaves nutrition unavailable, not invented',
      () async {
        referenceRepository.searchError = const FoodReferenceException(
          type: FoodReferenceFailureType.missingApiKey,
          message: 'Missing USDA key',
        );

        final controller = await analyze();

        expect(controller.items, hasLength(1));
        expect(controller.items.single.hasMatch, isFalse);
        expect(controller.items.single.nutrients.hasAny, isFalse);
        expect(controller.items.single.searchError, 'Missing USDA key');
        expect(controller.matchNotice.value, 'Missing USDA key');
        expect(controller.analysis.value!.nutrition, isNull);

        controller.confirmMeal();
        await controller.saveMeal();

        final meal = mealRepository.lastCreated!;
        expect(meal.status, MealStatus.analyzed);
        expect(meal.calories, isNull);
        expect(meal.nutritionSource, isNull);
        expect(meal.foodItems.single.fdcId, isNull);
        expect(meal.foodItems.single.source, 'unmatched');
        controller.onClose();
      },
    );

    test('editing a reviewed item clears explicit confirmation', () async {
      final controller = await analyze();
      controller.confirmMeal();
      expect(controller.hasConfirmed.value, isTrue);

      controller.updateItemDetails(
        0,
        name: 'Chicken breast',
        quantity: 120,
        unit: 'g',
      );

      expect(controller.hasConfirmed.value, isFalse);
      expect(controller.items.single.name, 'Chicken breast');
      expect(controller.items.single.hasMatch, isFalse);
      controller.onClose();
    });

    test(
      'removing items updates totals and requires confirmation again',
      () async {
        final controller = await analyze();
        controller.confirmMeal();

        controller.removeItem(0);

        expect(controller.items, isEmpty);
        expect(controller.analysis.value, isNull);
        expect(controller.hasConfirmed.value, isFalse);
        controller.onClose();
      },
    );

    test('closing an unsaved review cleans up the uploaded image', () async {
      final controller = await analyze();

      controller.onClose();
      await Future<void>.delayed(Duration.zero);

      expect(imageStorage.deleteCalls, 1);
      expect(imageStorage.deletedPath, 'meal_images/user-1/meal.png');
    });

    test('an invalid image fails before upload and cannot save', () async {
      imageValidator.error = const MealImageValidationException(
        'Choose a JPEG, PNG, WebP, or HEIC meal photo.',
      );

      final controller = await analyze();

      expect(controller.analysisError.value, isNotNull);
      expect(imageStorage.uploadCalls, 0);
      expect(controller.canSave, isFalse);

      await controller.saveMeal();
      expect(mealRepository.createCount, 0);
      expect(controller.saveError.value, isNotNull);
      controller.onClose();
    });

    test('adds a manual item after recognition', () async {
      // Empty recognition is reported by the provider in production; this
      // controller test verifies the manual-add path after a real result.
      recognitionProvider.result = _recognition(
        foods: const <RecognizedFood>[
          RecognizedFood(name: 'Rice', confidence: 0.7),
        ],
      );
      referenceRepository.searchResults = const <UsdaFoodSummary>[
        UsdaFoodSummary(fdcId: '999', description: 'Rice, cooked'),
      ];
      referenceRepository.details = <String, UsdaFoodDetails>{
        '999': const UsdaFoodDetails(
          fdcId: '999',
          description: 'Rice, cooked',
          nutrientsPer100Grams: FoodNutrientProfile(
            calories: 130,
            proteinGrams: 2.7,
            carbohydrateGrams: 28,
            fatGrams: 0.3,
          ),
        ),
      };
      final controller = await analyze();

      controller.addManualItem(
        name: 'Olive oil',
        quantity: 1,
        unit: 'tbsp',
        gramsOverride: 15,
      );

      expect(controller.items, hasLength(2));
      expect(controller.items.last.grams, 15);
      controller.onClose();
    });

    test(
      'removing an item while USDA search is pending does not update another item',
      () async {
        recognitionProvider.result = _recognition(
          foods: const <RecognizedFood>[
            RecognizedFood(
              name: 'Chicken breast',
              confidence: 0.9,
              quantity: 150,
              unit: 'g',
            ),
            RecognizedFood(
              name: 'Rice',
              confidence: 0.8,
              quantity: 100,
              unit: 'g',
            ),
          ],
        );

        const chickenSummary = UsdaFoodSummary(
          fdcId: '12345',
          description: 'Chicken breast, grilled',
          dataType: 'Foundation',
        );
        const riceSummary = UsdaFoodSummary(
          fdcId: '999',
          description: 'Rice, cooked',
          dataType: 'Foundation',
        );
        final chickenSearch = Completer<List<UsdaFoodSummary>>();
        final chickenSearchStarted = Completer<void>();

        referenceRepository.onSearch = (query) {
          if (query == 'Chicken breast') {
            if (!chickenSearchStarted.isCompleted) {
              chickenSearchStarted.complete();
            }
            return chickenSearch.future;
          }

          return Future<List<UsdaFoodSummary>>.value(const <UsdaFoodSummary>[
            riceSummary,
          ]);
        };
        referenceRepository.onGetFood = (fdcId) async {
          return fdcId == '999' ? _riceDetails() : _chickenDetails();
        };

        final controller = createController();
        controller.mealImage.value = image;
        final analysis = controller.requestAnalysis();

        await chickenSearchStarted.future;
        expect(controller.items, hasLength(2));
        controller.removeItem(0);

        chickenSearch.complete(const <UsdaFoodSummary>[chickenSummary]);
        await analysis;

        expect(controller.items, hasLength(1));
        expect(controller.items.single.name, 'Rice');
        expect(controller.items.single.match?.fdcId, '999');
        expect(controller.items.single.nutrients.calories, closeTo(130, 0.001));
        controller.onClose();
      },
    );

    test(
      'editing an item while USDA details are pending preserves the user edit',
      () async {
        final detailsStarted = Completer<void>();
        final detailsResult = Completer<UsdaFoodDetails?>();

        referenceRepository.onSearch = (query) async {
          return const <UsdaFoodSummary>[
            UsdaFoodSummary(
              fdcId: '12345',
              description: 'Chicken breast, grilled',
              dataType: 'Foundation',
            ),
          ];
        };
        referenceRepository.onGetFood = (fdcId) {
          if (!detailsStarted.isCompleted) {
            detailsStarted.complete();
          }
          return detailsResult.future;
        };

        final controller = createController();
        controller.mealImage.value = image;
        final analysis = controller.requestAnalysis();

        await detailsStarted.future;
        controller.updateItemDetails(
          0,
          name: 'Grilled chicken breast',
          quantity: 120,
          unit: 'g',
        );

        expect(controller.items.single.quantity, 120);
        expect(controller.items.single.hasMatch, isFalse);

        detailsResult.complete(_chickenDetails());
        await analysis;

        final item = controller.items.single;
        expect(item.name, 'Grilled chicken breast');
        expect(item.quantity, 120);
        expect(item.unit, 'g');
        expect(item.match?.fdcId, '12345');
        expect(item.grams, 120);
        expect(item.nutrients.calories, closeTo(198, 0.001));
        controller.onClose();
      },
    );

    test(
      'editing the food name while USDA details are pending discards the stale match',
      () async {
        final detailsStarted = Completer<void>();
        final detailsResult = Completer<UsdaFoodDetails?>();

        referenceRepository.onSearch = (query) async {
          return const <UsdaFoodSummary>[
            UsdaFoodSummary(
              fdcId: '12345',
              description: 'Chicken breast, grilled',
              dataType: 'Foundation',
            ),
          ];
        };
        referenceRepository.onGetFood = (fdcId) {
          if (!detailsStarted.isCompleted) {
            detailsStarted.complete();
          }
          return detailsResult.future;
        };

        final controller = createController();
        controller.mealImage.value = image;
        final analysis = controller.requestAnalysis();

        await detailsStarted.future;
        controller.updateItemDetails(
          0,
          name: 'Roasted chicken',
          quantity: 150,
          unit: 'g',
        );

        expect(controller.items.single.name, 'Roasted chicken');
        expect(controller.items.single.hasMatch, isFalse);

        detailsResult.complete(_chickenDetails());
        await analysis;

        final item = controller.items.single;
        expect(item.name, 'Roasted chicken');
        expect(item.match, isNull);
        expect(item.nutrients.hasAny, isFalse);
        controller.onClose();
      },
    );

    test(
      'a stale automatic match cannot overwrite a newer manual selection',
      () async {
        recognitionProvider.result = _recognition(
          foods: const <RecognizedFood>[
            RecognizedFood(
              name: 'Chicken breast',
              confidence: 0.9,
              quantity: 150,
              unit: 'g',
            ),
            RecognizedFood(
              name: 'Rice',
              confidence: 0.8,
              quantity: 100,
              unit: 'g',
            ),
          ],
        );

        const autoChicken = UsdaFoodSummary(
          fdcId: '12345',
          description: 'Chicken breast, grilled',
          dataType: 'Foundation',
        );
        const autoRice = UsdaFoodSummary(
          fdcId: '999',
          description: 'Rice, cooked',
          dataType: 'Foundation',
        );
        const manualChicken = UsdaFoodSummary(
          fdcId: 'manual-chicken',
          description: 'Chicken breast, roasted',
          dataType: 'Foundation',
        );
        const manualRice = UsdaFoodSummary(
          fdcId: 'manual-rice',
          description: 'Rice, steamed',
          dataType: 'Foundation',
        );
        final chickenSearch = Completer<List<UsdaFoodSummary>>();
        final chickenSearchStarted = Completer<void>();

        referenceRepository.onSearch = (query) {
          if (query == 'Chicken breast') {
            if (!chickenSearchStarted.isCompleted) {
              chickenSearchStarted.complete();
            }
            return chickenSearch.future;
          }

          return Future<List<UsdaFoodSummary>>.value(const <UsdaFoodSummary>[
            autoRice,
          ]);
        };
        referenceRepository.onGetFood = (fdcId) async {
          return switch (fdcId) {
            '12345' => _chickenDetails(),
            '999' => _riceDetails(),
            'manual-chicken' => _roastedChickenDetails(),
            'manual-rice' => _steamedRiceDetails(),
            _ => null,
          };
        };

        final controller = createController();
        controller.mealImage.value = image;
        final analysis = controller.requestAnalysis();

        await chickenSearchStarted.future;
        await controller.selectFoodMatch(0, manualChicken);
        await controller.selectFoodMatch(1, manualRice);

        expect(controller.items[0].match?.fdcId, 'manual-chicken');
        expect(controller.items[1].match?.fdcId, 'manual-rice');

        chickenSearch.complete(const <UsdaFoodSummary>[autoChicken]);
        await analysis;

        expect(controller.items[0].match?.fdcId, 'manual-chicken');
        expect(controller.items[1].match?.fdcId, 'manual-rice');
        controller.onClose();
      },
    );

    test('a result for a removed item is discarded', () async {
      recognitionProvider.result = _recognition(
        foods: const <RecognizedFood>[
          RecognizedFood(
            name: 'Chicken breast',
            confidence: 0.9,
            quantity: 150,
            unit: 'g',
          ),
          RecognizedFood(
            name: 'Rice',
            confidence: 0.8,
            quantity: 100,
            unit: 'g',
          ),
        ],
      );

      const chickenSummary = UsdaFoodSummary(
        fdcId: '12345',
        description: 'Chicken breast, grilled',
        dataType: 'Foundation',
      );
      const riceSummary = UsdaFoodSummary(
        fdcId: '999',
        description: 'Rice, cooked',
        dataType: 'Foundation',
      );
      final chickenDetails = Completer<UsdaFoodDetails?>();
      final chickenDetailsStarted = Completer<void>();

      referenceRepository.onSearch = (query) async {
        return query == 'Chicken breast'
            ? const <UsdaFoodSummary>[chickenSummary]
            : const <UsdaFoodSummary>[riceSummary];
      };
      referenceRepository.onGetFood = (fdcId) {
        if (fdcId == '12345') {
          if (!chickenDetailsStarted.isCompleted) {
            chickenDetailsStarted.complete();
          }
          return chickenDetails.future;
        }

        return Future<UsdaFoodDetails?>.value(_riceDetails());
      };

      final controller = createController();
      controller.mealImage.value = image;
      final analysis = controller.requestAnalysis();

      await chickenDetailsStarted.future;
      expect(controller.items, hasLength(2));
      controller.removeItem(0);

      chickenDetails.complete(_chickenDetails());
      await analysis;

      expect(controller.items, hasLength(1));
      expect(controller.items.single.name, 'Rice');
      expect(controller.items.single.match?.fdcId, '999');
      controller.onClose();
    });

    test('blocks confirmation while automatic matching is running', () async {
      final search = Completer<List<UsdaFoodSummary>>();
      final searchStarted = Completer<void>();

      referenceRepository.onSearch = (query) {
        if (!searchStarted.isCompleted) {
          searchStarted.complete();
        }
        return search.future;
      };

      final controller = createController();
      controller.mealImage.value = image;
      final analysis = controller.requestAnalysis();

      await searchStarted.future;
      expect(controller.isMatching.value, isTrue);

      controller.setConfirmed(true);
      expect(controller.hasConfirmed.value, isFalse);

      controller.confirmMeal();
      expect(controller.hasConfirmed.value, isFalse);

      search.complete(const <UsdaFoodSummary>[]);
      await analysis;
      controller.onClose();
    });

    test('blocks save while automatic matching is running', () async {
      final search = Completer<List<UsdaFoodSummary>>();
      final searchStarted = Completer<void>();

      referenceRepository.onSearch = (query) {
        if (!searchStarted.isCompleted) {
          searchStarted.complete();
        }
        return search.future;
      };

      final controller = createController();
      controller.mealImage.value = image;
      final analysis = controller.requestAnalysis();

      await searchStarted.future;
      expect(controller.isMatching.value, isTrue);

      // A stale confirmation must not let a save slip through mid-match.
      controller.hasConfirmed.value = true;
      expect(controller.canSave, isFalse);

      await controller.saveMeal();

      expect(mealRepository.createCount, 0);
      expect(controller.savedMeal.value, isNull);
      expect(controller.saveError.value, isNotNull);

      search.complete(const <UsdaFoodSummary>[]);
      await analysis;
      controller.onClose();
    });

    test(
      'automatic matching resets confirmation when nutrition changes',
      () async {
        final details = Completer<UsdaFoodDetails?>();
        final detailsStarted = Completer<void>();

        referenceRepository.onSearch = (query) async {
          return const <UsdaFoodSummary>[
            UsdaFoodSummary(
              fdcId: '12345',
              description: 'Chicken breast, grilled',
              dataType: 'Foundation',
            ),
          ];
        };
        referenceRepository.onGetFood = (fdcId) {
          if (!detailsStarted.isCompleted) {
            detailsStarted.complete();
          }
          return details.future;
        };

        final controller = createController();
        controller.mealImage.value = image;
        final analysis = controller.requestAnalysis();

        await detailsStarted.future;
        expect(controller.isMatching.value, isTrue);
        expect(controller.items.single.hasNutrition, isFalse);

        // Simulate a confirmation that existed before this asynchronous
        // result arrived.
        controller.hasConfirmed.value = true;

        details.complete(_chickenDetails());
        await analysis;

        expect(controller.isMatching.value, isFalse);
        expect(controller.items.single.hasNutrition, isTrue);
        expect(controller.analysis.value!.nutrition!.calories, 248);
        expect(controller.hasConfirmed.value, isFalse);
        controller.onClose();
      },
    );

    test(
      'confirmation stays invalid until updated results are confirmed again',
      () async {
        final details = Completer<UsdaFoodDetails?>();
        final detailsStarted = Completer<void>();

        referenceRepository.onSearch = (query) async {
          return const <UsdaFoodSummary>[
            UsdaFoodSummary(
              fdcId: '12345',
              description: 'Chicken breast, grilled',
              dataType: 'Foundation',
            ),
          ];
        };
        referenceRepository.onGetFood = (fdcId) {
          if (!detailsStarted.isCompleted) {
            detailsStarted.complete();
          }
          return details.future;
        };

        final controller = createController();
        controller.mealImage.value = image;
        final analysis = controller.requestAnalysis();

        await detailsStarted.future;
        controller.hasConfirmed.value = true;

        details.complete(_chickenDetails());
        await analysis;

        expect(controller.hasConfirmed.value, isFalse);

        await controller.saveMeal();
        expect(mealRepository.createCount, 0);
        expect(controller.saveError.value, isNotNull);

        controller.confirmMeal();
        expect(controller.hasConfirmed.value, isTrue);

        await controller.saveMeal();
        expect(mealRepository.createCount, 1);
        expect(mealRepository.lastCreated!.calories, 248);
        controller.onClose();
      },
    );

    test(
      'closing during upload cleans up the object after it completes',
      () async {
        final uploadResult = const UploadedMealImage(
          storagePath: 'meal_images/user-1/meal.png',
          downloadUrl: 'https://example.com/meal.png',
          mimeType: 'image/png',
          sizeBytes: 100,
        );
        final uploadGate = Completer<UploadedMealImage>();
        final uploadStarted = Completer<void>();
        imageStorage.onUpload = () {
          if (!uploadStarted.isCompleted) {
            uploadStarted.complete();
          }
          return uploadGate.future;
        };

        final controller = createController();
        controller.mealImage.value = image;
        final analysis = controller.requestAnalysis();

        await uploadStarted.future;
        controller.onClose();
        uploadGate.complete(uploadResult);
        await analysis;
        await Future<void>.delayed(Duration.zero);

        expect(imageStorage.deleteCalls, 1);
        expect(imageStorage.deletedPath, uploadResult.storagePath);
      },
    );

    test('closing during save does not delete the saved image', () async {
      final controller = await analyze();
      controller.confirmMeal();

      final saveGate = Completer<Meal>();
      final saveStarted = Completer<void>();
      mealRepository.onCreate = (meal) {
        if (!saveStarted.isCompleted) {
          saveStarted.complete();
        }
        return saveGate.future;
      };

      final save = controller.saveMeal();
      await saveStarted.future;

      expect(controller.isSaving.value, isTrue);
      expect(controller.canLeave, isFalse);

      controller.onClose();
      saveGate.complete(
        controller.savedMeal.value ??
            Meal(
              id: 'meal-1',
              userId: 'user-1',
              mealType: MealPeriod.lunch,
              consumedAt: DateTime(2026, 1, 2, 12),
            ),
      );
      await save;
      await Future<void>.delayed(Duration.zero);

      expect(imageStorage.deleteCalls, 0);
    });

    test('a failed save retains the uploaded image for retry', () async {
      final controller = await analyze();
      controller.confirmMeal();
      mealRepository.createError = StateError('offline');

      await controller.saveMeal();

      expect(controller.saveError.value, isNotNull);
      expect(controller.canSave, isTrue);
      expect(imageStorage.deleteCalls, 0);

      controller.onClose();
    });

    test('retries reuse one client-generated id', () async {
      final controller = await analyze();
      controller.confirmMeal();
      mealRepository.createError = StateError('uncertain response');

      await controller.saveMeal();
      final firstAttempt = mealRepository.lastCreated!;

      mealRepository.createError = null;
      await controller.saveMeal();
      final retry = mealRepository.lastCreated!;

      expect(firstAttempt.clientGeneratedId, isTrue);
      expect(firstAttempt.id, isNotEmpty);
      expect(retry.id, firstAttempt.id);
      expect(mealRepository.createCount, 2);
      controller.onClose();
    });
  });
}
