import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:nutriai/core/network/json_http_client.dart';
import 'package:nutriai/core/security/api_key_store.dart';
import 'package:nutriai/features/meal_analysis/data/services/gemini_food_recognition_provider.dart';
import 'package:nutriai/features/meal_analysis/domain/exceptions/food_recognition_exception.dart';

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
  final List<Map<String, String>> headers = <Map<String, String>>[];
  final List<Object> bodies = <Object>[];

  @override
  Future<JsonHttpResponse> getJson(
    Uri uri, {
    required Map<String, String> headers,
    Duration timeout = const Duration(seconds: 30),
  }) async {
    throw StateError('Gemini recognition must use POST.');
  }

  @override
  Future<JsonHttpResponse> postJson(
    Uri uri, {
    required Map<String, String> headers,
    required Object body,
    Duration timeout = const Duration(seconds: 60),
  }) async {
    this.headers.add(headers);
    bodies.add(body);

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

JsonHttpResponse _recognitionResponse(String text, {int statusCode = 200}) {
  return JsonHttpResponse(
    statusCode: statusCode,
    json: <String, dynamic>{
      'steps': <Object?>[
        <String, dynamic>{
          'content': <Object?>[
            <String, dynamic>{'type': 'text', 'text': text},
          ],
        },
      ],
    },
  );
}

String _validRecognitionJson() {
  return '{"foods":[{"name":"Grilled chicken breast","quantity":150,'
      '"unit":"g","confidence":0.91,"ambiguous":false,'
      '"ambiguityReason":null}],"visibleIngredients":["chicken",'
      '"olive oil"]}';
}

GeminiFoodRecognitionProvider _provider({
  _FakeApiKeyStore? keyStore,
  _FakeHttpClient? httpClient,
  NetworkRetryPolicy retryPolicy = const NetworkRetryPolicy(maxAttempts: 1),
  int maxImageBytes = 10 * 1024 * 1024,
}) {
  return GeminiFoodRecognitionProvider(
    apiKeyStore: keyStore ?? _FakeApiKeyStore(value: 'gemini-key'),
    httpClient: httpClient ?? _FakeHttpClient(),
    retryPolicy: retryPolicy,
    retryDelay: (_) async {},
    maxImageBytes: maxImageBytes,
  );
}

void main() {
  late Directory tempDir;
  late File imageFile;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('nutriai_gemini_test');
    imageFile = File('${tempDir.path}${Platform.pathSeparator}meal.png');
    await imageFile.writeAsBytes(<int>[
      0x89,
      0x50,
      0x4E,
      0x47,
      0x0D,
      0x0A,
      0x1A,
      0x0A,
      0,
      0,
      0,
      0,
    ]);
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('GeminiFoodRecognitionProvider recognition', () {
    test('parses structured foods without nutrition values', () async {
      final client = _FakeHttpClient()
        ..responses.add(_recognitionResponse(_validRecognitionJson()));
      final provider = _provider(httpClient: client);

      final result = await provider.recognizeFoods(imageFile.path);

      expect(result.foods, hasLength(1));
      final food = result.foods.single;
      expect(food.name, 'Grilled chicken breast');
      expect(food.quantity, 150);
      expect(food.unit, 'g');
      expect(food.confidence, closeTo(0.91, 0.001));
      expect(food.isAmbiguous, isFalse);
      expect(result.visibleIngredients, <String>['chicken', 'olive oil']);
      expect(result.providerId, 'gemini');
      expect(result.modelId, GeminiFoodRecognitionProvider.defaultModel);
      expect(result.averageConfidence, closeTo(0.91, 0.001));

      expect(client.headers.single['x-goog-api-key'], 'gemini-key');
      final body = client.bodies.single as Map<String, Object?>;
      final input = body['input'] as List<Object?>;
      final imagePart = input.last as Map<String, Object?>;
      expect(imagePart['type'], 'image');
      expect(imagePart['mime_type'], 'image/png');
      expect((imagePart['data'] as String).isNotEmpty, isTrue);

      final schema =
          (body['response_format'] as Map<String, Object?>)['schema']
              as Map<String, Object?>;
      final properties = schema['properties'] as Map<String, Object?>;
      final foodItems =
          (properties['foods'] as Map<String, Object?>)['items']
              as Map<String, Object?>;
      final foodProperties = foodItems['properties'] as Map<String, Object?>;
      expect(foodProperties.keys, isNot(contains('calories')));
      expect(foodProperties.keys, isNot(contains('protein')));
      expect(foodProperties.keys, isNot(contains('fat')));
    });

    test('clamps confidence into the documented range', () async {
      final client = _FakeHttpClient()
        ..responses.add(
          _recognitionResponse(
            '{"foods":[{"name":"Rice","confidence":1.4,'
            '"ambiguous":false}],"visibleIngredients":[]}',
          ),
        );
      final provider = _provider(httpClient: client);

      final result = await provider.recognizeFoods(imageFile.path);

      expect(result.foods.single.confidence, 1);
    });

    test('cleans a fenced JSON response', () async {
      final client = _FakeHttpClient()
        ..responses.add(
          _recognitionResponse('```json\n${_validRecognitionJson()}\n```'),
        );
      final provider = _provider(httpClient: client);

      final result = await provider.recognizeFoods(imageFile.path);

      expect(result.foods.single.name, 'Grilled chicken breast');
    });

    test('reports no food when the model returns an empty list', () async {
      final client = _FakeHttpClient()
        ..responses.add(
          _recognitionResponse('{"foods":[],"visibleIngredients":[]}'),
        );
      final provider = _provider(httpClient: client);

      await expectLater(
        provider.recognizeFoods(imageFile.path),
        throwsA(
          isA<FoodRecognitionException>().having(
            (error) => error.type,
            'type',
            FoodRecognitionFailureType.noFoodDetected,
          ),
        ),
      );
    });

    test('reports malformed JSON as a typed failure', () async {
      final client = _FakeHttpClient()
        ..responses.add(_recognitionResponse('this is not json'));
      final provider = _provider(httpClient: client);

      await expectLater(
        provider.recognizeFoods(imageFile.path),
        throwsA(
          isA<FoodRecognitionException>().having(
            (error) => error.type,
            'type',
            FoodRecognitionFailureType.malformedResponse,
          ),
        ),
      );
    });

    test('reports a response without model text', () async {
      final client = _FakeHttpClient()
        ..responses.add(
          const JsonHttpResponse(
            statusCode: 200,
            json: <String, dynamic>{'steps': <Object?>[]},
          ),
        );
      final provider = _provider(httpClient: client);

      await expectLater(
        provider.recognizeFoods(imageFile.path),
        throwsA(
          isA<FoodRecognitionException>().having(
            (error) => error.type,
            'type',
            FoodRecognitionFailureType.malformedResponse,
          ),
        ),
      );
    });
  });

  group('GeminiFoodRecognitionProvider validation', () {
    test('reports a missing API key without a request', () async {
      final client = _FakeHttpClient();
      final provider = _provider(
        keyStore: _FakeApiKeyStore(),
        httpClient: client,
      );

      await expectLater(
        provider.recognizeFoods(imageFile.path),
        throwsA(
          isA<FoodRecognitionException>().having(
            (error) => error.type,
            'type',
            FoodRecognitionFailureType.missingApiKey,
          ),
        ),
      );
      expect(client.bodies, isEmpty);
    });

    test('rejects a non-image file before a request', () async {
      final textFile = File('${tempDir.path}${Platform.pathSeparator}meal.txt');
      await textFile.writeAsString('not an image');
      final client = _FakeHttpClient();
      final provider = _provider(httpClient: client);

      await expectLater(
        provider.recognizeFoods(textFile.path),
        throwsA(
          isA<FoodRecognitionException>().having(
            (error) => error.type,
            'type',
            FoodRecognitionFailureType.unsupportedImage,
          ),
        ),
      );
      expect(client.bodies, isEmpty);
    });

    test('rejects an oversized image before a request', () async {
      final client = _FakeHttpClient();
      final provider = _provider(httpClient: client, maxImageBytes: 4);

      await expectLater(
        provider.recognizeFoods(imageFile.path),
        throwsA(
          isA<FoodRecognitionException>().having(
            (error) => error.type,
            'type',
            FoodRecognitionFailureType.unsupportedImage,
          ),
        ),
      );
      expect(client.bodies, isEmpty);
    });

    test('reports an unreadable file', () async {
      final provider = _provider();

      await expectLater(
        provider.recognizeFoods('${tempDir.path}/missing.png'),
        throwsA(
          isA<FoodRecognitionException>().having(
            (error) => error.type,
            'type',
            FoodRecognitionFailureType.unsupportedImage,
          ),
        ),
      );
    });
  });

  group('GeminiFoodRecognitionProvider transport failures', () {
    test('maps a rejected API key', () async {
      final client = _FakeHttpClient()
        ..responses.add(
          const JsonHttpResponse(statusCode: 401, json: <String, dynamic>{}),
        );
      final provider = _provider(httpClient: client);

      await expectLater(
        provider.recognizeFoods(imageFile.path),
        throwsA(
          isA<FoodRecognitionException>().having(
            (error) => error.type,
            'type',
            FoodRecognitionFailureType.invalidApiKey,
          ),
        ),
      );
    });

    test('maps an invalid request', () async {
      final client = _FakeHttpClient()
        ..responses.add(
          const JsonHttpResponse(statusCode: 400, json: <String, dynamic>{}),
        );
      final provider = _provider(httpClient: client);

      await expectLater(
        provider.recognizeFoods(imageFile.path),
        throwsA(
          isA<FoodRecognitionException>().having(
            (error) => error.type,
            'type',
            FoodRecognitionFailureType.invalidRequest,
          ),
        ),
      );
    });

    test('retries a rate limit and then succeeds', () async {
      final client = _FakeHttpClient()
        ..responses.add(
          const JsonHttpResponse(
            statusCode: 429,
            json: <String, dynamic>{},
            headers: <String, String>{'retry-after': '1'},
          ),
        )
        ..responses.add(_recognitionResponse(_validRecognitionJson()));
      final provider = _provider(
        httpClient: client,
        retryPolicy: const NetworkRetryPolicy(maxAttempts: 2),
      );

      final result = await provider.recognizeFoods(imageFile.path);

      expect(result.foods, hasLength(1));
      expect(client.bodies, hasLength(2));
    });

    test('maps exhausted rate limiting', () async {
      final client = _FakeHttpClient()
        ..responses.add(
          const JsonHttpResponse(
            statusCode: 429,
            json: <String, dynamic>{},
            headers: <String, String>{'retry-after': '5'},
          ),
        );
      final provider = _provider(httpClient: client);

      await expectLater(
        provider.recognizeFoods(imageFile.path),
        throwsA(
          isA<FoodRecognitionException>()
              .having(
                (error) => error.type,
                'type',
                FoodRecognitionFailureType.rateLimited,
              )
              .having(
                (error) => error.retryAfter,
                'retryAfter',
                const Duration(seconds: 5),
              ),
        ),
      );
    });

    test('maps timeouts and network failures', () async {
      final timeoutClient = _FakeHttpClient()
        ..responses.add(
          const JsonHttpException(
            message: 'The request timed out.',
            isTimeout: true,
          ),
        );
      final timeoutProvider = _provider(httpClient: timeoutClient);

      await expectLater(
        timeoutProvider.recognizeFoods(imageFile.path),
        throwsA(
          isA<FoodRecognitionException>().having(
            (error) => error.type,
            'type',
            FoodRecognitionFailureType.timeout,
          ),
        ),
      );

      final networkClient = _FakeHttpClient()
        ..responses.add(
          const JsonHttpException(
            message: 'The network request could not be completed.',
            isNetwork: true,
          ),
        );
      final networkProvider = _provider(httpClient: networkClient);

      await expectLater(
        networkProvider.recognizeFoods(imageFile.path),
        throwsA(
          isA<FoodRecognitionException>().having(
            (error) => error.type,
            'type',
            FoodRecognitionFailureType.network,
          ),
        ),
      );
    });

    test('maps server failures to unavailable', () async {
      final client = _FakeHttpClient()
        ..responses.add(
          const JsonHttpResponse(statusCode: 503, json: <String, dynamic>{}),
        );
      final provider = _provider(httpClient: client);

      await expectLater(
        provider.recognizeFoods(imageFile.path),
        throwsA(
          isA<FoodRecognitionException>().having(
            (error) => error.type,
            'type',
            FoodRecognitionFailureType.unavailable,
          ),
        ),
      );
    });
  });
}
