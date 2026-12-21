import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:nutriai/shared/routing/app_routes.dart';
import 'package:nutriai/shared/theme/app_colors.dart';
import 'package:nutriai/shared/theme/app_theme.dart';
import 'package:nutriai/core/firebase/exceptions/firestore_exception.dart';
import 'package:nutriai/features/auth/presentation/controllers/auth_controller.dart';
import 'package:nutriai/features/meal_history/domain/entities/daily_nutrition_summary.dart';
import 'package:nutriai/features/meal_history/domain/entities/meal.dart';
import 'package:nutriai/features/meal_history/domain/repositories/meal_repository.dart';
import 'package:nutriai/features/meal_history/domain/repositories/meal_repository_exception.dart';
import 'package:nutriai/features/meal_history/domain/usecases/delete_meal_usecase.dart';

import '../widgets/meal_details_sheet.dart';

/// Presentation state for the Meal History screen.
///
/// The controller owns the selected day and watches the authenticated user's
/// persisted meals for that day. It never fabricates nutrition values or meal
/// content when no persisted data exists.
class MealHistoryController extends GetxController {
  MealHistoryController({
    required MealRepository repository,
    DeleteMealUseCase? deleteMealUseCase,
    AuthController? authController,
  }) : _repository = repository,
       _deleteMealUseCase = deleteMealUseCase,
       _authController = authController;

  static const int _dayPageSize = 50;
  static const int _maxPageSize = 200;

  final MealRepository _repository;
  final DeleteMealUseCase? _deleteMealUseCase;
  final AuthController? _authController;

  final Rx<DateTime> selectedDate = _dayOnly(DateTime.now()).obs;
  final RxList<Meal> meals = <Meal>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool isLoadingMore = false.obs;
  final RxBool hasMoreMeals = true.obs;
  final RxBool isDeleting = false.obs;
  final Rxn<String> errorMessage = Rxn<String>();
  final Rxn<String> deleteError = Rxn<String>();
  final Rxn<String> storageCleanupNotice = Rxn<String>();

  StreamSubscription<List<Meal>>? _subscription;
  Worker? _authWorker;
  bool _isClosed = false;
  int _streamOperation = 0;
  Completer<void>? _refreshCompleter;
  String? _sessionUid;
  int _visibleLimit = _dayPageSize;

  @override
  void onInit() {
    super.onInit();

    final authController = _authController;
    if (authController != null) {
      _sessionUid = authController.currentUser.value?.uid;
      _authWorker = ever(authController.currentUser, (user) {
        final nextUid = user?.uid;
        if (nextUid == _sessionUid) {
          return;
        }

        _sessionUid = nextUid;
        _startWatching(resetPaging: true);
      });
    }

    _startWatching(resetPaging: true);
  }

  @override
  void onClose() {
    _isClosed = true;
    _streamOperation += 1;
    _authWorker?.dispose();
    _authWorker = null;
    _subscription?.cancel();
    _subscription = null;
    _completeRefresh();
    super.onClose();
  }

  /// Whether the selected day is today.
  bool get isToday => _isSameDay(selectedDate.value, DateTime.now());

  /// Whether the user can move to a later day.
  bool get canGoForward => !isToday;

  /// Label shown in the date selector.
  String get selectedDateLabel {
    final date = selectedDate.value;
    final today = _dayOnly(DateTime.now());
    final yesterday = today.subtract(const Duration(days: 1));

    if (_isSameDay(date, today)) {
      return 'Today';
    }

    if (_isSameDay(date, yesterday)) {
      return 'Yesterday';
    }

    return '${_weekdayName(date.weekday)}, ${_monthName(date.month)} ${date.day}';
  }

  /// Supporting date string shown in the date selector.
  String get selectedDateSubLabel {
    final date = selectedDate.value;

    if (isToday) {
      return '${_monthName(date.month)} ${date.day}, ${date.year}';
    }

    return '${date.year} · ${_monthName(date.month)} ${date.day}';
  }

  /// Aggregated totals for the selected day.
  DailyNutritionSummary get dailySummary =>
      DailyNutritionSummary.fromMeals(meals);

  /// Returns a short context note for the summary card.
  String? get summaryNote {
    final summary = dailySummary;

    if (isLoading.value) {
      return null;
    }

    if (errorMessage.value != null) {
      return 'Saved meals could not be loaded for this day.';
    }

    if (summary.isEmpty) {
      return 'No meals recorded for this day. Scan a meal to add it.';
    }

    if (summary.hasPendingNutrition) {
      return 'Nutrition totals appear only when every logged meal has complete values.';
    }

    return null;
  }

  /// Opens the scanner route from the History screen.
  void openScanner() {
    Get.toNamed<void>(AppRoutes.scanner);
  }

  /// Reloads the selected day and resets pagination.
  @override
  Future<void> refresh() => _startWatching(resetPaging: true);

  /// Loads an additional page of older meals for the selected day.
  Future<void> loadMoreMeals() async {
    if (_isClosed ||
        isLoading.value ||
        isLoadingMore.value ||
        !hasMoreMeals.value ||
        _visibleLimit >= _maxPageSize) {
      return;
    }

    _visibleLimit = (_visibleLimit + _dayPageSize)
        .clamp(1, _maxPageSize)
        .toInt();
    await _startWatching(loadingMore: true);
  }

