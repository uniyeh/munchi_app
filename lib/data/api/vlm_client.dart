import 'dart:typed_data';

import '../../domain/models/food_item.dart';

/// 外部 AI 服務的介面。App 其他地方只認得這個介面，
/// 換服務商（Gemini → OpenAI → 自架後端代理）只要新增一個實作，
/// 再到 vlm_client_factory.dart 選用，不用改畫面或狀態。
abstract interface class VlmClient {
  /// 分析一張餐點照片（JPEG）。
  Future<List<FoodItem>> analyzePhoto(Uint8List jpeg, {required String language});

  /// 分析一段文字描述，例如「早餐吃了蛋餅和豆漿」。
  Future<List<FoodItem>> analyzeText(String text, {required String language});
}

/// 分析失敗的原因，畫面可依此顯示不同提示。
enum VlmFailure {
  /// AI 看不出有食物。
  noFood,

  /// 網路或伺服器錯誤。
  network,

  /// AI 回傳的格式不對。
  badResponse,

  /// 金鑰錯誤或額度用完。
  auth,
}

class VlmException implements Exception {
  const VlmException(this.failure, [this.detail]);

  final VlmFailure failure;
  final String? detail;

  @override
  String toString() => 'VlmException($failure${detail == null ? '' : ': $detail'})';
}
