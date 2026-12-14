import 'package:flutter/foundation.dart';

import '../../config/app_config.dart';
import 'gemini_vlm_client.dart';
import 'mock_vlm_client.dart';
import 'vlm_client.dart';

/// 依設定挑選 AI 服務。新增服務商：寫一個 VlmClient 實作，在這裡加一個 case。
VlmClient createVlmClient(AppConfig config) {
  switch (config.vlmProvider) {
    case 'gemini' when config.geminiApiKey.isNotEmpty:
      return GeminiVlmClient(
        apiKey: config.geminiApiKey,
        model: config.geminiModel,
        fallbackModels: [config.geminiFallbackModel],
      );
    case 'mock':
      return MockVlmClient();
    default:
      debugPrint('[Munchi] 沒有可用的 AI 金鑰，改用假資料（MockVlmClient）。');
      return MockVlmClient();
  }
}
