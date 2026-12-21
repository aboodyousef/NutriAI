import 'package:hive_ce_flutter/hive_ce_flutter.dart';

/// Small local key-value store for app-level flags.
///
/// This is intentionally separate from account profile data. It currently
/// persists onboarding completion, which must survive process restarts before a
/// user signs in. Hive is an already-declared dependency; no new package or
/// storage backend is introduced.
abstract interface class AppSettingsStore {
  /// Reads a boolean flag, or `null` when it has never been written.
  Future<bool?> getBool(String key);

  /// Writes a boolean flag.
  Future<void> setBool(String key, bool value);
}

/// Non-persistent fallback used when local storage cannot be opened.
///
/// Tests can also inject this store to exercise persistence logic without
/// touching the file system.
class InMemoryAppSettingsStore implements AppSettingsStore {
  InMemoryAppSettingsStore([Map<String, Object?>? values])
    : _values = values ?? <String, Object?>{};

  final Map<String, Object?> _values;

  @override
  Future<bool?> getBool(String key) async {
    final value = _values[key];
    return value is bool ? value : null;
  }

  @override
  Future<void> setBool(String key, bool value) async {
    _values[key] = value;
  }
}

/// Hive-backed [AppSettingsStore].
///
/// [open] never prevents the application from starting: if Hive or the
/// application documents directory is unavailable, it returns `null` and the
/// bootstrap falls back to [InMemoryAppSettingsStore].
class HiveAppSettingsStore implements AppSettingsStore {
  HiveAppSettingsStore._(this._box);

  static const String boxName = 'app_settings';

  final Box<dynamic> _box;

  /// Opens the production settings box.
  static Future<HiveAppSettingsStore?> open() async {
    try {
      await Hive.initFlutter();
      final box = await Hive.openBox<dynamic>(boxName);
      return HiveAppSettingsStore._(box);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool?> getBool(String key) async {
    final value = _box.get(key);
    return value is bool ? value : null;
  }

  @override
  Future<void> setBool(String key, bool value) async {
    await _box.put(key, value);
  }
}
