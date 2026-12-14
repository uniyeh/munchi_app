import 'package:drift/drift.dart';

import '../../domain/models/food_item.dart';
import '../../domain/models/meal.dart';
import '../db/app_database.dart';
import '../device/photo_storage.dart';

/// 餐點的讀寫。畫面與狀態只拿到 domain 的 [Meal]，不碰資料表。
class MealRepository {
  MealRepository(this._db, this._photos);

  final AppDatabase _db;
  final PhotoStorage _photos;

  /// 監看全部餐點（新到舊）。Demo 規模資料少，直接全讀。
  /// 用 join 查詢同時監看 meals 與 meal_items：只改一道食物時畫面也會更新。
  Stream<List<Meal>> watchAll() {
    final query = _db.select(_db.meals).join([
      leftOuterJoin(_db.mealItems, _db.mealItems.mealId.equalsExp(_db.meals.id)),
    ])
      ..orderBy([
        OrderingTerm.desc(_db.meals.eatenAt),
        OrderingTerm.asc(_db.mealItems.position),
      ]);
    return query.watch().map(_groupJoined);
  }

  List<Meal> _groupJoined(List<TypedResult> rows) {
    final order = <int>[];
    final mealRows = <int, MealRow>{};
    final items = <int, List<FoodItem>>{};
    for (final r in rows) {
      final m = r.readTable(_db.meals);
      if (!mealRows.containsKey(m.id)) {
        order.add(m.id);
        mealRows[m.id] = m;
        items[m.id] = [];
      }
      final i = r.readTableOrNull(_db.mealItems);
      if (i != null) items[m.id]!.add(_toFood(i));
    }
    return [for (final id in order) _toMeal(mealRows[id]!, items[id]!)];
  }

  Future<List<Meal>> all() async {
    final rows = await (_db.select(_db.meals)
          ..orderBy([(m) => OrderingTerm.asc(m.eatenAt)]))
        .get();
    return _attachItems(rows);
  }

  /// 存一餐；有照片時一併存檔。回傳存好的 [Meal]。
  Future<Meal> add(MealDraft draft) async {
    final photoFile = draft.photoBytes == null
        ? null
        : await _photos.save(draft.photoBytes!, draft.eatenAt);
    return _db.transaction(() async {
      final id = await _db.into(_db.meals).insert(MealsCompanion.insert(
            eatenAt: draft.eatenAt,
            inputType: draft.inputType.name,
            photoFile: Value(photoFile),
            rawText: Value(draft.rawText),
          ));
      await _db.batch((b) {
        b.insertAll(_db.mealItems, [
          for (final (i, item) in draft.items.indexed)
            MealItemsCompanion.insert(
              mealId: id,
              name: item.name,
              portion: item.portion.code,
              kcal: item.kcal,
              health: item.health.score,
              aiHealth: Value(item.aiHealth?.score),
              editedByUser: Value(item.editedByUser),
              position: Value(i),
              category: Value(item.category.code),
            ),
        ]);
      });
      return Meal(
        id: id,
        eatenAt: draft.eatenAt,
        inputType: draft.inputType,
        items: draft.items,
        photoFile: photoFile,
        rawText: draft.rawText,
      );
    });
  }

  /// 修改一道已存檔的食物（[item] 必須有 id）。
  Future<void> updateItem(FoodItem item) async {
    final id = item.id;
    if (id == null) throw ArgumentError('item has no id');
    await (_db.update(_db.mealItems)..where((i) => i.id.equals(id))).write(
          MealItemsCompanion(
            name: Value(item.name),
            portion: Value(item.portion.code),
            kcal: Value(item.kcal),
            health: Value(item.health.score),
            editedByUser: Value(item.editedByUser),
          ),
        );
  }

  /// 刪除一道食物；那一餐沒有食物了就整餐刪掉（含照片）。
  Future<void> deleteItem(int itemId) async {
    final row = await (_db.select(_db.mealItems)..where((i) => i.id.equals(itemId)))
        .getSingleOrNull();
    if (row == null) return;
    await (_db.delete(_db.mealItems)..where((i) => i.id.equals(itemId))).go();
    final left = await (_db.select(_db.mealItems)..where((i) => i.mealId.equals(row.mealId)))
        .get();
    if (left.isEmpty) await delete(row.mealId);
  }

  Future<void> delete(int mealId) async {
    final row = await (_db.select(_db.meals)..where((m) => m.id.equals(mealId)))
        .getSingleOrNull();
    await (_db.delete(_db.meals)..where((m) => m.id.equals(mealId))).go();
    if (row?.photoFile != null) await _photos.delete(row!.photoFile!);
  }

  /// 刪除所有餐點與照片。
  Future<void> clearAll() async {
    await _db.transaction(() async {
      await _db.delete(_db.mealItems).go();
      await _db.delete(_db.meals).go();
    });
    await _photos.deleteAll();
  }

  Future<List<Meal>> _attachItems(List<MealRow> rows) async {
    if (rows.isEmpty) return const [];
    final ids = rows.map((r) => r.id).toList();
    final itemRows = await (_db.select(_db.mealItems)
          ..where((i) => i.mealId.isIn(ids))
          ..orderBy([(i) => OrderingTerm.asc(i.position)]))
        .get();
    final byMeal = <int, List<FoodItem>>{};
    for (final r in itemRows) {
      byMeal.putIfAbsent(r.mealId, () => []).add(_toFood(r));
    }
    return [for (final r in rows) _toMeal(r, byMeal[r.id] ?? const [])];
  }

  FoodItem _toFood(MealItemRow r) => FoodItem(
        name: r.name,
        portion: Portion.fromCode(r.portion),
        kcal: r.kcal,
        health: HealthLevel.fromScore(r.health),
        aiHealth: r.aiHealth == null ? null : HealthLevel.fromScore(r.aiHealth!),
        editedByUser: r.editedByUser,
        category: FoodCategory.fromCode(r.category),
        id: r.id,
      );

  Meal _toMeal(MealRow r, List<FoodItem> items) => Meal(
        id: r.id,
        eatenAt: r.eatenAt,
        inputType: MealInputType.fromName(r.inputType),
        items: items,
        photoFile: r.photoFile,
        rawText: r.rawText,
      );
}
