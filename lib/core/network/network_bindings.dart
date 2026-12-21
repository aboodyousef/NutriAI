import 'package:get/get.dart';

import 'json_http_client.dart';

/// Registers the shared JSON transport once.
///
/// The transport is deliberately logger-free so API keys supplied through
/// headers or query parameters never reach application logs.
abstract final class CoreNetworkBindings {
  static void register() {
    if (!Get.isRegistered<JsonHttpClient>()) {
      Get.put<JsonHttpClient>(DioJsonHttpClient(), permanent: true);
    }
  }
}
