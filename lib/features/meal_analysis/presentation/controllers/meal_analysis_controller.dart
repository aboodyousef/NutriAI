import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:uuid/uuid.dart';

import 'package:nutriai/shared/routing/app_routes.dart';
import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/core/firebase/exceptions/firestore_exception.dart';
import 'package:nutriai/features/auth/presentation/controllers/auth_controller.dart';
import 'package:nutriai/features/meal_analysis/domain/entities/food_recognition_result.dart';
import 'package:nutriai/features/meal_analysis/domain/entities/meal_analysis.dart';
import 'package:nutriai/features/meal_analysis/domain/entities/meal_nutrition.dart';
import 'package:nutriai/features/meal_analysis/domain/entities/nutrition_estimate.dart';
import 'package:nutriai/features/meal_analysis/domain/entities/usda_food.dart';
import 'package:nutriai/features/meal_analysis/domain/exceptions/food_recognition_exception.dart';
import 'package:nutriai/features/meal_analysis/domain/exceptions/food_reference_exception.dart';
import 'package:nutriai/features/meal_analysis/domain/repositories/food_recognition_provider.dart';
import 'package:nutriai/features/meal_analysis/domain/repositories/food_reference_repository.dart';
import 'package:nutriai/features/meal_analysis/domain/repositories/meal_image_storage.dart';
import 'package:nutriai/features/meal_analysis/domain/repositories/meal_image_validator.dart';
import 'package:nutriai/features/meal_analysis/domain/services/food_matcher.dart';
import 'package:nutriai/features/meal_analysis/domain/services/nutrition_calculator.dart';
import 'package:nutriai/features/meal_history/domain/entities/meal.dart';
import 'package:nutriai/features/meal_history/domain/repositories/meal_repository.dart';
import 'package:nutriai/features/meal_history/domain/repositories/meal_repository_exception.dart';
import 'package:nutriai/features/scanner/domain/entities/meal_image.dart';

import '../models/meal_analysis_item.dart';
import '../models/meal_record_mapper.dart';

/// Presentation state for the Meal Analysis Results screen.
///
/// The controller runs the full review workflow:
/// validate → secure upload → AI recognition → USDA matching → calculation →
/// user correction → explicit confirmation → confirmed save. It never writes
/// provider-invented nutrition and never replaces a confirmed meal with an
/// unconfirmed AI result.
class MealAnalysisController extends GetxController {
  MealAnalysisController({
    required FoodRecognitionProvider recognitionProvider,
    required FoodReferenceRepository foodReferenceRepository,
    required MealImageStorage imageStorage,
    required MealImageValidator imageValidator,
    required MealRepository mealRepository,
    FoodMatcher matcher = const FoodMatcher(),
    NutritionCalculator calculator = const NutritionCalculator(),
    AuthController? authController,
  }) : _recognitionProvider = recognitionProvider,
       _foodReferenceRepository = foodReferenceRepository,
       _imageStorage = imageStorage,
       _imageValidator = imageValidator,
       _mealRepository = mealRepository,
       _matcher = matcher,
       _calculator = calculator,
       _authController = authController;

  final FoodRecognitionProvider _recognitionProvider;
  final FoodReferenceRepository _foodReferenceRepository;
  final MealImageStorage _imageStorage;
  final MealImageValidator _imageValidator;
  final MealRepository _mealRepository;
  final FoodMatcher _matcher;
  final NutritionCalculator _calculator;
  final AuthController? _authController;

  /// The meal photo forwarded by the Scanner flow.
  final Rxn<MealImage> mealImage = Rxn<MealImage>();

  /// Editable review items.
  final RxList<MealAnalysisItem> items = <MealAnalysisItem>[].obs;

  /// Visible ingredients returned by the AI provider.
  final RxList<String> ingredients = <String>[].obs;

  /// Current calculated analysis, or `null` while unavailable.
  final Rxn<MealAnalysis> analysis = Rxn<MealAnalysis>();

  /// Whether recognition or matching is running.
  final RxBool isAnalyzing = false.obs;

  /// Whether reference matching is the active step.
  final RxBool isMatching = false.obs;

  /// Whether a confirmed meal is being saved.
  final RxBool isSaving = false.obs;

  /// Whether the user explicitly confirmed the reviewed items.
  final RxBool hasConfirmed = false.obs;

