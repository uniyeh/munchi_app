import 'dart:math' as math;

import '../models/food_item.dart';

/// 健康分數的計算規則。集中在這裡，之後要改規則只動這個檔案。
class HealthRules {
  const HealthRules._();

  /// 熱量加權的次方：1 = 與熱量成正比；大於 1 時高熱量的食物影響更大。
  /// 1.5 的效果：520 kcal 的主食配 80、120 kcal 的小菜，主食約佔 85%。
  static const double kcalWeightExponent = 1.5;

  static double _weight(int kcal) => math.pow(kcal, kcalWeightExponent).toDouble();

  /// 以熱量加權平均多道食物的健康分數（−2…+2，未四捨五入）。
  /// 沒有食物時回傳 0。熱量都是 0 時改用簡單平均。
  static double averageScore(Iterable<FoodItem> items) {
    final list = items.toList();
    if (list.isEmpty) return 0;
    final totalKcal = list.fold<int>(0, (s, i) => s + i.kcal);
    if (totalKcal <= 0) {
      return list.fold<int>(0, (s, i) => s + i.health.score) / list.length;
    }
    final totalWeight = list.fold<double>(0, (s, i) => s + _weight(i.kcal));
    final weighted =
        list.fold<double>(0, (s, i) => s + i.health.score * _weight(i.kcal));
    return weighted / totalWeight;
  }

  static HealthLevel average(Iterable<FoodItem> items) =>
      HealthLevel.fromScore(averageScore(items));
}
