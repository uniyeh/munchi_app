import '../db/app_database.dart';

/// 設定與小人狀態，存在 key-value 表。
class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  static const _goalKey = 'daily_goal_kcal';
  static const _languageKey = 'language';
  static const _bodyLevelKey = 'body_level';

  static const defaultGoal = 1800;
  static const defaultLanguage = 'en';

  Future<int> dailyGoal() async =>
      int.tryParse(await _get(_goalKey) ?? '') ?? defaultGoal;
  Future<void> setDailyGoal(int kcal) => _set(_goalKey, '$kcal');

  /// `en` 或 `zh`
  Future<String> language() async => await _get(_languageKey) ?? defaultLanguage;
  Future<void> setLanguage(String code) => _set(_languageKey, code);

  Future<int> bodyLevel() async => int.tryParse(await _get(_bodyLevelKey) ?? '') ?? 0;
  Future<void> setBodyLevel(int level) => _set(_bodyLevelKey, '$level');

  Future<String?> _get(String key) async {
    final row = await (_db.select(_db.keyValues)..where((k) => k.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<void> _set(String key, String value) => _db
      .into(_db.keyValues)
      .insertOnConflictUpdate(KeyValuesCompanion.insert(key: key, value: value));
}
