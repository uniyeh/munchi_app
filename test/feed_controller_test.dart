import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:munchi/data/api/vlm_client.dart';
import 'package:munchi/data/db/app_database.dart';
import 'package:munchi/data/device/photo_picker.dart';
import 'package:munchi/data/device/photo_storage.dart';
import 'package:munchi/data/repositories/meal_repository.dart';
import 'package:munchi/domain/models/food_item.dart';
import 'package:munchi/domain/models/meal.dart';
import 'package:munchi/state/feed_controller.dart';

/// 可控的假 AI：測試決定何時、回傳什麼。
class FakeVlm implements VlmClient {
  Completer<List<FoodItem>> next = Completer();
  int calls = 0;

  @override
  Future<List<FoodItem>> analyzePhoto(Uint8List jpeg, {required String language}) {
    calls++;
    return next.future;
  }

  @override
  Future<List<FoodItem>> analyzeText(String text, {required String language}) {
    calls++;
    return next.future;
  }
}

class FakePicker implements PhotoPicker {
  Uint8List? result = Uint8List.fromList([1, 2, 3]);

  @override
  Future<Uint8List?> pick(PhotoSource source) async => result;
}

const rice = FoodItem(
  name: 'rice',
  portion: Portion.m,
  kcal: 500,
  health: HealthLevel.unhealthy,
  aiHealth: HealthLevel.unhealthy,
);

void main() {
  late AppDatabase db;
  late MealRepository repo;
  late FakeVlm vlm;
  late FakePicker picker;
  late List<Meal> saved;
  late Directory tmp;

  FeedController make() => FeedController(
        vlm: vlm,
        picker: picker,
        meals: repo,
        language: () => 'en',
        onMealSaved: (m) async => saved.add(m),
        timeout: const Duration(seconds: 5),
      );

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    tmp = await Directory.systemTemp.createTemp('munchi');
    repo = MealRepository(db, PhotoStorage(baseDir: () async => tmp));
    vlm = FakeVlm();
    picker = FakePicker();
    saved = [];
  });

  tearDown(() async {
    await db.close();
    await tmp.delete(recursive: true);
  });

  test('拍照 → 分析 → 成功 → 結果 → 存檔', () async {
    final c = make();
    final picking = c.pickPhoto(PhotoSource.camera);
    await pumpEventQueue();
    expect(c.step, FeedStep.analyzing);

    vlm.next.complete([rice]);
    await picking;
    expect(c.step, FeedStep.success);
    expect(c.progress, 1);

    c.showResult();
    expect(c.totalKcal, 500);

    final meal = await c.feed();
    expect(meal, isNotNull);
    expect(saved.single.items.single.name, 'rice');
    expect(saved.single.photoFile, isNotNull);

    final all = await repo.all();
    expect(all.single.inputType, MealInputType.photo);
    c.dispose();
  });

  test('使用者取消選圖 → 停在選擇頁', () async {
    picker.result = null;
    final c = make();
    await c.pickPhoto(PhotoSource.album);
    expect(c.step, FeedStep.choose);
    expect(vlm.calls, 0);
    c.dispose();
  });

  test('AI 認不出 → 失敗頁 → 改用打字新增', () async {
    final c = make();
    final run = c.submitText('???');
    vlm.next.completeError(const VlmException(VlmFailure.noFood));
    await run;
    expect(c.step, FeedStep.failed);
    expect(c.failure, VlmFailure.noFood);

    c.typeInstead();
    expect(c.step, FeedStep.edit);
    expect(c.editor!.canSave, isFalse);
    c.editor!.setName('Dumplings');
    c.editor!.setKcal(400);
    c.saveEdit();
    expect(c.step, FeedStep.result);
    expect(c.items.single.editedByUser, isTrue);
    c.dispose();
  });

  test('編輯：改份量換算熱量、健康三選一保留 AI 的級數', () async {
    final c = make();
    final run = c.submitText('rice');
    vlm.next.complete([rice.copyWith(health: HealthLevel.junk).copyWith()]);
    await run;
    c.showResult();
    c.editItem(0);
    final e = c.editor!;
    e.setPortion(Portion.l);
    expect(e.item.kcal, 700);
    e.setHealthGroup(1);
    expect(e.item.health, HealthLevel.healthy);
    e.setHealthGroup(-1);
    // AI 原判斷是 unhealthy（−1），方向相同 → 用 AI 的級數
    expect(e.item.health, HealthLevel.unhealthy);
    c.saveEdit();
    expect(c.items.single.kcal, 700);
    c.dispose();
  });

  test('取消後才回來的結果會被忽略', () async {
    final c = make();
    final run = c.submitText('rice');
    c.cancelAnalysis();
    vlm.next.complete([rice]);
    await run;
    expect(c.step, FeedStep.analyzing);
    c.dispose();
  });

  test('超時 → 失敗（network）', () async {
    final c = FeedController(
      vlm: vlm,
      picker: picker,
      meals: repo,
      language: () => 'en',
      onMealSaved: (m) async {},
      timeout: const Duration(milliseconds: 50),
    );
    await c.submitText('rice');
    expect(c.step, FeedStep.failed);
    expect(c.failure, VlmFailure.network);
    c.dispose();
  });

  test('刪除食物、沒有食物時不能 Feed', () async {
    final c = make();
    final run = c.submitText('rice');
    vlm.next.complete([rice]);
    await run;
    c.showResult();
    c.editItem(0);
    c.deleteEditing();
    expect(c.items, isEmpty);
    expect(c.canFeed, isFalse);
    c.dispose();
  });

  group('補記過去的餐', () {
    final now = DateTime(2026, 12, 14, 18, 30);
    FeedController makeAt({DateTime? eatenAt}) => FeedController(
      vlm: vlm,
      picker: picker,
      meals: repo,
      language: () => 'en',
      onMealSaved: (m) async => saved.add(m),
      eatenAt: eatenAt,
      clock: () => now,
    );

    Future<Meal?> feedOne(FeedController c) async {
      c.addItem();
      c.editor!.setName('rice');
      c.saveEdit();
      return c.feed();
    }

    test('預設是現在，存檔後通知小人', () async {
      final c = makeAt();
      expect(c.eatenAt, now);
      expect(c.isBackfill, isFalse);
      final meal = await feedOne(c);
      expect(meal!.eatenAt, now);
      expect(saved, hasLength(1));
      c.dispose();
    });

    test('改成前幾天：存在那一天，不通知小人', () async {
      final c = makeAt();
      c.setEatenAt(DateTime(2026, 12, 10, 12));
      expect(c.isBackfill, isTrue);
      final meal = await feedOne(c);
      expect(meal!.eatenAt, DateTime(2026, 12, 10, 12));
      expect(saved, isEmpty);
      expect((await repo.watchAll().first).single.eatenAt, DateTime(2026, 12, 10, 12));
      c.dispose();
    });

    test('今天稍早：仍算今天，通知小人', () async {
      final c = makeAt();
      c.setEatenAt(DateTime(2026, 12, 14, 8));
      expect(c.isBackfill, isFalse);
      await feedOne(c);
      expect(saved, hasLength(1));
      c.dispose();
    });

    test('從紀錄頁帶入日期；不能選未來', () async {
      final c = makeAt(eatenAt: DateTime(2026, 12, 1, 12));
      expect(c.isBackfill, isTrue);
      c.setEatenAt(DateTime(2026, 12, 20));
      expect(c.eatenAt, now);
      c.dispose();
    });
  });
}
