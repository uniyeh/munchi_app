import 'dart:math' as math;

import '../models/food_item.dart';
import 'health_rules.dart';

/// 吃得不健康（被砸）時，決定丟哪一張食物圖。
class ThrowRules {
  const ThrowRules._();

  /// 沒有對應圖片時的預設。
  static const fallback = FoodCategory.burger;

  /// 挑「最傷身」的那道：健康分數越低、熱量越高越優先
  /// （與 [HealthRules] 相同的熱量加權）。回傳 assets/images/food/ 的檔名。
  static String imageFor(List<FoodItem> items) {
    FoodItem? worst;
    var worstHarm = double.negativeInfinity;
    for (final item in items) {
      final harm =
          -item.health.score *
          math.pow(math.max(item.kcal, 1), HealthRules.kcalWeightExponent).toDouble();
      if (harm > worstHarm) {
        worstHarm = harm;
        worst = item;
      }
    }
    if (worst == null) return fallback.image!;
    var category = worst.category;
    if (category == FoodCategory.other) category = FoodCategory.guess(worst.name);
    return (category.image ?? fallback.image)!;
  }

  static String assetFor(List<FoodItem> items) => 'assets/images/food/${imageFor(items)}.png';
}
