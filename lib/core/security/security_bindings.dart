import 'package:get/get.dart';

import 'api_key_store.dart';

/// Registers secure provider-key lookup for the app.
///
/// Keys are read from encrypted device storage first. A `--dart-define`
/// fallback supports development builds without committing secrets. No key is
/// ever written to logs or Firestore.
abstract final class CoreSecurityBindings {
  static void register() {
    if (!Get.isRegistered<ApiKeyStore>()) {
      Get.put<ApiKeyStore>(
        FallbackApiKeyStore(
          primary: SecureApiKeyStore(),
          fallback: const EnvironmentApiKeyStore(),
        ),
        permanent: true,
      );
    }
  }
}
