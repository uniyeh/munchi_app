import 'dart:math';
import 'dart:typed_data';

import '../../domain/models/food_item.dart';
import 'vlm_client.dart';

/// 不連網的假 AI：沒有金鑰時使用，也用在測試。
/// 等 1.5–3 秒後回傳一組範例餐點，模擬真實延遲。
class MockVlmClient implements VlmClient {
  MockVlmClient({Random? random, this.delay}) : _random = random ?? Random();

  final Random _random;

  /// 固定延遲（測試用）；null 時隨機 1.5–3 秒。
  final Duration? delay;

  static const _meals = [
    [
      ('Braised pork rice', '滷肉飯', Portion.m, 520, HealthLevel.unhealthy, FoodCategory.rice),
      ('Marinated egg', '滷蛋', Portion.s, 80, HealthLevel.okay, FoodCategory.other),
      ('Stir-fried greens', '炒青菜', Portion.m, 120, HealthLevel.healthy, FoodCategory.other),
    ],
    [
      ('Chicken salad', '雞肉沙拉', Portion.m, 380, HealthLevel.veryHealthy, FoodCategory.other),
      ('Soy milk', '無糖豆漿', Portion.m, 110, HealthLevel.healthy, FoodCategory.other),
    ],
    [
      ('Bubble milk tea', '珍珠奶茶', Portion.l, 520, HealthLevel.junk, FoodCategory.bubbleTea),
      ('Fried chicken cutlet', '雞排', Portion.m, 610, HealthLevel.junk, FoodCategory.friedChicken),
    ],
  ];

  @override
  Future<List<FoodItem>> analyzePhoto(Uint8List jpeg, {required String language}) =>
      _fake(language);

  @override
  Future<List<FoodItem>> analyzeText(String text, {required String language}) => _fake(language);

  Future<List<FoodItem>> _fake(String language) async {
    await Future<void>.delayed(delay ?? Duration(milliseconds: 1500 + _random.nextInt(1500)));
    final meal = _meals[_random.nextInt(_meals.length)];
    return [
      for (final (en, zh, portion, kcal, health, category) in meal)
        FoodItem(
          name: language == 'zh' ? zh : en,
          portion: portion,
          kcal: kcal,
          health: health,
          aiHealth: health,
          category: category,
        ),
    ];
  }
}
