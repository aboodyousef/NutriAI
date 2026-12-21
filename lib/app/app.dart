import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:nutriai/core/storage/app_settings_store.dart';

import 'bindings/initial_binding.dart';
import 'routes/app_pages.dart';
import 'package:nutriai/shared/routing/app_routes.dart';
import 'package:nutriai/shared/theme/app_theme.dart';

/// Root widget and application bootstrap for NutriAI.
class App extends StatelessWidget {
  const App({super.key, this.settingsStore});

  /// Locally persisted app flags. Production passes the Hive store; tests and a
  /// storage-open failure use the in-memory fallback.
  final AppSettingsStore? settingsStore;

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'NutriAI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      themeMode: ThemeMode.light,
      defaultTransition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 260),
      initialRoute: AppRoutes.initial,
      initialBinding: InitialBinding(settingsStore: settingsStore),
      getPages: AppPages.pages,
    );
  }
}
