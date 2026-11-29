import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/repositories/meal_repository.dart';
import '../domain/models/meal.dart';
import '../domain/rules/day_rules.dart';

/// 所有紀錄的唯讀檢視：首頁（今日熱量、連續天數）與紀錄頁（月曆、圖表）共用。
/// 資料庫有變動就自動更新。
class JournalController extends ChangeNotifier {
  JournalController(this._repo, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final MealRepository _repo;
  final DateTime Function() _clock;
  StreamSubscription<List<Meal>>? _sub;

  List<Meal> _meals = const [];
  Map<DateTime, DaySummary> _days = const {};
  bool _loaded = false;

  bool get isLoaded => _loaded;
  List<Meal> get meals => _meals;
  DateTime get now => _clock();

  void start() {
    _sub ??= _repo.watchAll().listen((meals) {
      _meals = meals;
      _days = DayRules.groupByDay(meals);
      _loaded = true;
      notifyListeners();
    });
  }

  DaySummary dayOf(DateTime day) {
    final d = DayRules.dayOf(day);
    return _days[d] ?? DaySummary(day: d, meals: const []);
  }

  DaySummary get today => dayOf(_clock());

  int get streak => DayRules.streak(_days.keys, _clock());

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
