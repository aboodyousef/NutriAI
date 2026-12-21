import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:nutriai/shared/routing/app_routes.dart';
import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/core/firebase/exceptions/firestore_exception.dart';
import 'package:nutriai/features/auth/presentation/controllers/auth_controller.dart';
import 'package:nutriai/features/home/domain/entities/daily_nutrition_remaining.dart';
import 'package:nutriai/features/meal_history/domain/entities/daily_nutrition_summary.dart';
import 'package:nutriai/features/meal_history/domain/entities/meal.dart';
import 'package:nutriai/features/meal_history/domain/repositories/meal_repository.dart';
import 'package:nutriai/features/meal_history/domain/repositories/meal_repository_exception.dart';
import 'package:nutriai/features/profile/domain/entities/user_profile.dart';
import 'package:nutriai/features/profile/presentation/controllers/profile_controller.dart';

import '../models/meal_slot.dart';

/// Presentation state for the Home dashboard.
///
/// Account identity comes from the app-wide auth session. Meal data is loaded
/// from the authenticated user's persisted meal history for today. The screen
/// never fabricates meals or nutrition values.
class HomeController extends GetxController {
  HomeController({
    AuthController? authController,
    MealRepository? mealRepository,
    ProfileController? profileController,
  }) : _authController = authController,
       _mealRepository = mealRepository,
       _profileController = profileController;

  static const int homeDestinationIndex = 0;
  static const List<MealSlot> mealSlots = MealSlot.values;

  final AuthController? _authController;
  final MealRepository? _mealRepository;
  final ProfileController? _profileController;

  final RxInt selectedDestination = homeDestinationIndex.obs;
  final RxList<Meal> todayMeals = <Meal>[].obs;
  final RxBool isLoadingMeals = false.obs;
  final Rxn<String> mealError = Rxn<String>();

  StreamSubscription<List<Meal>>? _mealSubscription;
  Worker? _authWorker;
  bool _isClosed = false;
  int _streamOperation = 0;
  Completer<void>? _refreshCompleter;
  String? _sessionUid;

  @override
  void onInit() {
    super.onInit();

    final authController = _authController;
    if (authController == null || _mealRepository == null) {
      return;
    }

    _sessionUid = authController.currentUser.value?.uid;
    _authWorker = ever(authController.currentUser, (user) {
      final nextUid = user?.uid;
      if (nextUid == _sessionUid) {
        return;
      }

      _sessionUid = nextUid;
      _startWatchingMeals();
    });

    _startWatchingMeals();
  }

  @override
  void onClose() {
    _isClosed = true;
    _streamOperation += 1;
    _authWorker?.dispose();
    _authWorker = null;
    _mealSubscription?.cancel();
    _mealSubscription = null;
    _completeRefresh();
    super.onClose();
  }

  /// Safe greeting name for the header.
  String get displayName {
    final name = _authController?.displayName?.trim();
    if (name != null && name.isNotEmpty) {
      return name;
    }

    final email = _authController?.email?.trim();
    if (email != null && email.isNotEmpty) {
      return email.split('@').first;
    }

    return 'there';
  }

  /// Avatar initial shown in the header.
  String get avatarInitial {
    final name = displayName.trim();
    return name.isEmpty ? 'N' : name.substring(0, 1).toUpperCase();
  }

  /// Email address, shown only when a real value exists.
  String? get email => _authController?.email;

  /// Time-of-day greeting.
  String get greeting {
    final hour = DateTime.now().hour;

    if (hour < 12) {
      return 'Good morning';
    }

    if (hour < 17) {
      return 'Good afternoon';
    }

    return 'Good evening';
  }

  /// Aggregated totals for today's persisted meals.
  DailyNutritionSummary get dailySummary =>
      DailyNutritionSummary.fromMeals(todayMeals);

  /// The signed-in user's persisted daily targets.
  DailyNutritionTargets get dailyTargets =>
      _profileController?.currentProfile.dailyTargets ??
      const DailyNutritionTargets();

  /// Remaining allowance for each configured target.
  ///
  /// Values stay `null` when a target is unset or today's meals are incomplete.
  DailyNutritionRemaining get dailyRemaining => DailyNutritionRemaining.from(
    summary: dailySummary,
    targets: dailyTargets,
  );

  /// Whether at least one daily target has been configured.
  bool get hasConfiguredDailyTargets => dailyTargets.hasAnyTarget;

  /// Reloads today's meals.
  @override
  Future<void> refresh() {
    _startWatchingMeals();
    return _refreshCompleter?.future ?? Future<void>.value();
  }

  /// Navigates to the AI Food Scanner.
  void scanMeal() {
    Get.toNamed<void>(AppRoutes.scanner);
  }

  /// Returns meals for a Home slot.
  List<Meal> mealsForSlot(MealSlot slot) {
    return todayMeals.where((meal) => meal.mealType == slot.period).toList();
  }

  /// Navigates to the Add Meal path for [slot].
  void addMeal(MealSlot slot) {
    scanMeal();
  }

  /// Handles bottom navigation selection.
  void selectDestination(int index) {
    if (index == selectedDestination.value) {
      return;
    }

    if (index == 0) {
      selectedDestination.value = 0;
      return;
    }

    if (index == 1) {
      Get.offNamed<void>(AppRoutes.mealHistory);
      return;
    }

    if (index == 2) {
      Get.toNamed<void>(AppRoutes.scanner);
      return;
    }

    if (index == 3) {
      Get.offNamed<void>(AppRoutes.aiAssistant);
      return;
    }

    if (index == 4) {
      Get.offNamed<void>(AppRoutes.profile);
      return;
    }

    selectedDestination.value = index;
  }

  /// Informs the user where saved meals can be reviewed and removed.
  void showEditMealsMessage() {
    _showUpcomingMessage(
      title: 'Manage saved meals',
      message:
          'Review saved meals and remove entries from Meal History. Editing nutrition values will be added later.',
    );
  }

  void _startWatchingMeals() {
    final repository = _mealRepository;
    if (_isClosed || repository == null) {
      return;
    }

    _mealSubscription?.cancel();
    _mealSubscription = null;
    _streamOperation += 1;
    final operation = _streamOperation;
    mealError.value = null;

    if (_sessionUid == null) {
      todayMeals.clear();
      isLoadingMeals.value = false;
      _completeRefresh();
      return;
    }

    isLoadingMeals.value = true;
    _refreshCompleter = Completer<void>();

    try {
      _mealSubscription = repository
          .watchMealsForDay(DateTime.now())
          .listen(
            (meals) {
              if (_isClosed || operation != _streamOperation) {
                return;
              }

              todayMeals.assignAll(meals);
              mealError.value = null;
              isLoadingMeals.value = false;
              _completeRefresh();
            },
            onError: (Object error) {
              if (_isClosed || operation != _streamOperation) {
                return;
              }

              todayMeals.clear();
              mealError.value = _messageFor(error);
              isLoadingMeals.value = false;
              _completeRefresh();
            },
          );
    } catch (error) {
      todayMeals.clear();
      mealError.value = _messageFor(error);
      isLoadingMeals.value = false;
      _completeRefresh();
    }
  }

  void _completeRefresh() {
    final completer = _refreshCompleter;
    if (completer == null || completer.isCompleted) {
      return;
    }

    completer.complete();
  }

  String _messageFor(Object error) {
    if (error is FirestoreException) {
      return error.message;
    }

    if (error is MealRepositoryException) {
      return error.message;
    }

    return 'Could not load today\'s meals. Please try again.';
  }

  void _showUpcomingMessage({required String title, required String message}) {
    final context = Get.context;
    if (context == null) {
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
