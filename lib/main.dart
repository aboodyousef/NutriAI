import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/widgets.dart';

import 'package:nutriai/app/app.dart';
import 'package:nutriai/core/storage/app_settings_store.dart';
import 'package:nutriai/firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  final settingsStore =
      await HiveAppSettingsStore.open() ?? InMemoryAppSettingsStore();

  runApp(App(settingsStore: settingsStore));
}
