import 'dart:convert';

import 'package:nutriai/core/network/json_http_client.dart';
import 'package:nutriai/core/security/api_key_store.dart';
import 'package:nutriai/features/meal_analysis/data/services/food_reference_cache.dart';
import 'package:nutriai/features/meal_analysis/domain/entities/food_nutrition_reference.dart';
import 'package:nutriai/features/meal_analysis/domain/entities/usda_food.dart';
import 'package:nutriai/features/meal_analysis/domain/exceptions/food_reference_exception.dart';
import 'package:nutriai/features/meal_analysis/domain/repositories/food_reference_repository.dart';

/// USDA FoodData Central implementation of the food reference contract.
///
/// Requests use the official `/foods/search` and `/food/{fdcId}` endpoints.
/// The API key is read from secure configuration and is never logged. Search
/// results and food details are cached because reference data changes slowly.
class UsdaFoodDataCentralRepository implements FoodReferenceRepository {
  UsdaFoodDataCentralRepository({
    required ApiKeyStore apiKeyStore,
    required JsonHttpClient httpClient,
    FoodReferenceCache? cache,
    NetworkRetryPolicy retryPolicy = const NetworkRetryPolicy(),
    RetryDelay retryDelay = delayedRetry,
    Uri? baseUri,
  }) : _apiKeyStore = apiKeyStore,
       _httpClient = httpClient,
       _cache = cache ?? InMemoryFoodReferenceCache(),
       _retryPolicy = retryPolicy,
       _retryDelay = retryDelay,
       _baseUri = baseUri ?? Uri.parse('https://api.nal.usda.gov/fdc/v1');

  static const Duration _searchTtl = Duration(hours: 6);
  static const Duration _foodTtl = Duration(hours: 24);

  final ApiKeyStore _apiKeyStore;
  final JsonHttpClient _httpClient;
  final FoodReferenceCache _cache;
  final NetworkRetryPolicy _retryPolicy;
  final RetryDelay _retryDelay;
  final Uri _baseUri;

  @override
  Future<List<UsdaFoodSummary>> searchFoods(
    String query, {
    int pageSize = 8,
  }) async {
    final normalized = query.trim();
    if (normalized.isEmpty) {
      return const <UsdaFoodSummary>[];
    }

    final boundedPageSize = pageSize.clamp(1, 25).toInt();
    final cacheKey = 'search:${normalized.toLowerCase()}:$boundedPageSize';
    final cached = await _cache.read(cacheKey);
    if (cached != null) {
      final foods = _decodeSearchCache(cached);
      if (foods != null) {
        return foods;
      }
    }

    final apiKey = await _requireApiKey();
    final response = await _request(
      _endpoint('foods/search', apiKey),
      method: _HttpMethod.post,
      body: <String, Object?>{
        'query': normalized,
        'pageSize': boundedPageSize,
        'pageNumber': 1,
        'dataType': <String>[
          'Foundation',
          'SR Legacy',
          'Survey (FNDDS)',
          'Branded',
        ],
      },
    );

    final rawFoods = response['foods'];
    if (rawFoods is! Iterable) {
      throw const FoodReferenceException(
        type: FoodReferenceFailureType.malformedResponse,
        message: 'The food database response could not be read.',
      );
    }

    final foods = <UsdaFoodSummary>[];
    for (final raw in rawFoods) {
      if (raw is! Map) {
        continue;
      }

      final fdcId = _identifier(raw['fdcId']);
      final description = _string(raw['description']);
      if (fdcId == null || description == null) {
        continue;
      }

      foods.add(
        UsdaFoodSummary(
          fdcId: fdcId,
          description: description,
          dataType: _string(raw['dataType']),
          brandOwner: _string(raw['brandOwner']),
          brandName: _string(raw['brandName']),
        ),
      );
    }

    await _cache.write(cacheKey, <String, dynamic>{
      'foods': <Map<String, dynamic>>[for (final food in foods) food.toJson()],
    }, ttl: _searchTtl);

    return List<UsdaFoodSummary>.unmodifiable(foods);
  }

