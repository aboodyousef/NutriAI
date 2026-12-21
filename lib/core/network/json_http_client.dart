import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:dio/dio.dart';

/// Minimal HTTP response used by provider and reference-data integrations.
///
/// The client never logs or exposes request URLs, headers, or bodies. Callers
/// receive only the status code, decoded JSON, raw text, and response headers
/// needed to handle provider-specific errors.
class JsonHttpResponse {
  const JsonHttpResponse({
    required this.statusCode,
    this.json,
    this.body,
    this.headers = const <String, String>{},
  });

  /// HTTP status code. Zero means that no response status was available.
  final int statusCode;

  /// Decoded JSON object, when the response contained one.
  final Map<String, dynamic>? json;

  /// Raw response text, when available.
  final String? body;

  /// Lower-cased response headers with their first value.
  final Map<String, String> headers;

  bool get isSuccess => statusCode >= 200 && statusCode < 300;
}

/// Transport failure without sensitive request details.
class JsonHttpException implements Exception {
  const JsonHttpException({
    this.statusCode,
    required this.message,
    this.isTimeout = false,
    this.isNetwork = false,
    this.retryAfter,
  });

  /// HTTP status when a response was received.
  final int? statusCode;

  /// User-safe failure summary. Never contains URLs, keys, or request bodies.
  final String message;

  final bool isTimeout;
  final bool isNetwork;

  /// Value of a `Retry-After` header, when the server supplied one.
  final Duration? retryAfter;

  @override
  String toString() =>
      'JsonHttpException(${statusCode ?? 'network'}): $message';
}

/// Thin, testable JSON transport used by AI and USDA integrations.
abstract interface class JsonHttpClient {
  Future<JsonHttpResponse> getJson(
    Uri uri, {
    required Map<String, String> headers,
    Duration timeout = const Duration(seconds: 30),
  });

  Future<JsonHttpResponse> postJson(
    Uri uri, {
    required Map<String, String> headers,
    required Object body,
    Duration timeout = const Duration(seconds: 60),
  });
}

/// Dio-backed [JsonHttpClient].
///
/// `validateStatus` is enabled so provider integrations can map 4xx/5xx status
/// codes themselves. The client intentionally does not install a logger.
class DioJsonHttpClient implements JsonHttpClient {
  DioJsonHttpClient({
    Dio? dio,
    Duration connectTimeout = const Duration(seconds: 15),
  }) : _dio =
           dio ??
           Dio(
             BaseOptions(
               connectTimeout: connectTimeout,
               receiveTimeout: const Duration(seconds: 60),
               sendTimeout: const Duration(seconds: 60),
             ),
           );

  final Dio _dio;

  @override
  Future<JsonHttpResponse> getJson(
    Uri uri, {
    required Map<String, String> headers,
    Duration timeout = const Duration(seconds: 30),
  }) {
    return _request(uri, method: 'GET', headers: headers, timeout: timeout);
  }

  @override
  Future<JsonHttpResponse> postJson(
    Uri uri, {
    required Map<String, String> headers,
    required Object body,
    Duration timeout = const Duration(seconds: 60),
  }) {
    return _request(
      uri,
      method: 'POST',
      headers: headers,
      body: body,
      timeout: timeout,
    );
  }

  Future<JsonHttpResponse> _request(
    Uri uri, {
    required String method,
    required Map<String, String> headers,
    required Duration timeout,
    Object? body,
  }) async {
    try {
      final response = await _dio.request<dynamic>(
        uri.toString(),
        data: body,
        options: Options(
          method: method,
          headers: headers,
          responseType: ResponseType.json,
          validateStatus: (_) => true,
          receiveTimeout: timeout,
          sendTimeout: timeout,
        ),
      );

      return _toJsonResponse(response);
    } on DioException catch (error) {
      final type = error.type;
      final isTimeout =
          type == DioExceptionType.connectionTimeout ||
          type == DioExceptionType.sendTimeout ||
          type == DioExceptionType.receiveTimeout;
      final isNetwork =
          type == DioExceptionType.connectionError ||
          type == DioExceptionType.badCertificate ||
          type == DioExceptionType.unknown ||
          type == DioExceptionType.cancel;

      throw JsonHttpException(
        message: isTimeout
            ? 'The request timed out.'
            : isNetwork
            ? 'The network request could not be completed.'
            : 'The request failed.',
        isTimeout: isTimeout,
        isNetwork: isNetwork,
      );
    }
  }

  JsonHttpResponse _toJsonResponse(Response<dynamic> response) {
    final data = response.data;
    Map<String, dynamic>? json;
    String? body;

    if (data is Map) {
      json = Map<String, dynamic>.from(data);
    } else if (data is String) {
      body = data;
      final decoded = _tryDecodeJson(data);
      if (decoded is Map) {
        json = Map<String, dynamic>.from(decoded);
      }
    } else if (data is List) {
      json = <String, dynamic>{'data': data};
    }

    final responseHeaders = <String, String>{};
    response.headers.forEach((name, values) {
      if (values.isNotEmpty) {
        responseHeaders[name.toLowerCase()] = values.first;
      }
    });

    final retryAfter = _parseRetryAfter(responseHeaders['retry-after']);
    return JsonHttpResponse(
      statusCode: response.statusCode ?? 0,
      json: json,
      body: body,
      headers: <String, String>{
        ...responseHeaders,
        if (retryAfter != null) 'retry-after': '${retryAfter.inSeconds}',
      },
    );
  }

  static Object? _tryDecodeJson(String value) {
    try {
      return jsonDecode(value);
    } on FormatException {
      return null;
    }
  }

  static Duration? _parseRetryAfter(String? value) {
    if (value == null) {
      return null;
    }

    final seconds = int.tryParse(value.trim());
    if (seconds != null && seconds >= 0) {
      return Duration(seconds: seconds);
    }

    return null;
  }
}

/// Retry behavior shared by AI and USDA requests.
///
/// Only transient failures are retried: timeouts, network errors, rate limits,
/// request timeouts, and server failures. Configuration and malformed-response
/// failures are never retried.
class NetworkRetryPolicy {
  const NetworkRetryPolicy({
    this.maxAttempts = 3,
    this.baseDelay = const Duration(milliseconds: 700),
    this.maxDelay = const Duration(seconds: 5),
  }) : assert(maxAttempts > 0);

  final int maxAttempts;
  final Duration baseDelay;
  final Duration maxDelay;

  bool shouldRetry(JsonHttpException error) {
    if (error.isTimeout || error.isNetwork) {
      return true;
    }

    final status = error.statusCode;
    if (status == null) {
      return false;
    }

    return status == 408 || status == 429 || status >= 500;
  }

  Duration delayFor(int attempt, {Duration? retryAfter}) {
    if (retryAfter != null && retryAfter >= Duration.zero) {
      return retryAfter > maxDelay ? maxDelay : retryAfter;
    }

    final exponent = math.min(attempt, 8);
    final milliseconds = baseDelay.inMilliseconds * (1 << exponent);
    if (milliseconds <= 0) {
      return Duration.zero;
    }

    final bounded = math.min(milliseconds, maxDelay.inMilliseconds);
    return Duration(milliseconds: bounded);
  }
}

/// Injectable delay used by retry loops in tests.
typedef RetryDelay = Future<void> Function(Duration duration);

/// Default production retry delay.
Future<void> delayedRetry(Duration duration) => Future<void>.delayed(duration);
