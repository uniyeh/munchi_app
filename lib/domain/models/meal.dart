import '../rules/health_rules.dart';
import 'food_item.dart';

/// 這一餐是怎麼記錄的。
enum MealInputType {
  photo,
  text,
  manual;

  static MealInputType fromName(String? name) => MealInputType.values
      .firstWhere((t) => t.name == name, orElse: () => MealInputType.manual);
}

/// 依時間判斷的餐別，用在結果頁標題。
enum MealSlot {
  breakfast,
  lunch,
  dinner,
  snack;

  static MealSlot at(DateTime t) {
    final minutes = t.hour * 60 + t.minute;
    if (minutes >= 5 * 60 && minutes < 10 * 60 + 30) return MealSlot.breakfast;
    if (minutes >= 10 * 60 + 30 && minutes < 15 * 60) return MealSlot.lunch;
    if (minutes >= 17 * 60 && minutes < 21 * 60) return MealSlot.dinner;
    return MealSlot.snack;
  }
}

/// 已存進資料庫的一餐。
class Meal {
  const Meal({
    required this.id,
    required this.eatenAt,
    required this.inputType,
    required this.items,
    this.photoFile,
    this.rawText,
  });

  final int id;
  final DateTime eatenAt;
  final MealInputType inputType;
  final List<FoodItem> items;

  /// 照片檔名（只存檔名，路徑在執行時組合，見 PhotoStorage）。
  final String? photoFile;
  final String? rawText;

  int get totalKcal => items.fold(0, (sum, i) => sum + i.kcal);

  /// 這一餐整體的健康程度（以熱量加權）。
  HealthLevel get health => HealthRules.average(items);
}

/// 還沒存檔的一餐（Feed 流程中的草稿）。
class MealDraft {
  const MealDraft({
    required this.eatenAt,
    required this.inputType,
    required this.items,
    this.photoBytes,
    this.rawText,
  });

  final DateTime eatenAt;
  final MealInputType inputType;
  final List<FoodItem> items;
  final List<int>? photoBytes;
  final String? rawText;
}
