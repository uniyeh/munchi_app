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
                  {'text': '{"items":[{"name":"Salad","portion":"M","kcal":300,"health":"very_healthy"}]}'},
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
}