  @override
  Future<UsdaFoodDetails?> getFood(String fdcId) async {
    final identifier = fdcId.trim();
    if (identifier.isEmpty || !RegExp(r'^[0-9]+$').hasMatch(identifier)) {
      return null;
    }

    final cacheKey = 'food:$identifier';
    final cached = await _cache.read(cacheKey);
    if (cached != null) {
      final details = UsdaFoodDetails.fromJson(cached);
      if (details != null) {
        return details;
      }
    }

    final apiKey = await _requireApiKey();
    final response = await _request(
      _endpoint('food/$identifier', apiKey),
      method: _HttpMethod.get,
    );

    final details = _parseFoodDetails(response, identifier);
    if (details == null) {
      throw const FoodReferenceException(
        type: FoodReferenceFailureType.malformedResponse,
        message: 'The food record could not be read.',
      );
    }

    await _cache.write(cacheKey, details.toJson(), ttl: _foodTtl);
    return details;
  }

  Future<String> _requireApiKey() async {
    final value = await _apiKeyStore.read(ApiKeyNames.usda);
    if (value == null) {
      throw const FoodReferenceException(
        type: FoodReferenceFailureType.missingApiKey,
        message:
            'Food matching needs a USDA FoodData Central API key. Configure '
            'one through secure storage or a build-time define, then try again.',
      );
    }
    return value;
  }

  Uri _endpoint(String path, String apiKey) {
    final basePath = _baseUri.path.endsWith('/')
        ? _baseUri.path.substring(0, _baseUri.path.length - 1)
        : _baseUri.path;

    return _baseUri.replace(
      path: '$basePath/$path',
      queryParameters: <String, String>{'api_key': apiKey},
    );
  }

  Future<Map<String, dynamic>> _request(
    Uri uri, {
    required _HttpMethod method,
    Object? body,
  }) async {
    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
    };

    JsonHttpException? lastError;

    for (var attempt = 0; attempt < _retryPolicy.maxAttempts; attempt++) {
      try {
        final response = switch (method) {
          _HttpMethod.get => await _httpClient.getJson(uri, headers: headers),
          _HttpMethod.post => await _httpClient.postJson(
            uri,
            headers: headers,
            body: body!,
          ),
        };

        if (response.isSuccess) {
          final decoded = response.json ?? _decodeBody(response.body);
          if (decoded == null) {
            throw const FoodReferenceException(
              type: FoodReferenceFailureType.malformedResponse,
              message: 'The food database returned an unreadable response.',
            );
          }
          return decoded;
        }

        lastError = JsonHttpException(
          statusCode: response.statusCode,
          message: 'The food database returned an error.',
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
            message: 'The food database request could not be completed.',
          ),
    );
  }

  FoodReferenceException _mapHttpFailure(JsonHttpException error) {
    if (error.isTimeout) {
      return const FoodReferenceException(
        type: FoodReferenceFailureType.timeout,
        message:
            'The food database request timed out. Check your connection and try again.',
      );
    }

    if (error.isNetwork) {
      return const FoodReferenceException(
        type: FoodReferenceFailureType.network,
        message:
            'The food database could not be reached. Check your connection and try again.',
      );
    }

    final status = error.statusCode;
    if (status == 401 || status == 403) {
      return const FoodReferenceException(
        type: FoodReferenceFailureType.invalidApiKey,
        message:
            'The configured USDA API key was rejected. Update the key and try again.',
      );
    }

    if (status == 404) {
      return const FoodReferenceException(
        type: FoodReferenceFailureType.notFound,
        message: 'The food record was not found in USDA FoodData Central.',
      );
    }

    if (status == 429) {
      return FoodReferenceException(
        type: FoodReferenceFailureType.rateLimited,
        message:
            'The food database is rate limiting requests. Wait a moment and try again.',
        retryAfter: error.retryAfter,
      );
    }

    return const FoodReferenceException(
      type: FoodReferenceFailureType.unavailable,
      message:
          'Food reference data is temporarily unavailable. Please try again later.',
    );
  }

