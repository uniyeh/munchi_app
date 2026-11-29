import 'package:flutter_test/flutter_test.dart';
import 'package:munchi/domain/models/food_item.dart';
import 'package:munchi/domain/models/meal.dart';
import 'package:munchi/domain/rules/body_rules.dart';
import 'package:munchi/domain/rules/day_rules.dart';
import 'package:munchi/domain/rules/health_rules.dart';
import 'package:munchi/domain/rules/portion_rules.dart';

FoodItem food(int kcal, HealthLevel h) =>
    FoodItem(name: 'x', portion: Portion.m, kcal: kcal, health: h);

void main() {
  group('HealthRules', () {
    test('以熱量的 1.5 次方加權', () {
      // 滷肉飯 520(−1)、滷蛋 80(0)、青菜 120(+1) → 約 −0.76
      final s = HealthRules.averageScore([
        food(520, HealthLevel.unhealthy),
        food(80, HealthLevel.okay),
        food(120, HealthLevel.healthy),
      ]);
      expect(s, closeTo(-0.759, 0.005));
    });

    test('高熱量的食物影響比熱量比例更大', () {
      // 600 垃圾(−2) + 200 很健康(+2)：線性是 −1，加重後更偏垃圾
      final s = HealthRules.averageScore([
        food(600, HealthLevel.junk),
        food(200, HealthLevel.veryHealthy),
      ]);
      expect(s, lessThan(-1));
    });

    test('熱量都是 0 時用簡單平均', () {
      expect(
        HealthRules.averageScore([food(0, HealthLevel.healthy), food(0, HealthLevel.okay)]),
        0.5,
      );
    });

    test('沒有食物 → 0', () => expect(HealthRules.averageScore([]), 0));
  });

  group('BodyRules', () {
    test('健康 → 便便、瘦一階', () {
      final o = BodyRules.outcome(1, [food(300, HealthLevel.healthy)]);
      expect(o.reaction, Reaction.poop);
      expect(o.bodyLevel, 0);
    });

    test('垃圾 → 被砸、胖一階，最多到 2', () {
      expect(BodyRules.outcome(1, [food(500, HealthLevel.junk)]).bodyLevel, 2);
      expect(BodyRules.outcome(2, [food(500, HealthLevel.junk)]).bodyLevel, 2);
    });

    test('預設體型吃健康的 → 停在 0', () {
      expect(BodyRules.outcome(0, [food(300, HealthLevel.veryHealthy)]).bodyLevel, 0);
    });

    test('普通 → 不變', () {
      final o = BodyRules.outcome(1, [food(300, HealthLevel.okay)]);
      expect(o.reaction, Reaction.munch);
      expect(o.bodyLevel, 1);
    });

    test('trigger 名稱', () => expect(BodyRules.triggerFor(2), 'eat2'));
  });

  group('PortionRules', () {
    test('M → L 乘 1.4，取整到 10', () {
      expect(PortionRules.rescaleKcal(520, Portion.m, Portion.l), 730);
    });
    test('S → M', () => expect(PortionRules.rescaleKcal(70, Portion.s, Portion.m), 100));
  });

  group('DayRules.streak', () {
    final now = DateTime(2026, 11, 28, 9);
    test('今天有記錄', () {
      expect(
        DayRules.streak([DateTime(2026, 11, 28), DateTime(2026, 11, 27), DateTime(2026, 11, 26)], now),
        3,
      );
    });
    test('今天還沒記錄，從昨天開始算', () {
      expect(DayRules.streak([DateTime(2026, 11, 27), DateTime(2026, 11, 26)], now), 2);
    });
    test('中斷就停', () {
      expect(DayRules.streak([DateTime(2026, 11, 28), DateTime(2026, 11, 26)], now), 1);
    });
    test('跨月', () {
      expect(
        DayRules.streak([DateTime(2026, 12, 1), DateTime(2026, 11, 30)], DateTime(2026, 12, 1)),
        2,
      );
    });
  });

  group('MealSlot', () {
    test('依時間分餐', () {
      expect(MealSlot.at(DateTime(2026, 1, 1, 8)), MealSlot.breakfast);
      expect(MealSlot.at(DateTime(2026, 1, 1, 12, 30)), MealSlot.lunch);
      expect(MealSlot.at(DateTime(2026, 1, 1, 19)), MealSlot.dinner);
      expect(MealSlot.at(DateTime(2026, 1, 1, 23)), MealSlot.snack);
    });
  });
}