  /// The most recently saved meal.
  final Rxn<Meal> savedMeal = Rxn<Meal>();

  /// A user-safe analysis failure, if any.
  final Rxn<String> analysisError = Rxn<String>();

  /// A user-safe save failure, if any.
  final Rxn<String> saveError = Rxn<String>();

  /// A user-safe reference-data notice, such as a missing USDA key.
  final Rxn<String> matchNotice = Rxn<String>();

  static const Uuid _uuid = Uuid();

  FoodRecognitionResult? _recognition;
  UploadedMealImage? _uploadedImage;
  Future<UploadedMealImage>? _uploadInProgress;
  bool _cleanupUploadOnCloseScheduled = false;
  String? _pendingSaveId;
  bool _isClosed = false;
  bool _hasRequestedAnalysis = false;
  bool _hasPersistedMeal = false;
  int _nextItemId = 0;

  /// The newest matching operation for each item. A result is applied only
  /// while its token is still current, so an older request can never overwrite
  /// a newer manual selection or a newer automatic match.
  final Map<int, int> _matchOperationTokens = <int, int>{};
  final Set<int> _manuallyMatchedItemIds = <int>{};
  int _nextMatchOperationToken = 0;

  @override
  void onInit() {
    super.onInit();
    mealImage.value = _extractMealImage(Get.arguments);

    if (mealImage.value != null) {
      unawaited(requestAnalysis());
    }
  }

  @override
  void onClose() {
    _isClosed = true;
    final upload = _uploadInProgress;
    if (upload != null) {
      // The upload cannot be cancelled through the storage contract. Cleanup
      // is attached to it so a close during upload cannot orphan the object.
      if (!_cleanupUploadOnCloseScheduled) {
        _cleanupUploadOnCloseScheduled = true;
        unawaited(_cleanupUploadAfterClose(upload));
      }
    } else if (!_hasPersistedMeal &&
        !isSaving.value &&
        _uploadedImage != null) {
      unawaited(_deleteUploadedImage(_uploadedImage!));
    }
    super.onClose();
  }

  /// Runs validation, secure upload, recognition, and reference matching.
  Future<void> requestAnalysis() async {
    final image = mealImage.value;
    if (_isClosed || image == null || isAnalyzing.value) {
      return;
    }

    final uid = _authController?.currentUser.value?.uid;
    if (uid == null) {
      _setAnalysisError('Sign in to analyze and save meals to your account.');
      return;
    }

    _hasRequestedAnalysis = true;
    isAnalyzing.value = true;
    isMatching.value = false;
    analysisError.value = null;
    saveError.value = null;
    matchNotice.value = null;
    hasConfirmed.value = false;
    analysis.value = null;
    items.clear();
    ingredients.clear();
    _matchOperationTokens.clear();
    _manuallyMatchedItemIds.clear();

    try {
      final validated = await _imageValidator.validate(image);
      if (_isClosed) {
        return;
      }

      final uploadFuture = _uploadedImage != null
          ? Future<UploadedMealImage>.value(_uploadedImage!)
          : _imageStorage.upload(userId: uid, image: validated);
      _uploadInProgress = uploadFuture;
      final uploaded = await uploadFuture;
      if (identical(_uploadInProgress, uploadFuture)) {
        _uploadInProgress = null;
      }
      if (_isClosed) {
        // onClose attached cleanup to this future.
        return;
      }
      _uploadedImage = uploaded;

      final recognition = await _recognitionProvider.recognizeFoods(image.path);
      if (_isClosed) {
        return;
      }

      _recognition = recognition;
      ingredients.assignAll(recognition.visibleIngredients);
      items.assignAll(<MealAnalysisItem>[
        for (final food in recognition.foods)
          _newItem(
            name: food.name,
            quantity: food.quantity,
            unit: food.unit,
            aiConfidence: food.confidence,
            aiAmbiguous: food.isAmbiguous,
            ambiguityReason: food.ambiguityReason,
          ),
      ]);
      _rebuildAnalysis();

      isMatching.value = true;
      await _matchItems();
    } on MealImageValidationException catch (error) {
      _setAnalysisError(error.message);
    } on MealImageStorageException catch (error) {
      _setAnalysisError(error.message);
    } on FoodRecognitionException catch (error) {
      _setAnalysisError(_recognitionMessage(error));
    } catch (_) {
      _setAnalysisError(
        'Analysis could not be completed. No nutrition values were saved.',
      );
    } finally {
      _uploadInProgress = null;
      isMatching.value = false;
      if (!_isClosed) {
        isAnalyzing.value = false;
      }
    }
  }