  UsdaFoodDetails? _parseFoodDetails(
    Map<String, dynamic> data,
    String requestedId,
  ) {
    final description = _string(data['description']);
    if (description == null) {
      return null;
    }

    final nutrients = data['foodNutrients'];
    final nutrientList = nutrients is Iterable ? nutrients : const <dynamic>[];

    final portions = <FoodPortion>[];
    final rawPortions = data['foodPortions'];
    if (rawPortions is Iterable) {
      for (final raw in rawPortions) {
        if (raw is! Map) {
          continue;
        }

        final amount = _double(raw['amount']);
        final gramWeight = _double(raw['gramWeight']);
        final measureUnit = raw['measureUnit'];
        final measure = measureUnit is Map
            ? measureUnit
            : const <dynamic, dynamic>{};
        final unit =
            _string(measure['abbreviation']) ??
            _string(measure['name']) ??
            _string(raw['modifier']);
        if (amount == null || gramWeight == null || unit == null) {
          continue;
        }

        final portion = FoodPortion(
          amount: amount,
          unit: unit,
          gramWeight: gramWeight,
          modifier: _string(raw['modifier']),
        );
        if (portion.isValid) {
          portions.add(portion);
        }
      }
    }

    return UsdaFoodDetails(
      fdcId: _identifier(data['fdcId']) ?? requestedId,
      description: description,
      dataType: _string(data['dataType']),
      brandOwner: _string(data['brandOwner']),
      brandName: _string(data['brandName']),
      nutrientsPer100Grams: FoodNutrientProfile(
        calories: _energyKcal(nutrientList),
        proteinGrams: _nutrientAmount(nutrientList, number: '203', id: 1003),
        carbohydrateGrams: _nutrientAmount(
          nutrientList,
          number: '205',
          id: 1005,
        ),
        fatGrams: _nutrientAmount(nutrientList, number: '204', id: 1004),
      ),
      portions: List<FoodPortion>.unmodifiable(portions),
    );
  }

  double? _energyKcal(Iterable<dynamic> nutrients) {
    double? kj;

    for (final raw in nutrients) {
      if (raw is! Map) {
        continue;
      }

      final nutrient = raw['nutrient'] is Map ? raw['nutrient'] as Map : raw;
      final number = _string(nutrient['number'] ?? raw['nutrientNumber']);
      final id = _integer(nutrient['id'] ?? raw['nutrientId']);
      final amount = _double(raw['amount'] ?? raw['value']);
      if (amount == null) {
        continue;
      }

      final isEnergy =
          number == '208' || number == '268' || id == 1008 || id == 1062;
      if (!isEnergy) {
        continue;
      }

      final unit = _string(
        nutrient['unitName'] ?? raw['unitName'],
      )?.toUpperCase();
      if (unit == 'KJ') {
        kj = amount;
        continue;
      }

      return amount;
    }

    return kj == null ? null : kj / 4.184;
  }

  double? _nutrientAmount(
    Iterable<dynamic> nutrients, {
    required String number,
    required int id,
  }) {
    for (final raw in nutrients) {
      if (raw is! Map) {
        continue;
      }

      final nutrient = raw['nutrient'] is Map ? raw['nutrient'] as Map : raw;
      final nutrientNumber = _string(
        nutrient['number'] ?? raw['nutrientNumber'],
      );
      final nutrientId = _integer(nutrient['id'] ?? raw['nutrientId']);
      if (nutrientNumber != number && nutrientId != id) {
        continue;
      }

      final amount = _double(raw['amount'] ?? raw['value']);
      if (amount != null) {
        return amount;
      }
    }

    return null;
  }

  List<UsdaFoodSummary>? _decodeSearchCache(Map<String, dynamic> value) {
    final rawFoods = value['foods'];
    if (rawFoods is! Iterable) {
      return null;
    }

    final foods = <UsdaFoodSummary>[];
    for (final raw in rawFoods) {
      final food = UsdaFoodSummary.fromJson(raw);
      if (food != null) {
        foods.add(food);
      }
    }

    return List<UsdaFoodSummary>.unmodifiable(foods);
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

  static Duration? _retryAfter(JsonHttpResponse response) {
    final raw = response.headers['retry-after'];
    final seconds = int.tryParse(raw?.trim() ?? '');
    if (seconds == null || seconds < 0) {
      return null;
    }
    return Duration(seconds: seconds);
  }

  static String? _identifier(Object? value) {
    if (value is String) {
      final trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }
    if (value is int) {
      return value.toString();
    }
    return null;
  }

  static int? _integer(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is String) {
      return int.tryParse(value.trim());
    }
    return null;
  }

  static String? _string(Object? value) {
    if (value is! String) {
      return null;
    }
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static double? _double(Object? value) {
    if (value is! num || !value.isFinite) {
      return null;
    }
    return value.toDouble();
  }
}

enum _HttpMethod { get, post }
