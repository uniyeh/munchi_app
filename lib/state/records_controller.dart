import 'package:flutter/foundation.dart';

import '../data/repositories/meal_repository.dart';
import '../domain/models/food_item.dart';
import '../domain/rules/day_rules.dart';
import 'journal_controller.dart';

/// 紀錄頁的狀態：目前看哪個月；也負責修改、刪除已存的食物。
/// 資料本身來自 [JournalController]，資料庫一改就自動更新。
///
/// 修改過去的紀錄不會改變小人的體型（體型只在記新的一餐時變化）。
class RecordsController extends ChangeNotifier {
  RecordsController(this._journal, this._meals) : _month = _firstOfMonth(_journal.now) {
    _journal.addListener(notifyListeners);
  }

  final JournalController _journal;
  final MealRepository _meals;
  DateTime _month;

  static DateTime _firstOfMonth(DateTime t) => DateTime(t.year, t.month);

  DateTime get month => _month;
  DateTime get today => DayRules.dayOf(_journal.now);
  int get daysInMonth => DateTime(_month.year, _month.month + 1, 0).day;

  bool get canGoNext => _month.isBefore(_firstOfMonth(_journal.now));

  void previousMonth() {
    _month = DateTime(_month.year, _month.month - 1);
    notifyListeners();
  }

  void nextMonth() {
    if (!canGoNext) return;
    _month = DateTime(_month.year, _month.month + 1);
    notifyListeners();
  }

  /// 這個月每一天的統計（1 號到月底）。
  List<DaySummary> get days => [
        for (var d = 1; d <= daysInMonth; d++)
          _journal.dayOf(DateTime(_month.year, _month.month, d)),
      ];

  DaySummary dayOf(DateTime day) => _journal.dayOf(day);

  bool isFuture(DateTime day) => day.isAfter(today);

  Future<void> updateItem(FoodItem item) => _meals.updateItem(item);

  Future<void> deleteItem(FoodItem item) async {
    if (item.id != null) await _meals.deleteItem(item.id!);
  }

  @override
  void dispose() {
    _journal.removeListener(notifyListeners);
    super.dispose();
  }
}
