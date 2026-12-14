/// 一道食物：名稱、份量、熱量、健康程度。
/// 純 Dart，不依賴 Flutter 或資料庫，方便測試與重用。
library;

import 'food_category.dart';

export 'food_category.dart';

/// 份量：小／中／大。改份量時熱量照 [factor] 比例換算。
enum Portion {
  s('S', 0.7),
  m('M', 1.0),
  l('L', 1.4);

  const Portion(this.code, this.factor);

  /// 存進資料庫、與 AI 溝通用的代碼。
  final String code;

  /// 相對於中份的熱量倍率。
  final double factor;

  static Portion fromCode(String? code) =>
      Portion.values.firstWhere((p) => p.code == code?.toUpperCase(), orElse: () => Portion.m);
}

/// 健康色尺：+2（很健康）… −2（垃圾食物）。
enum HealthLevel {
  veryHealthy(2),
  healthy(1),
  okay(0),
  unhealthy(-1),
  junk(-2);

  const HealthLevel(this.score);

  final int score;

  static HealthLevel fromScore(num score) {
    final s = score.round().clamp(-2, 2);
    return HealthLevel.values.firstWhere((h) => h.score == s);
  }
}

class FoodItem {
  const FoodItem({
    required this.name,
    required this.portion,
    required this.kcal,
    required this.health,
    this.aiHealth,
    this.editedByUser = false,
    this.category = FoodCategory.other,
    this.id,
  });

  /// 資料庫裡的 id；還沒存檔（Feed 流程中的草稿）時為 null。
  final int? id;

  final String name;
  final Portion portion;
  final int kcal;
  final HealthLevel health;

  /// AI 原本判斷的健康程度；使用者手動新增的食物為 null。
  final HealthLevel? aiHealth;

  final bool editedByUser;

  /// 食物類別（AI 判斷；手動新增為 [FoodCategory.other]）。只用來挑被砸時丟的圖。
  final FoodCategory category;

  FoodItem copyWith({
    String? name,
    Portion? portion,
    int? kcal,
    HealthLevel? health,
    bool? editedByUser,
  }) => FoodItem(
    name: name ?? this.name,
    portion: portion ?? this.portion,
    kcal: kcal ?? this.kcal,
    health: health ?? this.health,
    aiHealth: aiHealth,
    editedByUser: editedByUser ?? this.editedByUser,
    category: category,
    id: id,
  );

  @override
  bool operator ==(Object other) =>
      other is FoodItem &&
      other.id == id &&
      other.name == name &&
      other.portion == portion &&
      other.kcal == kcal &&
      other.health == health &&
      other.aiHealth == aiHealth &&
      other.editedByUser == editedByUser &&
      other.category == category;

  @override
  int get hashCode =>
      Object.hash(id, name, portion, kcal, health, aiHealth, editedByUser, category);

  @override
  String toString() => 'FoodItem($name, ${portion.code}, $kcal kcal, $health)';
}