  /// Deletes a persisted meal after the caller has confirmed the action.
  Future<void> deleteMeal(Meal meal) async {
    final deleteMealUseCase = _deleteMealUseCase;
    if (_isClosed || isDeleting.value) {
      return;
    }

    if (deleteMealUseCase == null) {
      deleteError.value = 'Meal removal is not available right now.';
      _showMessage(title: 'Could not remove meal', message: deleteError.value!);
      return;
    }

    isDeleting.value = true;
    deleteError.value = null;
    storageCleanupNotice.value = null;

    try {
      final outcome = await deleteMealUseCase(
        meal.id,
        userId: _authController?.currentUser.value?.uid,
        imageStoragePath: meal.imageStoragePath,
      );
      if (!_isClosed) {
        meals.removeWhere((entry) => entry.id == meal.id);

        // A Storage cleanup failure is reported separately: the Firestore
        // deletion already succeeded and must still appear successful.
        String message = 'The saved meal was removed from your history.';
        if (outcome.storageCleanupFailed) {
          storageCleanupNotice.value =
              'The meal photo could not be cleaned up yet. It will be retried later.';
          message += ' ${storageCleanupNotice.value!}';
        }

        _showMessage(title: 'Meal removed', message: message);
      }
    } catch (error) {
      if (!_isClosed) {
        deleteError.value = _messageFor(error);
        _showMessage(
          title: 'Could not remove meal',
          message: deleteError.value!,
        );
      }
    } finally {
      if (!_isClosed) {
        isDeleting.value = false;
      }
    }
  }

  /// Moves the selected day by [deltaDays].
  void shiftDay(int deltaDays) {
    if (deltaDays == 0) {
      return;
    }

    final today = _dayOnly(DateTime.now());
    final next = _dayOnly(selectedDate.value.add(Duration(days: deltaDays)));

    if (next.isAfter(today)) {
      return;
    }

    _selectDate(next);
  }

  /// Prompts the user for a different day using the platform date picker.
  Future<void> pickDate() async {
    final context = Get.context;
    if (context == null) {
      return;
    }

    final today = _dayOnly(DateTime.now());
    final current = selectedDate.value;
    final firstDate = DateTime(today.year - 5);

    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: firstDate,
      lastDate: today,
      helpText: 'Select a day',
    );

    if (picked == null) {
      return;
    }

    _selectDate(_dayOnly(picked));
  }

  /// Opens the details sheet for [meal].
  void openMealDetails(Meal meal) {
    final context = Get.context;
    if (context == null) {
      return;
    }

    unawaited(
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        barrierColor: AppColors.background.withValues(alpha: 0.7),
        builder: (context) =>
            MealDetailsSheet(meal: meal, onDelete: () => deleteMeal(meal)),
      ),
    );
  }

  void _selectDate(DateTime date) {
    if (_isSameDay(date, selectedDate.value)) {
      return;
    }

    selectedDate.value = date;
    unawaited(_startWatching(resetPaging: true));
  }

  Future<void> _startWatching({
    bool resetPaging = false,
    bool loadingMore = false,
  }) async {
    if (_isClosed) {
      return;
    }

    if (resetPaging) {
      _visibleLimit = _dayPageSize;
      hasMoreMeals.value = true;
    }

    _subscription?.cancel();
    _subscription = null;
    _streamOperation += 1;
    final operation = _streamOperation;
    final completer = Completer<void>();
    _refreshCompleter = completer;
    errorMessage.value = null;

    if (loadingMore) {
      isLoadingMore.value = true;
    } else {
      isLoading.value = true;
      isLoadingMore.value = false;
    }

    final hasSession = _authController?.currentUser.value != null;
    if (_authController != null && !hasSession) {
      meals.clear();
      isLoading.value = false;
      isLoadingMore.value = false;
      hasMoreMeals.value = false;
      if (!completer.isCompleted) {
        completer.complete();
      }
      return completer.future;
    }

    try {
      _subscription = _repository
          .watchMealsForDay(selectedDate.value, limit: _visibleLimit)
          .listen(
            (entries) {
              if (_isClosed || operation != _streamOperation) {
                return;
              }

              meals.assignAll(entries);
              errorMessage.value = null;
              isLoading.value = false;
              isLoadingMore.value = false;
              hasMoreMeals.value =
                  entries.length >= _visibleLimit &&
                  _visibleLimit < _maxPageSize;
              if (!completer.isCompleted) {
                completer.complete();
              }
            },
            onError: (Object error) {
              if (_isClosed || operation != _streamOperation) {
                return;
              }

              meals.clear();
              errorMessage.value = _messageFor(error);
              isLoading.value = false;
              isLoadingMore.value = false;
              hasMoreMeals.value = false;
              if (!completer.isCompleted) {
                completer.complete();
              }
            },
          );
    } catch (error) {
      meals.clear();
      errorMessage.value = _messageFor(error);
      isLoading.value = false;
      isLoadingMore.value = false;
      hasMoreMeals.value = false;
      if (!completer.isCompleted) {
        completer.complete();
      }
    }

    return completer.future;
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

    return 'Could not load meals for this day. Please try again.';
  }

  static DateTime _dayOnly(DateTime value) {
    return DateTime(value.year, value.month, value.day);
  }

  static bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  static String _weekdayName(int weekday) {
    const weekdays = <String>[
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];

    return weekdays[weekday - 1];
  }

  static String _monthName(int month) {
    const months = <String>[
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return months[month - 1];
  }
}
