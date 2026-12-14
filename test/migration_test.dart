import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:munchi/data/db/app_database.dart';

void main() {
  test('v1 資料庫升級到 v2：舊資料保留，category 補成 other', () async {
    // 1. 取得目前（v2）的建表語法，拿掉 category 欄位，當作 v1。
    final fresh = AppDatabase(NativeDatabase.memory());
    final tables = await fresh
        .customSelect(
          "SELECT sql FROM sqlite_master WHERE type = 'table' AND sql IS NOT NULL "
          "AND name NOT LIKE 'sqlite_%'",
        )
        .get();
    await fresh.close();
    final v1 = tables
        .map(
          (r) => r
              .read<String>('sql')
              .replaceAll(RegExp(r""",\s*"category" TEXT NOT NULL DEFAULT 'other'"""), ''),
        )
        .toList();
    expect(v1.any((s) => s.contains('category')), isFalse);

    // 2. 建一個 v1 資料庫並放一筆舊資料。
    void createV1(dynamic raw) {
      for (final sql in v1) {
        raw.execute(sql);
      }
      raw.execute("INSERT INTO meals (id, eaten_at, input_type) VALUES (1, 0, 'text')");
      raw.execute(
        "INSERT INTO meal_items (meal_id, name, portion, kcal, health) "
        "VALUES (1, '滷肉飯', 'M', 520, -1)",
      );
      raw.execute('PRAGMA user_version = 1');
    }

    // 3. 用 App 打開 → 自動升級。
    final db = AppDatabase(NativeDatabase.memory(setup: createV1));
    final rows = await db.select(db.mealItems).get();
    expect(rows.single.name, '滷肉飯');
    expect(rows.single.category, 'other');
    await db.close();
  });
}
