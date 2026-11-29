import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:munchi/data/db/app_database.dart';
import 'package:munchi/data/device/photo_storage.dart';
import 'package:munchi/data/repositories/meal_repository.dart';
import 'package:munchi/domain/models/food_item.dart';
import 'package:munchi/domain/models/meal.dart';

void main() {
  late AppDatabase db;
  late MealRepository repo;
  late Directory tmp;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    tmp = await Directory.systemTemp.createTemp('munchi');
    repo = MealRepository(db, PhotoStorage(baseDir: () async => tmp));
  });

  tearDown(() async {
    await db.close();
    await tmp.delete(recursive: true);
  });

  Future<Meal> seed() async {
    await repo.add(MealDraft(
      eatenAt: DateTime(2026, 11, 28, 12),
      inputType: MealInputType.photo,
      photoBytes: [1, 2, 3],
      items: const [
        FoodItem(name: 'rice', portion: Portion.m, kcal: 500, health: HealthLevel.unhealthy),
        FoodItem(name: 'greens', portion: Portion.m, kcal: 100, health: HealthLevel.healthy),
      ],
    ));
    return (await repo.all()).single;
  }

  test('讀回來的食物有 id，可以修改', () async {
    final meal = await seed();
    final rice = meal.items.first;
    expect(rice.id, isNotNull);

    await repo.updateItem(rice.copyWith(name: 'fried rice', kcal: 650, editedByUser: true));
    final after = (await repo.all()).single.items.first;
    expect(after.name, 'fried rice');
    expect(after.kcal, 650);
    expect(after.editedByUser, isTrue);
  });

  test('刪掉一餐最後一道食物 → 整餐和照片一起刪', () async {
    final meal = await seed();
    final photo = File('${tmp.path}/photos/${meal.photoFile}');
    expect(photo.existsSync(), isTrue);

    await repo.deleteItem(meal.items[0].id!);
    expect((await repo.all()).single.items, hasLength(1));

    await repo.deleteItem(meal.items[1].id!);
    expect(await repo.all(), isEmpty);
    expect(photo.existsSync(), isFalse);
  });

  test('監看：只改或刪一道食物時也會收到更新', () async {
    final meal = await seed();
    final updates = <List<Meal>>[];
    final sub = repo.watchAll().listen(updates.add);
    await pumpEventQueue();

    await repo.updateItem(meal.items.first.copyWith(kcal: 999));
    await pumpEventQueue();
    expect(updates.last.single.items.first.kcal, 999);

    await repo.deleteItem(meal.items[1].id!);
    await pumpEventQueue();
    expect(updates.last.single.items, hasLength(1));

    await sub.cancel();
  });
}
