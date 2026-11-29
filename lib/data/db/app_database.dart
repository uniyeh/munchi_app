import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// 一餐。總熱量與健康程度由 [MealItems] 算出，不重複存。
@DataClassName('MealRow')
class Meals extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get eatenAt => dateTime()();

  /// photo／text／manual
  TextColumn get inputType => text()();

  /// 照片檔名（不含路徑）
  TextColumn get photoFile => text().nullable()();
  TextColumn get rawText => text().nullable()();
}

/// 一餐裡的每道食物。
@DataClassName('MealItemRow')
class MealItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get mealId =>
      integer().references(Meals, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();

  /// S／M／L
  TextColumn get portion => text()();
  IntColumn get kcal => integer()();

  /// −2…+2
  IntColumn get health => integer()();
  IntColumn get aiHealth => integer().nullable()();
  BoolColumn get editedByUser => boolean().withDefault(const Constant(false))();
  IntColumn get position => integer().withDefault(const Constant(0))();
}

/// 設定與小人狀態（每日目標、語言、體型階數）。
@DataClassName('KeyValueRow')
class KeyValues extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [Meals, MealItems, KeyValues])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'munchi'));

  /// 改了資料表就 +1，並在 [migration] 寫升級步驟。
  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
