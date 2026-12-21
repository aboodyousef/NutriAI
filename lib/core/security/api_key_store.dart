import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Stable key names used by secure storage and compile-time configuration.
///
/// Keys must never be committed to source control or written to logs.
abstract final class ApiKeyNames {
  static const String gemini = 'nutriai.gemini.api_key';
  static const String usda = 'nutriai.usda.api_key';
}

/// Read/write contract for sensitive provider credentials.
abstract interface class ApiKeyStore {
  Future<String?> read(String name);

  Future<void> write(String name, String value);

  Future<void> delete(String name);
}

/// Android/iOS secure-storage implementation.
///
/// Android uses encrypted shared preferences. Values are never printed or
/// included in exception messages by this class.
class SecureApiKeyStore implements ApiKeyStore {
  SecureApiKeyStore({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(encryptedSharedPreferences: true),
          );

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String name) async {
    final value = await _storage.read(key: name);
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  @override
  Future<void> write(String name, String value) async {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(value, 'value', 'An API key cannot be empty.');
    }

    await _storage.write(key: name, value: trimmed);
  }

  @override
  Future<void> delete(String name) => _storage.delete(key: name);
}

/// Compile-time fallback supplied through `--dart-define`.
///
/// The values are not present in repository source. They are still embedded in
/// the compiled application, so production builds should proxy provider calls
/// through a trusted backend or apply strict API key restrictions.
class EnvironmentApiKeyStore implements ApiKeyStore {
  const EnvironmentApiKeyStore();

  static const String _gemini = String.fromEnvironment('GEMINI_API_KEY');
  static const String _usda = String.fromEnvironment('USDA_API_KEY');

  @override
  Future<String?> read(String name) async {
    final value = name == ApiKeyNames.gemini
        ? _gemini
        : name == ApiKeyNames.usda
        ? _usda
        : '';
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  @override
  Future<void> write(String name, String value) {
    throw UnsupportedError(
      'Compile-time API keys cannot be written at runtime.',
    );
  }

  @override
  Future<void> delete(String name) {
    throw UnsupportedError(
      'Compile-time API keys cannot be deleted at runtime.',
    );
  }
}

/// Reads secure storage first and falls back to compile-time configuration.
class FallbackApiKeyStore implements ApiKeyStore {
  const FallbackApiKeyStore({required this.primary, required this.fallback});

  final ApiKeyStore primary;
  final ApiKeyStore fallback;

  @override
  Future<String?> read(String name) async {
    final secureValue = await primary.read(name);
    if (secureValue != null) {
      return secureValue;
    }

    return fallback.read(name);
  }

  @override
  Future<void> write(String name, String value) => primary.write(name, value);

  @override
  Future<void> delete(String name) => primary.delete(name);
}
