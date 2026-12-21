import 'package:flutter_test/flutter_test.dart';

import 'package:nutriai/core/network/json_http_client.dart';
import 'package:nutriai/core/security/api_key_store.dart';
import 'package:nutriai/features/meal_analysis/data/services/food_reference_cache.dart';
import 'package:nutriai/features/meal_analysis/data/services/usda_food_data_central_repository.dart';
import 'package:nutriai/features/meal_analysis/domain/exceptions/food_reference_exception.dart';

class _FakeApiKeyStore implements ApiKeyStore {
  _FakeApiKeyStore({this.value});

  String? value;

  @override
  Future<String?> read(String name) async => value;

  @override
  Future<void> write(String name, String value) async {
    this.value = value;
  }

  @override
  Future<void> delete(String name) async {
    value = null;
  }
}

class _FakeHttpClient implements JsonHttpClient {
  final List<Object> responses = <Object>[];
  final List<Uri> requests = <Uri>[];
  final List<Object?> bodies = <Object?>[];

  @override
  Future<JsonHttpResponse> getJson(
    Uri uri, {
    required Map<String, String> headers,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    requests.add(uri);
    return _next();
  }

  @override
  Future<JsonHttpResponse> postJson(
    Uri uri, {
    required Map<String, String> headers,
    required Object body,
    Duration timeout = const Duration(seconds: 60),
  }) async {
    requests.add(uri);
    bodies.add(body);
    return _next();
  }

  JsonHttpResponse _next() {
    if (responses.isEmpty) {
      throw StateError('No fake HTTP response queued.');
    }

    final next = responses.removeAt(0);
    if (next is JsonHttpException) {
      throw next;
    }

    return next as JsonHttpResponse;
  }
}

JsonHttpResponse _jsonResponse(
  Map<String, dynamic> json, {
  int statusCode = 200,
}) {
  return JsonHttpResponse(statusCode: statusCode, json: json);
}

UsdaFoodDataCentralRepository _repository({
  _FakeApiKeyStore? keyStore,
  _FakeHttpClient? httpClient,
  FoodReferenceCache? cache,
  NetworkRetryPolicy retryPolicy = const NetworkRetryPolicy(maxAttempts: 1),
}) {
  return UsdaFoodDataCentralRepository(
    apiKeyStore: keyStore ?? _FakeApiKeyStore(value: 'usda-key'),
    httpClient: httpClient ?? _FakeHttpClient(),
    cache: cache ?? InMemoryFoodReferenceCache(),
    retryPolicy: retryPolicy,
    retryDelay: (_) async {},
  );
}

Map<String, dynamic> _searchPayload() {
  return <String, dynamic>{
    'foods': <Object?>[
      <String, dynamic>{
        'fdcId': 12345,
        'description': 'Chicken breast, grilled',
        'dataType': 'Foundation',
        'brandOwner': null,
        'brandName': null,
      },
      <String, dynamic>{
        'fdcId': '67890',
        'description': 'Bananas, raw',
        'dataType': 'SR Legacy',
      },
      <String, dynamic>{'description': 'Missing identifier'},
    ],
  };
}

Map<String, dynamic> _detailsPayload({bool includeFat = true}) {
  return <String, dynamic>{
    'fdcId': 12345,
    'description': 'Chicken breast, grilled',
    'dataType': 'Foundation',
    'foodNutrients': <Object?>[
      <String, dynamic>{
        'nutrient': <String, dynamic>{'id': 1008, 'number': '208'},
        'amount': 165,
      },
      <String, dynamic>{
        'nutrient': <String, dynamic>{'id': 1003, 'number': '203'},
        'amount': 31,
      },
      <String, dynamic>{
        'nutrient': <String, dynamic>{'id': 1005, 'number': '205'},
        'amount': 0,
      },
      if (includeFat)
        <String, dynamic>{
          'nutrient': <String, dynamic>{'id': 1004, 'number': '204'},
          'amount': 3.6,
        },
    ],
    'foodPortions': <Object?>[
      <String, dynamic>{
        'amount': 1,
        'gramWeight': 120,
        'measureUnit': <String, dynamic>{'abbreviation': 'piece'},
        'modifier': 'piece',
      },
      <String, dynamic>{
        'amount': 1,
        'gramWeight': 0,
        'measureUnit': <String, dynamic>{'abbreviation': 'invalid'},
      },
    ],
  };
}

void main() {
  group('UsdaFoodDataCentralRepository search', () {
    test('parses results and serves repeat queries from cache', () async {
      final client = _FakeHttpClient()
        ..responses.add(_jsonResponse(_searchPayload()));
      final repository = _repository(
        httpClient: client,
        cache: InMemoryFoodReferenceCache(),
      );

      final first = await repository.searchFoods('chicken');
      final second = await repository.searchFoods('  CHICKEN ');

      expect(first, hasLength(2));
      expect(first.first.fdcId, '12345');
      expect(first.first.description, 'Chicken breast, grilled');
      expect(first.first.dataType, 'Foundation');
      expect(first.last.fdcId, '67890');
      expect(second, hasLength(2));
      expect(client.requests, hasLength(1));
      expect(
        client.bodies.single,
        isA<Map<String, Object?>>().having(
          (body) => body['query'],
          'query',
          'chicken',
        ),
      );
      expect(client.requests.single.queryParameters['api_key'], 'usda-key');
    });

    test('does not call the network for an empty query', () async {
      final client = _FakeHttpClient();
      final repository = _repository(httpClient: client);

      final foods = await repository.searchFoods('   ');

      expect(foods, isEmpty);
      expect(client.requests, isEmpty);
    });

    test('throws a typed failure for a malformed search response', () async {
      final client = _FakeHttpClient()
        ..responses.add(
          _jsonResponse(<String, dynamic>{'foods': 'not-a-list'}),
        );
      final repository = _repository(httpClient: client);

      await expectLater(
        repository.searchFoods('chicken'),
        throwsA(
          isA<FoodReferenceException>().having(
            (error) => error.type,
            'type',
            FoodReferenceFailureType.malformedResponse,
          ),
        ),
      );
    });
  });

  group('UsdaFoodDataCentralRepository details', () {
    test('parses per-100-gram nutrients and valid portions', () async {
      final client = _FakeHttpClient()
        ..responses.add(_jsonResponse(_detailsPayload()));
      final repository = _repository(httpClient: client);

      final details = await repository.getFood('12345');

      expect(details, isNotNull);
      expect(details!.fdcId, '12345');
      expect(details.description, 'Chicken breast, grilled');
      expect(details.nutrientsPer100Grams.calories, 165);
      expect(details.nutrientsPer100Grams.proteinGrams, 31);
      expect(details.nutrientsPer100Grams.carbohydrateGrams, 0);
      expect(details.nutrientsPer100Grams.fatGrams, 3.6);
      expect(details.portions, hasLength(1));
      expect(details.portions.single.unit, 'piece');
      expect(details.portions.single.gramWeight, 120);
      expect(client.requests, hasLength(1));
    });

    test('keeps missing nutrients unavailable', () async {
      final client = _FakeHttpClient()
        ..responses.add(_jsonResponse(_detailsPayload(includeFat: false)));
      final repository = _repository(httpClient: client);

      final details = await repository.getFood('12345');

      expect(details, isNotNull);
      expect(details!.nutrientsPer100Grams.calories, 165);
      expect(details.nutrientsPer100Grams.proteinGrams, 31);
      expect(details.nutrientsPer100Grams.carbohydrateGrams, 0);
      expect(details.nutrientsPer100Grams.fatGrams, isNull);
      expect(details.nutrientsPer100Grams.isComplete, isFalse);
    });

    test('caches details by fdcId', () async {
      final client = _FakeHttpClient()
        ..responses.add(_jsonResponse(_detailsPayload()));
      final repository = _repository(httpClient: client);

      await repository.getFood('12345');
      await repository.getFood('12345');

      expect(client.requests, hasLength(1));
    });

    test('rejects malformed identifiers without a request', () async {
      final client = _FakeHttpClient();
      final repository = _repository(httpClient: client);

      expect(await repository.getFood('abc'), isNull);
      expect(await repository.getFood(''), isNull);
      expect(client.requests, isEmpty);
    });

    test('maps a missing record to notFound', () async {
      final client = _FakeHttpClient()
        ..responses.add(
          const JsonHttpResponse(statusCode: 404, json: <String, dynamic>{}),
        );
      final repository = _repository(httpClient: client);

      await expectLater(
        repository.getFood('12345'),
        throwsA(
          isA<FoodReferenceException>().having(
            (error) => error.type,
            'type',
            FoodReferenceFailureType.notFound,
          ),
        ),
      );
    });
  });

  group('UsdaFoodDataCentralRepository failures', () {
    test('reports a missing API key without calling the network', () async {
      final client = _FakeHttpClient();
      final repository = _repository(
        keyStore: _FakeApiKeyStore(),
        httpClient: client,
      );

      await expectLater(
        repository.searchFoods('chicken'),
        throwsA(
          isA<FoodReferenceException>().having(
            (error) => error.type,
            'type',
            FoodReferenceFailureType.missingApiKey,
          ),
        ),
      );
      expect(client.requests, isEmpty);
    });

    test('maps rejected credentials', () async {
      final client = _FakeHttpClient()
        ..responses.add(
          const JsonHttpResponse(statusCode: 401, json: <String, dynamic>{}),
        );
      final repository = _repository(httpClient: client);

      await expectLater(
        repository.getFood('12345'),
        throwsA(
          isA<FoodReferenceException>().having(
            (error) => error.type,
            'type',
            FoodReferenceFailureType.invalidApiKey,
          ),
        ),
      );
    });

    test('retries transient server failures', () async {
      final client = _FakeHttpClient()
        ..responses.add(
          const JsonHttpResponse(statusCode: 500, json: <String, dynamic>{}),
        )
        ..responses.add(_jsonResponse(_searchPayload()));
      final repository = _repository(
        httpClient: client,
        retryPolicy: const NetworkRetryPolicy(maxAttempts: 2),
      );

      final foods = await repository.searchFoods('chicken');

      expect(foods, hasLength(2));
      expect(client.requests, hasLength(2));
    });

    test('maps exhausted rate limiting and exposes retryAfter', () async {
      final client = _FakeHttpClient()
        ..responses.add(
          const JsonHttpResponse(
            statusCode: 429,
            json: <String, dynamic>{},
            headers: <String, String>{'retry-after': '3'},
          ),
        );
      final repository = _repository(httpClient: client);

      await expectLater(
        repository.searchFoods('chicken'),
        throwsA(
          isA<FoodReferenceException>()
              .having(
                (error) => error.type,
                'type',
                FoodReferenceFailureType.rateLimited,
              )
              .having(
                (error) => error.retryAfter,
                'retryAfter',
                const Duration(seconds: 3),
              ),
        ),
      );
    });

    test('cached search results expire after their TTL', () async {
      var now = DateTime(2026, 1, 1, 12);
      final cache = InMemoryFoodReferenceCache(clock: () => now);
      final client = _FakeHttpClient()
        ..responses.add(_jsonResponse(_searchPayload()))
        ..responses.add(_jsonResponse(_searchPayload()));
      final repository = _repository(httpClient: client, cache: cache);

      await repository.searchFoods('chicken');
      now = now.add(const Duration(hours: 7));
      await repository.searchFoods('chicken');

      expect(client.requests, hasLength(2));
    });

    test('maps transport timeouts', () async {
      final client = _FakeHttpClient()
        ..responses.add(
          const JsonHttpException(
            message: 'The request timed out.',
            isTimeout: true,
          ),
        );
      final repository = _repository(httpClient: client);

      await expectLater(
        repository.searchFoods('chicken'),
        throwsA(
          isA<FoodReferenceException>().having(
            (error) => error.type,
            'type',
            FoodReferenceFailureType.timeout,
          ),
        ),
      );
    });
  });
}
