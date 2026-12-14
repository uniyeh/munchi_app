import 'package:flutter_test/flutter_test.dart';
import 'package:munchi/data/api/vlm_prompt.dart';
import 'package:munchi/domain/models/food_item.dart';
import 'package:munchi/domain/rules/throw_rules.dart';

FoodItem _f(String name, int kcal, HealthLevel h, [FoodCategory c = FoodCategory.other]) =>
    FoodItem(name: name, portion: Portion.m, kcal: kcal, health: h, category: c);

void main() {
  test('丟最傷身的那道：健康分數低且熱量高', () {
    final items = [
      _f('炒青菜', 120, HealthLevel.healthy),
      _f('珍珠奶茶', 520, HealthLevel.junk, FoodCategory.bubbleTea),
      _f('滷肉飯', 520, HealthLevel.unhealthy, FoodCategory.rice),
    ];
    expect(ThrowRules.imageFor(items), 'bubble_tea');
  });

  test('飯類丟滷肉飯、麵類丟炸醬麵', () {
    expect(
      ThrowRules.imageFor([_f('咖哩飯', 700, HealthLevel.junk, FoodCategory.rice)]),
      'lurou_rice',
    );
    expect(
      ThrowRules.imageFor([_f('牛肉麵', 700, HealthLevel.junk, FoodCategory.noodles)]),
      'zhajiang_noodles',
    );
  });

  test('手動新增（other）用名稱猜；猜不到用漢堡', () {
    expect(ThrowRules.imageFor([_f('鹽酥雞', 600, HealthLevel.junk)]), 'fried_chicken');
    expect(ThrowRules.imageFor([_f('蛋餅', 400, HealthLevel.unhealthy)]), 'egg_crepe');
    expect(ThrowRules.imageFor([_f('Pepperoni pizza', 800, HealthLevel.junk)]), 'pizza');
    expect(ThrowRules.imageFor([_f('不知名的東西', 800, HealthLevel.junk)]), 'burger');
    expect(ThrowRules.imageFor(const []), 'burger');
  });

  test('每個有圖的類別都對得到 assets/food 的檔名', () {
    for (final c in FoodCategory.values) {
      if (c == FoodCategory.other) continue;
      expect(c.image, isNotNull, reason: c.code);
    }
  });

  test('AI schema 的類別清單與 FoodCategory 一致', () {
    final props = ((VlmPrompt.schema['properties'] as Map)['items'] as Map)['items'] as Map;
    final category = (props['properties'] as Map)['category'] as Map;
    expect(category['enum'], FoodCategory.codes);
  });

  test('解析 AI 回傳的類別', () {
    final items = VlmPrompt.parse(
      '{"items":[{"name":"珍奶","portion":"L","kcal":500,"health":"junk","category":"bubble_tea"},'
      '{"name":"x","portion":"M","kcal":10,"health":"okay","category":"???"}]}',
    );
    expect(items[0].category, FoodCategory.bubbleTea);
    expect(items[1].category, FoodCategory.other);
  });
}
