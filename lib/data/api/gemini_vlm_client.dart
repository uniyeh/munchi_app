import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:http/http.dart' as http;

import '../../domain/models/food_item.dart';
import 'vlm_client.dart';
import 'vlm_prompt.dart';

/// Google Gemini 的實作（REST，generateContent + structured output）。
///
/// 主模型忙線（HTTP 503）或在 [attemptTimeout] 內沒回應時，自動改用 [fallbackModels]，
/// 例如 flash 尖峰時段改用 flash-lite。
class GeminiVlmClient implements VlmClient {
  GeminiVlmClient({
    required this.apiKey,
    required this.model,
    this.fallbackModels = const [],
    this.attemptTimeout = const Duration(seconds: 8),
    http.Client? httpClient,
  }) : _http = httpClient ?? http.Client();

  final String apiKey;
  final String model;
  final List<String> fallbackModels;

  /// 每個模型最多等多久；要小於 AppConfig.analyzeTimeout，備援模型才有時間跑。
  final Duration attemptTimeout;
  final http.Client _http;

  static const _host = 'generativelanguage.googleapis.com';

  @override
  Future<List<FoodItem>> analyzePhoto(Uint8List jpeg, {required String language}) => _generate([
    {'text': VlmPrompt.forPhoto(language)},
    {
      'inline_data': {'mime_type': 'image/jpeg', 'data': base64Encode(jpeg)},
    },
  ]);

  @override
  Future<List<FoodItem>> analyzeText(String text, {required String language}) => _generate([
    {'text': VlmPrompt.forText(text, language)},
  ]);

  Future<List<FoodItem>> _generate(List<Map<String, Object>> parts) async {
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

    final models = [model, ...fallbackModels.where((m) => m.isNotEmpty && m != model)];
    VlmException? last;
    for (final (i, m) in models.indexed) {
      final isLast = i == models.length - 1;
      try {
        return await _generateWith(m, body, timeout: isLast ? null : attemptTimeout);
      } on _Busy catch (e) {
        debugPrint('[Munchi] Gemini $m 忙線或太慢（${e.reason}），${isLast ? '放棄' : '改用備援模型'}');
        last = VlmException(VlmFailure.network, '$m: ${e.reason}');
      }
    }
    throw last!;
  }

  Future<List<FoodItem>> _generateWith(String model, String body, {Duration? timeout}) async {
    final uri = Uri.https(_host, '/v1beta/models/$model:generateContent');
    final http.Response res;
    try {
      final request = _http.post(
        uri,
        headers: {'Content-Type': 'application/json', 'x-goog-api-key': apiKey},
        body: body,
      );
      res = timeout == null ? await request : await request.timeout(timeout);
    } on TimeoutException {
      throw _Busy('timeout');
    } on SocketException catch (e) {
      throw VlmException(VlmFailure.network, e.message);
    } on http.ClientException catch (e) {
      throw VlmException(VlmFailure.network, e.message);
    }

    if (res.statusCode == 503 || res.statusCode == 500) throw _Busy('HTTP ${res.statusCode}');
    if (res.statusCode == 401 || res.statusCode == 403 || res.statusCode == 429) {
      throw VlmException(VlmFailure.auth, 'HTTP ${res.statusCode}');
    }
    if (res.statusCode != 200) {
      debugPrint('[Munchi] Gemini $model HTTP ${res.statusCode}: ${res.body}');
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

/// 模型忙線或逾時：可以換下一個模型再試。
class _Busy implements Exception {
  _Busy(this.reason);
  final String reason;
}
