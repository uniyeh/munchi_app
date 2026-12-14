import 'dart:async';

import 'package:flutter/foundation.dart';

import '../character/munchi_rive.dart';
import '../data/repositories/settings_repository.dart';
import '../domain/models/meal.dart';
import '../domain/rules/body_rules.dart';
import '../domain/rules/throw_rules.dart';

/// 一次要播放的反應。[id] 每次遞增，畫面用它判斷是不是新事件。
class ReactionEvent {
  const ReactionEvent(this.id, this.reaction, this.meal);

  final int id;
  final Reaction reaction;
  final Meal meal;
}

/// 小人的狀態：體型階數、目前要播的反應。
/// Rive 細節包在 [MunchiRive]；這裡只決定「什麼時候變胖／變瘦」。
class CharacterController extends ChangeNotifier {
  CharacterController(this._settings, this.rive);

  final SettingsRepository _settings;
  final MunchiRive rive;

  /// 存檔後等 Feed 視窗關掉再開始播反應。
  static const startDelay = Duration(milliseconds: 300);

  /// .riv 裡 hit／poop 狀態的長度：播完才觸發 eat0–2 改體型（先被砸再變胖）。
  /// 實測：目前的 .riv 在 hit 狀態結束前（約 1.3 秒）送 eat 會被忽略，所以要等它播完。
  /// 在 Rive 改了動畫長度就改這裡。
  static const riveReactionLength = {
    Reaction.hit: Duration(milliseconds: 1400),
    Reaction.poop: Duration(milliseconds: 1300),
    Reaction.munch: Duration.zero,
  };

  /// 舊版 .riv（沒有 hit／poop trigger）時，Flutter 畫的反應動畫多久後切換體型。
  static const impactDelay = {
    Reaction.hit: Duration(milliseconds: 1300),
    Reaction.poop: Duration(milliseconds: 1100),
    Reaction.munch: Duration.zero,
  };

  int _bodyLevel = 0;
  ReactionEvent? _reaction;
  int _seq = 0;
  Timer? _impactTimer;
  Timer? _reactionTimer;

  int get bodyLevel => _bodyLevel;
  ReactionEvent? get reaction => _reaction;

  /// .riv 有 hit／poop 動畫時由 Rive 播；否則由 CharacterStage 用 Flutter 畫。
  bool get riveReactions => rive.has('hit') && rive.has('poop');

  Future<void> load() async {
    _bodyLevel = await _settings.bodyLevel();
    await rive.load();
    // Rive 一開始是預設體型，把存檔的體型補回來。
    if (_bodyLevel != BodyRules.minLevel) rive.fire(BodyRules.triggerFor(_bodyLevel));
    notifyListeners();
  }

  /// 一餐存檔後呼叫：決定反應、排程 Rive 動畫與體型變化。
  /// 順序：（等 Feed 視窗關掉）→ hit 或 poop → 動畫播完 → eat0／eat1／eat2。
  Future<void> onMealLogged(Meal meal) async {
    final outcome = BodyRules.outcome(_bodyLevel, meal.items);
    final reaction = outcome.reaction;
    _reaction = ReactionEvent(++_seq, reaction, meal);
    notifyListeners();

    final useRive = riveReactions && reaction != Reaction.munch;
    if (useRive) {
      // 被砸前先把要丟的食物圖換好；圖片載入很快，會在 startDelay 內完成。
      if (reaction == Reaction.hit) {
        debugPrint(
          '[Munchi] 被砸：${[for (final i in meal.items) '${i.name}(${i.category.code}, ${i.health.name}, ${i.kcal})']} → ${ThrowRules.assetFor(meal.items)}',
        );
      }
      final ready = reaction == Reaction.hit
          ? rive.setImageAsset('food', ThrowRules.assetFor(meal.items))
          : Future.value(true);
      _reactionTimer?.cancel();
      _reactionTimer = Timer(startDelay, () async {
        await ready;
        rive.fire(reaction.name);
      });
    }

    final changed = outcome.bodyLevel != _bodyLevel;
    _bodyLevel = outcome.bodyLevel;
    await _settings.setBodyLevel(_bodyLevel);
    if (changed) {
      final wait = (useRive ? riveReactionLength : impactDelay)[reaction]!;
      _impactTimer?.cancel();
      _impactTimer = Timer(startDelay + wait, () {
        rive.fire(BodyRules.triggerFor(_bodyLevel));
      });
    }
  }

  /// 畫面播完反應後呼叫。
  void clearReaction(int id) {
    if (_reaction?.id != id) return;
    _reaction = null;
    notifyListeners();
  }

  /// 清除所有紀錄時回到預設體型。
  Future<void> reset() async {
    _impactTimer?.cancel();
    _reactionTimer?.cancel();
    _bodyLevel = BodyRules.minLevel;
    _reaction = null;
    await _settings.setBodyLevel(_bodyLevel);
    rive.fire(BodyRules.triggerFor(_bodyLevel));
    notifyListeners();
  }

  @override
  void dispose() {
    _impactTimer?.cancel();
    _reactionTimer?.cancel();
    rive.dispose();
    super.dispose();
  }
}