  /// Replaces a recognized name or serving and recalculates the item.
  void updateItemDetails(
    int index, {
    required String name,
    double? quantity,
    String? unit,
    double? gramsOverride,
    bool clearGramsOverride = false,
  }) {
    final current = _itemAt(index);
    if (current == null) {
      return;
    }

    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      saveError.value = 'Enter a food name.';
      return;
    }

    final normalizedUnit = unit?.trim();
    final hasServing =
        quantity != null && normalizedUnit != null && normalizedUnit.isNotEmpty;
    final nameChanged = _normalizeName(trimmed) != _normalizeName(current.name);

    final updated = current.copyWith(
      name: trimmed,
      quantity: hasServing ? quantity : null,
      unit: hasServing ? normalizedUnit : null,
      clearServing: !hasServing,
      gramsOverride: gramsOverride,
      clearGramsOverride: clearGramsOverride,
      clearMatch: nameChanged,
      clearSearchError: true,
    );

    if (nameChanged) {
      // The matching input changed, so any in-flight lookup is obsolete.
      _invalidateMatchOperation(current.id);
    }

    _replaceItemById(current.id, _recalculateItem(updated));
    _resetConfirmation();
  }

  /// Adds a food manually when recognition missed an item.
  void addManualItem({
    required String name,
    double? quantity,
    String? unit,
    double? gramsOverride,
  }) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      saveError.value = 'Enter a food name.';
      return;
    }

    final normalizedUnit = unit?.trim();
    final hasServing =
        quantity != null && normalizedUnit != null && normalizedUnit.isNotEmpty;

    items.add(
      _recalculateItem(
        _newItem(
          name: trimmed,
          quantity: hasServing ? quantity : null,
          unit: hasServing ? normalizedUnit : null,
          gramsOverride: gramsOverride,
        ),
      ),
    );
    _rebuildAnalysis();
    _resetConfirmation();
  }

  /// Removes an item from the review.
  void removeItem(int index) {
    final current = _itemAt(index);
    if (current == null) {
      return;
    }

    _invalidateMatchOperation(current.id);
    items.removeAt(index);
    _rebuildAnalysis();
    _resetConfirmation();
  }

  /// Searches USDA for alternatives to the current item name.
  Future<List<UsdaFoodSummary>> searchFoodMatches(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return const <UsdaFoodSummary>[];
    }

    try {
      return await _foodReferenceRepository.searchFoods(trimmed, pageSize: 12);
    } on FoodReferenceException catch (error) {
      matchNotice.value = _referenceMessage(error);
      return const <UsdaFoodSummary>[];
    } catch (_) {
      matchNotice.value =
          'Food reference search could not be completed. Try again.';
      return const <UsdaFoodSummary>[];
    }
  }

  /// Selects a USDA candidate and recalculates the item.
  Future<void> selectFoodMatch(int index, UsdaFoodSummary summary) async {
    final current = _itemAt(index);
    if (current == null) {
      return;
    }

    final itemId = current.id;
    final token = _beginMatchOperation(itemId, manual: true);
    // A manual match is an analysis change, so an earlier confirmation must
    // not remain valid while the new reference is loading.
    _resetConfirmation();
    _replaceItemById(
      itemId,
      current.copyWith(isSearching: true, clearSearchError: true),
    );

    try {
      final details = await _foodReferenceRepository.getFood(summary.fdcId);
      final latest = _itemForCurrentOperation(itemId, token);
      if (latest == null) {
        return;
      }

      if (details == null) {
        _replaceItemById(
          itemId,
          latest.copyWith(
            isSearching: false,
            searchError: 'The selected food record is no longer available.',
          ),
        );
        return;
      }

      final score = _matcher.match(latest.displayName, <UsdaFoodSummary>[
        summary,
      ]);
      final matched = latest.copyWith(
        match: details,
        matchConfidence: score.confidence,
        matchAmbiguous: score.isAmbiguous,
        clearSearchError: true,
      );
      _replaceItemById(itemId, _recalculateItem(matched));
      _resetConfirmation();
    } on FoodReferenceException catch (error) {
      final latest = _itemForCurrentOperation(itemId, token);
      if (latest == null) {
        return;
      }

      final message = _referenceMessage(error);
      matchNotice.value = message;
      _replaceItemById(
        itemId,
        latest.copyWith(isSearching: false, searchError: message),
      );
    } catch (_) {
      final latest = _itemForCurrentOperation(itemId, token);
      if (latest == null) {
        return;
      }

      _replaceItemById(
        itemId,
        latest.copyWith(
          isSearching: false,
          searchError: 'Food details could not be loaded. Try again.',
        ),
      );
    }
  }

  /// Clears the selected reference for an item.
  void clearFoodMatch(int index) {
    final current = _itemAt(index);
    if (current == null) {
      return;
    }

    _invalidateMatchOperation(current.id);
    _replaceItemById(
      current.id,
      _recalculateItem(
        current.copyWith(clearMatch: true, clearSearchError: true),
      ),
    );
    _resetConfirmation();
  }

  /// Marks the reviewed items and portions as confirmed by the user.
  void confirmMeal() {
    if (isMatching.value) {
      // Matching can still replace matches and nutrition, so no confirmation
      // made now can apply to the final result. Clear any stale confirmation.
      _resetConfirmation();
      return;
    }

    if (items.isEmpty) {
      saveError.value = 'There are no reviewed items to confirm.';
      return;
    }

    saveError.value = null;
    hasConfirmed.value = true;
  }

  /// Updates the explicit confirmation checkbox.
  void setConfirmed(bool value) {
    if (value) {
      confirmMeal();
      return;
    }

    hasConfirmed.value = false;
  }

  /// Clears the explicit confirmation after an edit.
  void _resetConfirmation() {
    hasConfirmed.value = false;
  }

  /// Saves the meal. Analyzed items require explicit confirmation.
  Future<void> saveMeal() async {
    if (isSaving.value || _isClosed || savedMeal.value != null) {
      return;
    }

    // Automatic matching can still replace items and nutrition. Saving is
    // blocked until it finishes and the user confirms the final state.
    if (isProcessing) {
      _saveFailure(
        'Wait for the current analysis to finish before saving.',
        'Analysis in progress',
      );
      return;
    }

    final image = mealImage.value;
    if (image == null) {
      _saveFailure('Select a meal photo before saving.', 'No photo selected');
      return;
    }

    final uid = _authController?.currentUser.value?.uid;
    if (uid == null) {
      _saveFailure(
        'Sign in to save meals to your account.',
        'Sign in required',
      );
      return;
    }

    if (items.isNotEmpty && !hasConfirmed.value) {
      _saveFailure(
        'Review the recognized foods and portions, then confirm before saving.',
        'Confirmation required',
      );
      return;
    }

    final uploaded = _uploadedImage;
    if (uploaded == null) {
      _saveFailure(
        'The meal photo has not been uploaded yet. Run analysis again before saving.',
        'Photo upload required',
      );
      return;
    }

    final confirmed = items.isNotEmpty;
    final now = DateTime.now();
    // Keep one id for retries. A create that returned an uncertain response
    // can then be retried without creating a second Firestore document.
    final saveId = _pendingSaveId ??= _uuid.v4();
    final meal = const MealRecordMapper().map(
      id: saveId,
      userId: uid,
      image: image,
      uploadedImage: uploaded,
      items: items,
      ingredients: ingredients,
      nutrition: analysis.value?.nutrition,
      recognition: _recognition,
      consumedAt: now,
    );

    isSaving.value = true;
    saveError.value = null;

    try {
      final saved = await _mealRepository.createMeal(meal);
      _hasPersistedMeal = true;
      _pendingSaveId = null;
      if (_isClosed) {
        return;
      }

      savedMeal.value = saved;
      _showMessage(
        title: confirmed ? 'Meal saved' : 'Meal saved without nutrition',
        message: confirmed
            ? 'Your confirmed meal was saved. Nutrition values are estimates from USDA reference data.'
            : 'Your meal photo was saved as a pending record without nutrition values.',
      );
    } catch (error) {
      if (_isClosed) {
        return;
      }

      final message = _messageFor(error);
      saveError.value = message;
      _showMessage(title: 'Could not save meal', message: message);
    } finally {
      isSaving.value = false;
    }
  }

  /// Whether the screen may be popped without interrupting a save.
  bool get canLeave => !isSaving.value;

  /// Blocks navigation with a safe message while Firestore save is in flight.
  void blockNavigationWhileSaving() {
    if (!canLeave) {
      _showMessage(
        title: 'Meal is saving',
        message: 'Please wait until the save finishes.',
      );
    }
  }

  void _navigateAfterSave({required Future<void> Function() navigation}) {
    if (!canLeave) {
      blockNavigationWhileSaving();
      return;
    }
    unawaited(navigation());
  }

  /// Returns to the Scanner screen to choose or capture another image.
  void retakePhoto() {
    _navigateAfterSave(
      navigation: () async {
        await Get.offNamed<void>(AppRoutes.scanner);
      },
    );
  }

  /// Closes the flow and returns to the Home dashboard.
  void cancelAnalysis() {
    _navigateAfterSave(
      navigation: () async {
        await Get.offAllNamed<void>(AppRoutes.home);
      },
    );
  }

  /// Handles the leading/back button without interrupting a save.
  void backToScanner() {
    if (!canLeave) {
      blockNavigationWhileSaving();
      return;
    }
    Get.back<void>();
  }

  /// Whether the current state is waiting for an analysis provider.
  bool get isAnalysisUnavailable =>
      !_isClosed &&
      _hasRequestedAnalysis &&
      !isAnalyzing.value &&
      analysis.value == null &&
      mealImage.value != null;

  /// Whether the screen is currently running an analysis step.
  bool get isProcessing => isAnalyzing.value || isMatching.value;

  /// Whether the primary save action can run now.
  bool get canSave =>
      !isSaving.value &&
      !isProcessing &&
      savedMeal.value == null &&
      _uploadedImage != null &&
      (items.isEmpty || hasConfirmed.value);

  Future<void> _matchItems() async {
    // Automatic matching can replace matches, servings, and nutrition. Never
    // carry a confirmation from before this run into the final results.
    _resetConfirmation();

    // Snapshot stable IDs so removals or insertions cannot shift a pending
    // result onto another food.
    final itemIds = items.map((item) => item.id).toList(growable: false);

    for (final itemId in itemIds) {
      if (_isClosed) {
        return;
      }

      // A manual selection made during this run is newer than the automatic
      // match, even when the automatic lookup has not started for this item.
      if (_manuallyMatchedItemIds.contains(itemId)) {
        continue;
      }

      final current = _itemById(itemId);
      if (current == null) {
        continue;
      }

      final token = _beginMatchOperation(itemId, manual: false);
      try {
        final summaries = await _foodReferenceRepository.searchFoods(
          current.displayName,
          pageSize: 8,
        );
        final searched = _itemForCurrentOperation(itemId, token);
        if (searched == null) {
          continue;
        }

        final result = _matcher.match(searched.displayName, summaries);
        final best = result.best;
        final confidence = result.confidence;

        if (best != null &&
            confidence != null &&
            confidence >= FoodMatcher.autoMatchThreshold &&
            !result.isAmbiguous) {
          final details = await _foodReferenceRepository.getFood(best.fdcId);
          final matchedItem = _itemForCurrentOperation(itemId, token);
          if (matchedItem == null) {
            continue;
          }

          if (details != null) {
            final matched = matchedItem.copyWith(
              match: details,
              matchConfidence: confidence,
              matchAmbiguous: false,
              clearSearchError: true,
            );
            _applyAutomaticItemUpdate(itemId, _recalculateItem(matched));
            continue;
          }

          _replaceItemById(
            itemId,
            matchedItem.copyWith(
              matchConfidence: confidence,
              matchAmbiguous: result.isAmbiguous,
              searchError:
                  'The best USDA match did not include usable details. Choose a food manually.',
            ),
          );
          continue;
        }

        _replaceItemById(
          itemId,
          searched.copyWith(
            matchConfidence: confidence,
            matchAmbiguous: result.isAmbiguous || best == null,
            clearSearchError: true,
          ),
        );
      } on FoodReferenceException catch (error) {
        final message = _referenceMessage(error);
        matchNotice.value = message;
        final latest = _itemForCurrentOperation(itemId, token);
        if (latest != null) {
          _replaceItemById(
            itemId,
            latest.copyWith(isSearching: false, searchError: message),
          );
        }

        if (error.type == FoodReferenceFailureType.missingApiKey ||
            error.type == FoodReferenceFailureType.invalidApiKey) {
          break;
        }
      } catch (_) {
        final latest = _itemForCurrentOperation(itemId, token);
        if (latest != null) {
          _replaceItemById(
            itemId,
            latest.copyWith(
              isSearching: false,
              searchError: 'Food matching did not complete. Try again.',
            ),
          );
        }
      }
    }
  }

  MealAnalysisItem _newItem({
    required String name,
    double? quantity,
    String? unit,
    double? gramsOverride,
    double aiConfidence = 0,
    bool aiAmbiguous = false,
    String? ambiguityReason,
  }) {
    _nextItemId += 1;
    return MealAnalysisItem(
      id: _nextItemId,
      name: name,
      quantity: quantity,
      unit: unit,
      gramsOverride: gramsOverride,
      aiConfidence: aiConfidence,
      aiAmbiguous: aiAmbiguous,
      ambiguityReason: ambiguityReason,
    );
  }

  MealAnalysisItem _recalculateItem(MealAnalysisItem item) {
    final calculated = _calculator.calculateItem(
      NutritionItemInput(
        reference: item.match?.toNutritionReference(),
        quantity: item.quantity,
        unit: item.unit,
        gramsOverride: item.gramsOverride,
      ),
    );

    return item.copyWith(
      grams: calculated.serving.grams,
      servingSource: calculated.serving.source,
      portionEstimated: calculated.serving.isEstimated,
      nutrients: calculated.nutrients,
      isSearching: false,
      clearGrams: calculated.serving.grams == null,
    );
  }

  void _replaceItemById(int itemId, MealAnalysisItem item) {
    final index = items.indexWhere((candidate) => candidate.id == itemId);
    if (index < 0) {
      return;
    }

    items[index] = item;
    _rebuildAnalysis();
  }

  void _applyAutomaticItemUpdate(int itemId, MealAnalysisItem updated) {
    final current = _itemById(itemId);
    if (current == null) {
      return;
    }

    final changed = _analysisChanged(current, updated);
    _replaceItemById(itemId, updated);
    if (changed) {
      _resetConfirmation();
    }
  }

  bool _analysisChanged(MealAnalysisItem before, MealAnalysisItem after) {
    return before.name != after.name ||
        before.quantity != after.quantity ||
        before.unit != after.unit ||
        before.gramsOverride != after.gramsOverride ||
        before.match?.fdcId != after.match?.fdcId ||
        before.match?.description != after.match?.description ||
        before.match?.dataType != after.match?.dataType ||
        before.matchConfidence != after.matchConfidence ||
        before.matchAmbiguous != after.matchAmbiguous ||
        before.grams != after.grams ||
        before.servingSource != after.servingSource ||
        before.portionEstimated != after.portionEstimated ||
        before.nutrients.calories != after.nutrients.calories ||
        before.nutrients.proteinGrams != after.nutrients.proteinGrams ||
        before.nutrients.carbohydrateGrams !=
            after.nutrients.carbohydrateGrams ||
        before.nutrients.fatGrams != after.nutrients.fatGrams;
  }

  MealAnalysisItem? _itemById(int itemId) {
    for (final item in items) {
      if (item.id == itemId) {
        return item;
      }
    }

    return null;
  }

  MealAnalysisItem? _itemAt(int index) {
    if (index < 0 || index >= items.length) {
      return null;
    }
    return items[index];
  }

  int _beginMatchOperation(int itemId, {required bool manual}) {
    final token = ++_nextMatchOperationToken;
    _matchOperationTokens[itemId] = token;
    if (manual) {
      _manuallyMatchedItemIds.add(itemId);
    }
    return token;
  }

  bool _isCurrentMatchOperation(int itemId, int token) {
    return _matchOperationTokens[itemId] == token;
  }

  MealAnalysisItem? _itemForCurrentOperation(int itemId, int token) {
    if (_isClosed || !_isCurrentMatchOperation(itemId, token)) {
      return null;
    }

    return _itemById(itemId);
  }

  void _invalidateMatchOperation(int itemId) {
    _matchOperationTokens.remove(itemId);
    _manuallyMatchedItemIds.remove(itemId);
  }

  void _rebuildAnalysis() {
    if (items.isEmpty) {
      analysis.value = null;
      return;
    }

    final estimate = _calculator.calculate(
      items.map(
        (item) => NutritionItemInput(
          reference: item.match?.toNutritionReference(),
          quantity: item.quantity,
          unit: item.unit,
          gramsOverride: item.gramsOverride,
        ),
      ),
    );
    final mealNutrition = MealNutrition.fromProfile(estimate.total);

    analysis.value = MealAnalysis(
      items: items.map((item) => item.toMealFoodItem()).toList(growable: false),
      ingredients: ingredients.toList(growable: false),
      nutrition: mealNutrition.hasAnyNutrition ? mealNutrition : null,
      providerId: _recognition?.providerId ?? _recognitionProvider.providerId,
      modelId: _recognition?.modelId ?? _recognitionProvider.modelId,
      promptVersion:
          _recognition?.promptVersion ?? _recognitionProvider.promptVersion,
      recognizedAt: _recognition?.recognizedAt ?? DateTime.now(),
      overallConfidence: _recognition?.averageConfidence,
    );
  }

  void _setAnalysisError(String message) {
    if (_isClosed) {
      return;
    }

    analysis.value = null;
    analysisError.value = message;
  }

  void _saveFailure(String message, String title) {
    saveError.value = message;
    _showMessage(title: title, message: message);
  }

  Future<void> _cleanupUploadAfterClose(
    Future<UploadedMealImage> upload,
  ) async {
    try {
      final uploaded = await upload;
      await _deleteUploadedImage(uploaded);
    } catch (_) {
      // A failed upload has no object to clean up. Storage already attempts
      // cleanup if the download URL failed after the object was written.
    }
  }

  Future<void> _deleteUploadedImage(UploadedMealImage image) async {
    try {
      await _imageStorage.delete(image.storagePath);
    } catch (_) {
      // Cleanup is best-effort and must never block closing the screen.
    }
  }

  String _messageFor(
    Object error, {
    String fallback = 'Could not save this meal. Please try again.',
  }) {
    if (error is FirestoreException) {
      return error.message;
    }

    if (error is MealRepositoryException) {
      return error.message;
    }

    if (error is MealImageStorageException) {
      return error.message;
    }

    return fallback;
  }

  String _recognitionMessage(FoodRecognitionException error) {
    return switch (error.type) {
      FoodRecognitionFailureType.missingApiKey => error.message,
      FoodRecognitionFailureType.invalidApiKey => error.message,
      FoodRecognitionFailureType.invalidRequest => error.message,
      FoodRecognitionFailureType.unsupportedImage => error.message,
      FoodRecognitionFailureType.timeout => error.message,
      FoodRecognitionFailureType.rateLimited => error.message,
      FoodRecognitionFailureType.network => error.message,
      FoodRecognitionFailureType.malformedResponse => error.message,
      FoodRecognitionFailureType.noFoodDetected => error.message,
      FoodRecognitionFailureType.unavailable => error.message,
    };
  }

  String _referenceMessage(FoodReferenceException error) => error.message;

  static String _normalizeName(String value) {
    return value.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  MealImage? _extractMealImage(dynamic arguments) {
    if (arguments is MealImage) {
      return arguments;
    }

    if (arguments is Map<String, dynamic>) {
      final image = arguments['image'];

      if (image is MealImage) {
        return image;
      }
    }

    if (arguments is Map) {
      final image = arguments['image'];

      if (image is MealImage) {
        return image;
      }
    }

    return null;
  }

  void _showMessage({required String title, required String message}) {
    final context = Get.context;
    if (_isClosed || context == null) {
      return;
    }

    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) {
      return;
    }

    final theme = Theme.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          elevation: 0,
          backgroundColor: AppColors.surfaceSecondary,
          margin: const EdgeInsets.all(AppTheme.spaceLg),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            side: BorderSide(color: AppColors.border.withValues(alpha: 0.8)),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                message,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      );
  }
}
