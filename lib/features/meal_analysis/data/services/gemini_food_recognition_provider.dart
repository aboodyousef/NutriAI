import 'dart:convert';
import 'dart:io';

import 'package:nutriai/core/media/image_format.dart';
import 'package:nutriai/core/network/json_http_client.dart';
import 'package:nutriai/core/security/api_key_store.dart';
import 'package:nutriai/features/meal_analysis/domain/entities/food_recognition_result.dart';
import 'package:nutriai/features/meal_analysis/domain/entities/recognized_food.dart';
import 'package:nutriai/features/meal_analysis/domain/exceptions/food_recognition_exception.dart';
import 'package:nutriai/features/meal_analysis/domain/repositories/food_recognition_provider.dart';

/// Gemini implementation of the provider-independent recognition contract.
///
/// The request asks for identities, visible ingredients, and portions only.
/// Calorie and macronutrient values are deliberately excluded from the schema
/// and are calculated separately from verified reference data.
class GeminiFoodRecognitionProvider implements FoodRecognitionProvider {
  GeminiFoodRecognitionProvider({
    required ApiKeyStore apiKeyStore,
    required JsonHttpClient httpClient,
    String model = defaultModel,
    Uri? endpoint,
    NetworkRetryPolicy retryPolicy = const NetworkRetryPolicy(),
    RetryDelay retryDelay = delayedRetry,
    int maxImageBytes = 10 * 1024 * 1024,
    this.promptVersion = defaultPromptVersion,
  }) : _apiKeyStore = apiKeyStore,
       _httpClient = httpClient,
       _model = model,
       _endpoint = endpoint ?? defaultEndpoint,
       _retryPolicy = retryPolicy,
       _retryDelay = retryDelay,
       _maxImageBytes = maxImageBytes;

  static const String defaultModel = 'gemini-3.5-flash-lite';

  /// Prompt and schema contract version persisted with recognized meals.
  static const String defaultPromptVersion = '2026-11-19.1';

  static final Uri defaultEndpoint = Uri.parse(
    'https://generativelanguage.googleapis.com/v1beta/interactions',
  );

  @override
  final String promptVersion;

  static const String _prompt = '''
You identify foods in a meal photo for a nutrition tracker. Return only JSON
that matches the supplied schema.

Rules:
1. Identify each distinct food or drink item visible in the photo.
2. Estimate the visible serving quantity and unit when the photo supports it.
   Use grams or standard household units such as piece, slice, cup, or bowl.
3. Never provide calories, energy, protein, carbohydrate, fat, or any other
   nutrition value. Nutrition is looked up separately from a verified database.
4. Set confidence from 0 to 1 for each item.
5. Set ambiguous to true and explain briefly when the identity or the portion
   cannot be determined confidently from the photo.
6. List only visible ingredients in visibleIngredients. Do not infer hidden
   ingredients.
7. Do not guess a brand name that is not visible.
8. If no food or drink is visible, return an empty foods list.
''';

  static const Map<String, Object?> _responseSchema = <String, Object?>{
    'type': 'object',
    'properties': <String, Object?>{
      'foods': <String, Object?>{
        'type': 'array',
        'maxItems': 20,
        'items': <String, Object?>{
          'type': 'object',
          'properties': <String, Object?>{
            'name': <String, Object?>{'type': 'string'},
            'quantity': <String, Object?>{'type': 'number', 'nullable': true},
            'unit': <String, Object?>{'type': 'string', 'nullable': true},
            'confidence': <String, Object?>{
              'type': 'number',
              'minimum': 0,
              'maximum': 1,
            },
            'ambiguous': <String, Object?>{'type': 'boolean'},
            'ambiguityReason': <String, Object?>{
              'type': 'string',
              'nullable': true,
            },
          },
          'required': <String>['name', 'confidence', 'ambiguous'],
        },
      },
      'visibleIngredients': <String, Object?>{
        'type': 'array',
        'maxItems': 50,
        'items': <String, Object?>{'type': 'string'},
      },
    },
    'required': <String>['foods', 'visibleIngredients'],
  };

  final ApiKeyStore _apiKeyStore;
  final JsonHttpClient _httpClient;
  final String _model;
  final Uri _endpoint;
  final NetworkRetryPolicy _retryPolicy;
  final RetryDelay _retryDelay;
  final int _maxImageBytes;

  @override
  String get providerId => 'gemini';

  @override
  String get modelId => _model;

  @override
  Future<FoodRecognitionResult> recognizeFoods(String imagePath) async {
    final apiKey = await _apiKeyStore.read(ApiKeyNames.gemini);
    if (apiKey == null) {
      throw const FoodRecognitionException(
        type: FoodRecognitionFailureType.missingApiKey,
        message:
            'AI analysis needs a Gemini API key. Configure one through secure '
            'storage or a build-time define, then try again.',
      );
    }

    final bytes = await _readImage(imagePath);
    final format = detectImageFormat(bytes);
    if (format == null) {
      throw const FoodRecognitionException(
        type: FoodRecognitionFailureType.unsupportedImage,
        message: 'Choose a JPEG, PNG, WebP, or HEIC meal photo.',
      );
    }

    final response = await _request(
      apiKey: apiKey,
      imageBase64: base64Encode(bytes),
      mimeType: format.mimeType,
    );

    return _parse(response, now: DateTime.now());
  }

