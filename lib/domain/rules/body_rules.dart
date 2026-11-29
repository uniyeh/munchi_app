import '../models/food_item.dart';
import 'health_rules.dart';

/// 小人對一餐的反應。
enum Reaction {
  /// 垃圾食物：被食物砸、變胖一階。
  hit,

  /// 健康的一餐：拉出彩虹便便、變瘦一階。
  poop,

  /// 普通的一餐：開心吃掉，體型不變。
  munch,
}

/// 一餐吃完後的結果：反應動畫與新的體型階數。
class MealOutcome {
  const MealOutcome({required this.reaction, required this.bodyLevel});

  final Reaction reaction;
  final int bodyLevel;
}

/// 胖瘦規則。體型階數 0（預設）… [maxLevel]（最胖），
/// 對應 Rive 的 trigger `eat0`、`eat1`、`eat2`。
class BodyRules {
  const BodyRules._();

  static const int minLevel = 0;
  static const int maxLevel = 2;

  /// 一餐的加權健康分數 ≥ 這個值算健康（變瘦）。
  static const double healthyThreshold = 0.5;

  /// 一餐的加權健康分數 ≤ 這個值算不健康（變胖）。
  static const double junkThreshold = -0.5;

  static Reaction reactionFor(Iterable<FoodItem> items) {
    final score = HealthRules.averageScore(items);
    if (score >= healthyThreshold) return Reaction.poop;
    if (score <= junkThreshold) return Reaction.hit;
    return Reaction.munch;
  }

  static MealOutcome outcome(int currentLevel, Iterable<FoodItem> items) {
    final reaction = reactionFor(items);
    final delta = switch (reaction) {
      Reaction.hit => 1,
      Reaction.poop => -1,
      Reaction.munch => 0,
    };
    final next = (currentLevel + delta).clamp(minLevel, maxLevel);
    return MealOutcome(reaction: reaction, bodyLevel: next);
  }

  /// Rive 裡對應這個體型的 trigger 名稱。
  static String triggerFor(int level) => 'eat${level.clamp(minLevel, maxLevel)}';
}
