import 'package:flutter/foundation.dart';

import '../data/device/csv_exporter.dart';
import '../data/repositories/meal_repository.dart';
import '../data/repositories/settings_repository.dart';
import 'character_controller.dart';

/// 設定頁的狀態：每日熱量目標、語言、匯出與清除資料。
class SettingsController extends ChangeNotifier {
  SettingsController(
    this._repo, {
    required MealRepository meals,
    required CharacterController character,
    CsvExporter? exporter,
  })  : _meals = meals,
        _character = character,
        _exporter = exporter ?? CsvExporter();

  final SettingsRepository _repo;
  final MealRepository _meals;
  final CharacterController _character;
  final CsvExporter _exporter;

  static const minGoal = 800;
  static const maxGoal = 5000;
  static const goalStep = 50;

  int _dailyGoal = SettingsRepository.defaultGoal;
  String _language = SettingsRepository.defaultLanguage;

  int get dailyGoal => _dailyGoal;

  /// `en` 或 `zh`
  String get language => _language;

  Future<void> load() async {
    _dailyGoal = await _repo.dailyGoal();
    _language = await _repo.language();
    notifyListeners();
  }

  Future<void> setDailyGoal(int kcal) async {
    final v = kcal.clamp(minGoal, maxGoal);
    if (v == _dailyGoal) return;
    _dailyGoal = v;
    notifyListeners();
    await _repo.setDailyGoal(v);
  }

  Future<void> stepDailyGoal(int direction) =>
      setDailyGoal(_dailyGoal + direction.sign * goalStep);

  Future<void> setLanguage(String code) async {
    if (code == _language) return;
    _language = code;
    notifyListeners();
    await _repo.setLanguage(code);
  }

  /// 匯出全部紀錄；沒有紀錄時回傳 false。
  Future<bool> exportCsv() async {
    final all = await _meals.all();
    if (all.isEmpty) return false;
    await _exporter.share(all);
    return true;
  }

  /// 刪除所有餐點與照片，小人回到預設體型。
  Future<void> clearAllRecords() async {
    await _meals.clearAll();
    await _character.reset();
  }
}
