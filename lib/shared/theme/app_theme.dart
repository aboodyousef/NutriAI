import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_text_styles.dart';

/// Application-wide Material 3 theme and shared layout tokens.
abstract final class AppTheme {
  // Spacing scale, in logical pixels.
  static const double spaceXs = 4;
  static const double spaceSm = 8;
  static const double spaceMd = 12;
  static const double spaceLg = 16;
  static const double spaceXl = 24;
  static const double spaceXxl = 32;
  static const double space3xl = 40;
  static const double space4xl = 56;

  // Corner radii, in logical pixels.
  static const double radiusSm = 9;
  static const double radiusMd = 13;
  static const double radiusLg = 18;
  static const double radiusXl = 24;
  static const double radiusXxl = 32;
  static const double radiusPill = 999;

  // Layout.
  static const double maxContentWidth = 780;
  static const double maxReadingWidth = 620;

  /// Restrained elevation used by raised surfaces and floating controls.
  static final List<BoxShadow> softShadow = <BoxShadow>[
    BoxShadow(
      color: AppColors.forest.withValues(alpha: 0.055),
      blurRadius: 30,
      offset: const Offset(0, 12),
    ),
  ];

  /// Light-first color scheme built exclusively from [AppColors].
  static const ColorScheme colorScheme = ColorScheme.light(
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    primaryContainer: AppColors.surfaceTertiary,
    onPrimaryContainer: AppColors.forest,
    secondary: AppColors.forest,
    onSecondary: AppColors.onPrimary,
    secondaryContainer: AppColors.surfaceSecondary,
    onSecondaryContainer: AppColors.forest,
    tertiary: AppColors.success,
    onTertiary: AppColors.onPrimary,
    error: AppColors.error,
    onError: AppColors.onError,
    errorContainer: Color(0xFFF5E4E0),
    onErrorContainer: AppColors.error,
    surface: AppColors.surface,
    onSurface: AppColors.onSurface,
    surfaceContainerLowest: AppColors.background,
    surfaceContainerLow: AppColors.surface,
    surfaceContainer: AppColors.surfaceSecondary,
    surfaceContainerHigh: AppColors.surfaceSecondary,
    surfaceContainerHighest: AppColors.surfaceTertiary,
    onSurfaceVariant: AppColors.textSecondary,
    outline: AppColors.border,
    outlineVariant: AppColors.border,
    shadow: Colors.black,
    scrim: Colors.black,
    inverseSurface: AppColors.forest,
    onInverseSurface: AppColors.onPrimary,
    inversePrimary: AppColors.accent,
    surfaceTint: AppColors.transparent,
  );

