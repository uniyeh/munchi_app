import '../models/food_item.dart';
import '../models/meal.dart';
import 'health_rules.dart';

/// 一天的統計：總熱量、健康程度、記了幾餐。
class DaySummary {
  const DaySummary({required this.day, required this.meals});

  /// 當天 00:00。
  final DateTime day;
  final List<Meal> meals;

  List<FoodItem> get items => [for (final m in meals) ...m.items];
  int get totalKcal => meals.fold(0, (s, m) => s + m.totalKcal);
  bool get isEmpty => meals.isEmpty;
  HealthLevel get health => HealthRules.average(items);
}

/// 日期相關的純函式：分組、連續天數。
class DayRules {
  const DayRules._();

  static DateTime dayOf(DateTime t) => DateTime(t.year, t.month, t.day);

  /// 把餐點依日期分組。
  static Map<DateTime, DaySummary> groupByDay(Iterable<Meal> meals) {
    final map = <DateTime, List<Meal>>{};
    for (final m in meals) {
      map.putIfAbsent(dayOf(m.eatenAt), () => []).add(m);
    }
    return {
      for (final e in map.entries)
        e.key: DaySummary(
          day: e.key,
          meals: e.value..sort((a, b) => a.eatenAt.compareTo(b.eatenAt)),
        ),
    };
  }

  /// 連續記錄天數：從今天往回數；今天還沒記錄時從昨天開始數，
  /// 這樣早上還沒吃東西時連續天數不會突然變 0。
  static int streak(Iterable<DateTime> loggedDays, DateTime now) {
    final days = loggedDays.map(dayOf).toSet();
    var cursor = dayOf(now);
    if (!days.contains(cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }
    var count = 0;
    while (days.contains(cursor)) {
      count++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }
    return count;
  }
}