  Future<List<int>> _readImage(String imagePath) async {
    try {
      final file = File(imagePath);
      final size = await file.length();
      if (size <= 0) {
        throw const FoodRecognitionException(
          type: FoodRecognitionFailureType.unsupportedImage,
          message: 'The selected photo is empty. Choose another image.',
        );
      }
      if (size > _maxImageBytes) {
        throw FoodRecognitionException(
          type: FoodRecognitionFailureType.unsupportedImage,
          message:
              'The photo is too large. Choose an image under '
              '${(_maxImageBytes / (1024 * 1024)).round()} MB.',
        );
      }

      return await file.readAsBytes();
    } on FoodRecognitionException {
      rethrow;
    } on FileSystemException {
      throw const FoodRecognitionException(
        type: FoodRecognitionFailureType.unsupportedImage,
        message: 'The selected photo could not be read. Choose it again.',
      );
    }
  }

  Future<JsonHttpResponse> _request({
    required String apiKey,
    required String imageBase64,
    required String mimeType,
  }) async {
    final body = <String, Object?>{
      'model': _model,
      'input': <Map<String, Object?>>[
        <String, Object?>{'type': 'text', 'text': _prompt},
        <String, Object?>{
          'type': 'image',
          'data': imageBase64,
          'mime_type': mimeType,
        },
      ],
      'response_format': <String, Object?>{
        'type': 'text',
        'mime_type': 'application/json',
        'schema': _responseSchema,
      },
    };

    final headers = <String, String>{
      'x-goog-api-key': apiKey,
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    JsonHttpException? lastError;

    for (var attempt = 0; attempt < _retryPolicy.maxAttempts; attempt++) {
      try {
        final response = await _httpClient.postJson(
          _endpoint,
          headers: headers,
          body: body,
        );

        if (response.isSuccess) {
          return response;
        }

        lastError = JsonHttpException(
          statusCode: response.statusCode,
          message: 'The AI provider returned an error.',
          retryAfter: _retryAfter(response),
        );
      } on JsonHttpException catch (error) {
        lastError = error;
      }

      final hasAnotherAttempt = attempt < _retryPolicy.maxAttempts - 1;
      if (!_retryPolicy.shouldRetry(lastError) || !hasAnotherAttempt) {
        throw _mapHttpFailure(lastError);
      }

      await _retryDelay(
        _retryPolicy.delayFor(attempt, retryAfter: lastError.retryAfter),
      );
    }

    throw _mapHttpFailure(
      lastError ??
          const JsonHttpException(
            message: 'The AI request could not be completed.',
          ),
    );
  }

  FoodRecognitionException _mapHttpFailure(JsonHttpException error) {
    if (error.isTimeout) {
      return const FoodRecognitionException(
        type: FoodRecognitionFailureType.timeout,
        message:
            'The AI request timed out. Check your connection and try again.',
      );
    }

    if (error.isNetwork) {
      return const FoodRecognitionException(
        type: FoodRecognitionFailureType.network,
        message:
            'The AI service could not be reached. Check your connection and try again.',
      );
    }

    final status = error.statusCode;
    if (status == 401 || status == 403) {
      return const FoodRecognitionException(
        type: FoodRecognitionFailureType.invalidApiKey,
        message:
            'The configured Gemini API key was rejected. Update the key and try again.',
      );
    }

    if (status == 429) {
      return FoodRecognitionException(
        type: FoodRecognitionFailureType.rateLimited,
        message:
            'The AI provider is rate limiting requests. Wait a moment and try again.',
        retryAfter: error.retryAfter,
      );
    }

    if (status == 400) {
      return const FoodRecognitionException(
        type: FoodRecognitionFailureType.invalidRequest,
        message:
            'The AI service rejected this photo request. Try a different photo.',
      );
    }

    return const FoodRecognitionException(
      type: FoodRecognitionFailureType.unavailable,
      message:
          'AI analysis is temporarily unavailable. Please try again later.',
    );
  }

  FoodRecognitionResult _parse(
    JsonHttpResponse response, {
    required DateTime now,
  }) {
    final payload = response.json ?? _decodeBody(response.body);
    if (payload == null) {
      throw const FoodRecognitionException(
        type: FoodRecognitionFailureType.malformedResponse,
        message: 'The AI response could not be read. Please try again.',
      );
    }

    final text = _extractText(payload);
    if (text == null || text.trim().isEmpty) {
      throw const FoodRecognitionException(
        type: FoodRecognitionFailureType.malformedResponse,
        message: 'The AI response did not contain a usable result.',
      );
    }

    final decoded = _decodeStructuredJson(text);
    if (decoded == null) {
      throw const FoodRecognitionException(
        type: FoodRecognitionFailureType.malformedResponse,
        message: 'The AI response was not valid JSON. Please try again.',
      );
    }

    final rawFoods = decoded['foods'];
    if (rawFoods is! Iterable) {
      throw const FoodRecognitionException(
        type: FoodRecognitionFailureType.malformedResponse,
        message: 'The AI response did not include a valid food list.',
      );
    }

    final foods = <RecognizedFood>[];
    for (final raw in rawFoods.take(20)) {
      if (raw is! Map) {
        continue;
      }

      final name = _string(raw['name']);
      final confidence = _confidence(raw['confidence']);
      if (name == null || confidence == null) {
        continue;
      }

      final quantity = _positiveDouble(raw['quantity']);
      final unit = _string(raw['unit']);
      final hasServing = quantity != null && unit != null;
      final ambiguous = raw['ambiguous'] == true;

      foods.add(
        RecognizedFood(
          name: name,
          confidence: confidence,
          quantity: hasServing ? quantity : null,
          unit: hasServing ? unit : null,
          isAmbiguous: ambiguous,
          ambiguityReason: _string(raw['ambiguityReason']),
        ),
      );
    }

    if (foods.isEmpty) {
      throw const FoodRecognitionException(
        type: FoodRecognitionFailureType.noFoodDetected,
        message:
            'No food was recognized in this photo. Try a clearer photo or add foods manually.',
      );
    }

    final ingredients = <String>{};
    final rawIngredients = decoded['visibleIngredients'];
    if (rawIngredients is Iterable) {
      for (final raw in rawIngredients.take(50)) {
        final ingredient = _string(raw);
        if (ingredient != null) {
          ingredients.add(ingredient);
        }
      }
    }

    return FoodRecognitionResult(
      foods: List<RecognizedFood>.unmodifiable(foods),
      visibleIngredients: List<String>.unmodifiable(ingredients),
      providerId: providerId,
      modelId: modelId,
      promptVersion: promptVersion,
      recognizedAt: now,
    );
  }

  Map<String, dynamic>? _decodeBody(String? body) {
    if (body == null || body.trim().isEmpty) {
      return null;
    }

    try {
      final decoded = jsonDecode(body);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } on FormatException {
      return null;
    }
  }

  String? _extractText(Map<String, dynamic> payload) {
    final steps = payload['steps'];
    if (steps is Iterable) {
      final parts = <String>[];
      for (final step in steps) {
        if (step is! Map) {
          continue;
        }
        final content = step['content'];
        if (content is Iterable) {
          _collectText(content, parts);
        }
      }
      if (parts.isNotEmpty) {
        return parts.join('\n');
      }
    }

    final candidates = payload['candidates'];
    if (candidates is Iterable) {
      final parts = <String>[];
      for (final candidate in candidates) {
        if (candidate is! Map) {
          continue;
        }
        final content = candidate['content'];
        if (content is Map && content['parts'] is Iterable) {
          _collectText(content['parts'] as Iterable, parts);
        }
      }
      if (parts.isNotEmpty) {
        return parts.join('\n');
      }
    }

    final outputText = payload['output_text'] ?? payload['text'];
    return outputText is String ? outputText : null;
  }

  void _collectText(Iterable<dynamic> content, List<String> parts) {
    for (final part in content) {
      if (part is! Map) {
        continue;
      }
      final text = part['text'];
      if (text is String && text.trim().isNotEmpty) {
        parts.add(text);
      }
    }
  }

  Map<String, dynamic>? _decodeStructuredJson(String text) {
    var value = text.trim();

    if (value.startsWith('```')) {
      final firstLineEnd = value.indexOf('\n');
      if (firstLineEnd != -1) {
        value = value.substring(firstLineEnd + 1).trim();
      }
      if (value.endsWith('```')) {
        value = value.substring(0, value.length - 3).trim();
      }
    }

    final start = value.indexOf('{');
    final end = value.lastIndexOf('}');
    if (start == -1 || end <= start) {
      return null;
    }

    try {
      final decoded = jsonDecode(value.substring(start, end + 1));
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } on FormatException {
      return null;
    }
  }

  static String? _string(Object? value) {
    if (value is! String) {
      return null;
    }
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static double? _positiveDouble(Object? value) {
    if (value is! num || !value.isFinite || value <= 0) {
      return null;
    }
    return value.toDouble();
  }

  static double? _confidence(Object? value) {
    if (value is! num || !value.isFinite) {
      return null;
    }
    return value.toDouble().clamp(0.0, 1.0).toDouble();
  }

  static Duration? _retryAfter(JsonHttpResponse response) {
    final raw = response.headers['retry-after'];
    final seconds = int.tryParse(raw?.trim() ?? '');
    if (seconds == null || seconds < 0) {
      return null;
    }
    return Duration(seconds: seconds);
  }
}