  /// The primary application theme.
  static final ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: AppColors.background,
    textTheme: AppTextStyles.textTheme,
    appBarTheme: _appBarTheme,
    cardTheme: _cardTheme,
    elevatedButtonTheme: _elevatedButtonTheme,
    outlinedButtonTheme: _outlinedButtonTheme,
    textButtonTheme: _textButtonTheme,
    iconButtonTheme: _iconButtonTheme,
    inputDecorationTheme: _inputDecorationTheme,
    bottomNavigationBarTheme: _bottomNavigationBarTheme,
    dividerTheme: _dividerTheme,
    snackBarTheme: _snackBarTheme,
    switchTheme: _switchTheme,
    progressIndicatorTheme: _progressIndicatorTheme,
    bottomSheetTheme: _bottomSheetTheme,
    dialogTheme: _dialogTheme,
    datePickerTheme: _datePickerTheme,
  );

  /// Backwards-compatible alias for code that referenced the former theme
  /// name. NutriAI now ships with the light editorial identity.
  static ThemeData get darkTheme => lightTheme;

  static const AppBarTheme _appBarTheme = AppBarTheme(
    backgroundColor: AppColors.background,
    foregroundColor: AppColors.textPrimary,
    surfaceTintColor: AppColors.transparent,
    elevation: 0,
    scrolledUnderElevation: 0,
    centerTitle: false,
    titleTextStyle: AppTextStyles.titleLarge,
    iconTheme: IconThemeData(color: AppColors.textPrimary, size: 24),
    actionsIconTheme: IconThemeData(color: AppColors.textPrimary, size: 24),
    systemOverlayStyle: SystemUiOverlayStyle(
      statusBarColor: AppColors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.background,
      systemNavigationBarIconBrightness: Brightness.dark,
      systemNavigationBarDividerColor: AppColors.transparent,
    ),
  );

  static const CardThemeData _cardTheme = CardThemeData(
    color: AppColors.surface,
    shadowColor: AppColors.transparent,
    surfaceTintColor: AppColors.transparent,
    elevation: 0,
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(radiusXl)),
      side: BorderSide(color: AppColors.border),
    ),
  );

  static final ElevatedButtonThemeData _elevatedButtonTheme =
      ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          disabledBackgroundColor: AppColors.surfaceSecondary,
          disabledForegroundColor: AppColors.textSecondary,
          shadowColor: AppColors.transparent,
          elevation: 0,
          minimumSize: const Size(64, 54),
          padding: const EdgeInsets.symmetric(
            horizontal: spaceXl,
            vertical: spaceLg,
          ),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(radiusLg)),
          ),
          textStyle: AppTextStyles.labelLarge.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            letterSpacing: 0,
          ),
        ),
      );

  static final OutlinedButtonThemeData _outlinedButtonTheme =
      OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.transparent,
          foregroundColor: AppColors.textPrimary,
          disabledForegroundColor: AppColors.textSecondary,
          side: BorderSide(color: AppColors.border.withValues(alpha: 0.9)),
          minimumSize: const Size(64, 54),
          padding: const EdgeInsets.symmetric(
            horizontal: spaceXl,
            vertical: spaceLg,
          ),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(radiusLg)),
          ),
          textStyle: AppTextStyles.labelLarge.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            letterSpacing: 0,
          ),
        ),
      );

  static final TextButtonThemeData _textButtonTheme = TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: AppColors.primary,
      overlayColor: AppColors.primary.withValues(alpha: 0.08),
      padding: const EdgeInsets.symmetric(
        horizontal: spaceMd,
        vertical: spaceSm,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(radiusMd)),
      ),
      textStyle: AppTextStyles.labelLarge,
    ),
  );

  static final IconButtonThemeData _iconButtonTheme = IconButtonThemeData(
    style: IconButton.styleFrom(
      foregroundColor: AppColors.textPrimary,
      overlayColor: AppColors.primary.withValues(alpha: 0.08),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(radiusMd)),
      ),
    ),
  );

  static const OutlineInputBorder _defaultInputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(radiusLg)),
    borderSide: BorderSide(color: AppColors.border),
  );

  static const OutlineInputBorder _focusedInputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(radiusLg)),
    borderSide: BorderSide(color: AppColors.primary, width: 1.5),
  );

  static const OutlineInputBorder _errorInputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(radiusLg)),
    borderSide: BorderSide(color: AppColors.error),
  );

  static const OutlineInputBorder _focusedErrorInputBorder = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(radiusLg)),
    borderSide: BorderSide(color: AppColors.error, width: 1.5),
  );

  static final InputDecorationTheme _inputDecorationTheme =
      InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: spaceLg,
          vertical: spaceLg,
        ),
        hintStyle: AppTextStyles.bodyMedium.copyWith(
          color: AppColors.textSecondary,
        ),
        labelStyle: AppTextStyles.bodyMedium.copyWith(
          color: AppColors.textSecondary,
        ),
        floatingLabelStyle: AppTextStyles.labelMedium.copyWith(
          color: AppColors.primary,
        ),
        helperStyle: AppTextStyles.bodySmall.copyWith(
          color: AppColors.textSecondary,
        ),
        errorStyle: AppTextStyles.bodySmall.copyWith(color: AppColors.error),
        prefixIconColor: AppColors.textSecondary,
        suffixIconColor: AppColors.textSecondary,
        border: _defaultInputBorder,
        enabledBorder: _defaultInputBorder,
        disabledBorder: _defaultInputBorder,
        focusedBorder: _focusedInputBorder,
        errorBorder: _errorInputBorder,
        focusedErrorBorder: _focusedErrorInputBorder,
      );

  static final BottomNavigationBarThemeData _bottomNavigationBarTheme =
      BottomNavigationBarThemeData(
        backgroundColor: AppColors.surface,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textSecondary,
        selectedIconTheme: const IconThemeData(
          color: AppColors.primary,
          size: 24,
        ),
        unselectedIconTheme: const IconThemeData(
          color: AppColors.textSecondary,
          size: 24,
        ),
        selectedLabelStyle: AppTextStyles.labelMedium.copyWith(
          color: AppColors.primary,
        ),
        unselectedLabelStyle: AppTextStyles.labelMedium.copyWith(
          color: AppColors.textSecondary,
        ),
        showSelectedLabels: true,
        showUnselectedLabels: true,
      );

  static final DividerThemeData _dividerTheme = DividerThemeData(
    color: AppColors.border.withValues(alpha: 0.65),
    thickness: 1,
    space: spaceLg,
    indent: 0,
    endIndent: 0,
  );

  static const SnackBarThemeData _snackBarTheme = SnackBarThemeData(
    backgroundColor: AppColors.surfaceSecondary,
    contentTextStyle: AppTextStyles.bodyMedium,
    actionTextColor: AppColors.primary,
    behavior: SnackBarBehavior.floating,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(radiusMd)),
    ),
    elevation: 0,
  );

  static final SwitchThemeData _switchTheme = SwitchThemeData(
    thumbColor: WidgetStateProperty.resolveWith<Color?>(
      (states) => states.contains(WidgetState.selected)
          ? AppColors.onPrimary
          : AppColors.textSecondary,
    ),
    trackColor: WidgetStateProperty.resolveWith<Color?>(
      (states) => states.contains(WidgetState.selected)
          ? AppColors.primary
          : AppColors.surfaceSecondary,
    ),
    trackOutlineColor: WidgetStateProperty.resolveWith<Color?>(
      (states) => states.contains(WidgetState.selected)
          ? AppColors.primary
          : AppColors.border,
    ),
  );

  static const ProgressIndicatorThemeData _progressIndicatorTheme =
      ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: AppColors.surfaceSecondary,
        circularTrackColor: AppColors.surfaceSecondary,
      );

  static const BottomSheetThemeData _bottomSheetTheme = BottomSheetThemeData(
    backgroundColor: AppColors.surface,
    modalBackgroundColor: AppColors.surface,
    surfaceTintColor: AppColors.transparent,
    showDragHandle: true,
    dragHandleColor: AppColors.border,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(radiusXl)),
    ),
  );

  static const DialogThemeData _dialogTheme = DialogThemeData(
    backgroundColor: AppColors.surface,
    surfaceTintColor: AppColors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(radiusXl)),
    ),
    titleTextStyle: AppTextStyles.titleMedium,
    contentTextStyle: AppTextStyles.bodySmall,
  );

  static const DatePickerThemeData _datePickerTheme = DatePickerThemeData(
    backgroundColor: AppColors.surface,
    surfaceTintColor: AppColors.transparent,
    headerBackgroundColor: AppColors.surfaceSecondary,
    headerForegroundColor: AppColors.textPrimary,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(radiusXl)),
    ),
  );
}
