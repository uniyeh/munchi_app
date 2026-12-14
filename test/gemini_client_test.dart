import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:munchi/data/api/gemini_vlm_client.dart';
import 'package:munchi/data/api/vlm_client.dart';

void main() {
  test('送出圖片與 schema，解析回傳', () async {
    late Map<String, dynamic> sent;
    late http.Request request;
    final client = MockClient((req) async {
      request = req;
      sent = jsonDecode(req.body) as Map<String, dynamic>;
      return http.Response(
        jsonEncode({
          'candidates': [
            {
              'content': {
                'parts': [
                  {
                    'text':
                        '{"items":[{"name":"Salad","portion":"M","kcal":300,"health":"very_healthy"}]}',
                  },
                ],
              },
            },
          ],
        }),
        200,
      );
    });

    final vlm = GeminiVlmClient(apiKey: 'k', model: 'gemini-x', httpClient: client);
    final items = await vlm.analyzePhoto(Uint8List.fromList([1, 2]), language: 'en');

    expect(request.url.path, '/v1beta/models/gemini-x:generateContent');
    expect(request.headers['x-goog-api-key'], 'k');
    final parts = sent['contents'][0]['parts'] as List;
    expect(parts[1]['inline_data']['mime_type'], 'image/jpeg');
    expect(sent['generationConfig']['responseSchema']['type'], 'OBJECT');
    expect(items.single.name, 'Salad');
  });

  test('HTTP 403 → auth', () async {
    final vlm = GeminiVlmClient(
      apiKey: 'bad',
      model: 'm',
      httpClient: MockClient((_) async => http.Response('nope', 403)),
    );
    expect(
      () => vlm.analyzeText('rice', language: 'en'),
      throwsA(isA<VlmException>().having((e) => e.failure, 'f', VlmFailure.auth)),
    );
  });

  http.Response ok() => http.Response(
    jsonEncode({
      'candidates': [
        {
          'content': {
            'parts': [
              {
                'text':
                    '{"items":[{"name":"Rice","portion":"M","kcal":500,"health":"okay","category":"rice"}]}',
              },
            ],
          },
        },
      ],
    }),
    200,
  );

  test('主模型 503 忙線 → 改用備援模型', () async {
    final called = <String>[];
    final vlm = GeminiVlmClient(
      apiKey: 'k',
      model: 'main',
      fallbackModels: ['lite'],
      httpClient: MockClient((req) async {
        called.add(req.url.pathSegments.last);
        return req.url.path.contains('main') ? http.Response('busy', 503) : ok();
      }),
    );
    final items = await vlm.analyzeText('rice', language: 'en');
    expect(called, ['main:generateContent', 'lite:generateContent']);
    expect(items.single.name, 'Rice');
  });

  test('主模型太慢 → 改用備援模型', () async {
    final vlm = GeminiVlmClient(
      apiKey: 'k',
      model: 'main',
      fallbackModels: ['lite'],
      attemptTimeout: const Duration(milliseconds: 50),
      httpClient: MockClient((req) async {
        if (req.url.path.contains('main')) await Future<void>.delayed(const Duration(seconds: 1));
        return ok();
      }),
    );
    expect((await vlm.analyzeText('rice', language: 'en')).single.name, 'Rice');
  });

  test('全部忙線 → network 失敗', () async {
    final vlm = GeminiVlmClient(
      apiKey: 'k',
      model: 'main',
      fallbackModels: ['lite'],
      httpClient: MockClient((_) async => http.Response('busy', 503)),
    );
    expect(
      () => vlm.analyzeText('rice', language: 'en'),
      throwsA(isA<VlmException>().having((e) => e.failure, 'f', VlmFailure.network)),
    );
  });
}
