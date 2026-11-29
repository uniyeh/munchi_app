/// 編譯時帶入的設定，來源是 `.env`：
///
/// ```bash
/// flutter run --dart-define-from-file=.env
/// ```
///
/// 沒帶入金鑰時自動改用假資料（mock），App 一樣能跑。
class AppConfig {
  const AppConfig({
    required this.vlmProvider,
    required this.geminiApiKey,
    required this.geminiModel,
    required this.analyzeTimeout,
  });

  factory AppConfig.fromEnvironment() => const AppConfig(
        vlmProvider: String.fromEnvironment('VLM_PROVIDER', defaultValue: 'gemini'),
        geminiApiKey: String.fromEnvironment('GEMINI_API_KEY'),
        geminiModel: String.fromEnvironment('GEMINI_MODEL', defaultValue: 'gemini-3.6-flash'),
        analyzeTimeout: Duration(seconds: 20),
      );

  /// `gemini` 或 `mock`。新增服務商時在 vlm_client_factory.dart 加一個分支。
  final String vlmProvider;
  final String geminiApiKey;
  final String geminiModel;

  /// 分析超過這個時間就算失敗。
  final Duration analyzeTimeout;
}
