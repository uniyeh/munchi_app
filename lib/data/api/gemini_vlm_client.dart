import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../domain/models/food_item.dart';
import 'vlm_client.dart';
import 'vlm_prompt.dart';

/// Google Gemini 的實作（REST，generateContent + structured output）。
class GeminiVlmClient implements VlmClient {
  GeminiVlmClient({
    required this.apiKey,
    required this.model,
    http.Client? httpClient,
  }) : _http = httpClient ?? http.Client();

  final String apiKey;
  final String model;
  final http.Client _http;

  static const _host = 'generativelanguage.googleapis.com';

  @override
  Future<List<FoodItem>> analyzePhoto(Uint8List jpeg, {required String language}) =>
      _generate([
        {'text': VlmPrompt.forPhoto(language)},
        {
          'inline_data': {'mime_type': 'image/jpeg', 'data': base64Encode(jpeg)},
        },
      ]);

  @override
  Future<List<FoodItem>> analyzeText(String text, {required String language}) =>
      _generate([
        {'text': VlmPrompt.forText(text, language)},
      ]);

  Future<List<FoodItem>> _generate(List<Map<String, Object>> parts) async {
    final uri = Uri.https(_host, '/v1beta/models/$model:generateContent');
    final body = jsonEncode({
      'contents': [
        {'role': 'user', 'parts': parts},
      ],
      'generationConfig': {
        'temperature': 0.2,
        'responseMimeType': 'application/json',
        'responseSchema': _toGeminiSchema(VlmPrompt.schema),
      },
    });

    final http.Response res;
    try {
      res = await _http.post(
        uri,
        headers: {'Content-Type': 'application/json', 'x-goog-api-key': apiKey},
        body: body,
      );
    } on SocketException catch (e) {
      throw VlmException(VlmFailure.network, e.message);
    } on http.ClientException catch (e) {
      throw VlmException(VlmFailure.network, e.message);
    }

    if (res.statusCode == 401 || res.statusCode == 403 || res.statusCode == 429) {
      throw VlmException(VlmFailure.auth, 'HTTP ${res.statusCode}');
    }
    if (res.statusCode != 200) {
      throw VlmException(VlmFailure.network, 'HTTP ${res.statusCode}');
    }

    final text = _extractText(res.body);
    return VlmPrompt.parse(text);
  }

  static String _extractText(String body) {
    try {
      final json = jsonDecode(body) as Map<String, dynamic>;
      final parts = json['candidates'][0]['content']['parts'] as List;
      return parts.map((p) => p['text'] ?? '').join();
    } catch (e) {
      throw VlmException(VlmFailure.badResponse, '$e');
    }
  }

  /// Gemini 的 responseSchema 型別要大寫（OBJECT、STRING…）。
  static Object _toGeminiSchema(Object node) {
    if (node is Map) {
      return {
        for (final e in node.entries)
          e.key as String: e.key == 'type'
              ? (e.value as String).toUpperCase()
              : _toGeminiSchema(e.value as Object),
      };
    }
    if (node is List) return [for (final v in node) _toGeminiSchema(v as Object)];
    return node;
  }
}
