import 'dart:async';

import 'package:flutter/foundation.dart';

import '../character/munchi_rive.dart';
import '../data/repositories/settings_repository.dart';
import '../domain/models/meal.dart';
import '../domain/rules/body_rules.dart';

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

  /// 反應動畫開始後多久切換體型。
  /// hit：等被砸、搖晃整段播完（CharacterStage 1600ms 的 75% ≈ 1200ms）再變胖，使用者才看得到。
  /// poop：便便落地時變瘦。
  static const impactDelay = {
    Reaction.hit: Duration(milliseconds: 1300),
    Reaction.poop: Duration(milliseconds: 1100),
    Reaction.munch: Duration.zero,
  };

  int _bodyLevel = 0;
  ReactionEvent? _reaction;
  int _seq = 0;
  Timer? _impactTimer;

  int get bodyLevel => _bodyLevel;
  ReactionEvent? get reaction => _reaction;

  Future<void> load() async {
    _bodyLevel = await _settings.bodyLevel();
    await rive.load();
    // Rive 一開始是預設體型，把存檔的體型補回來。
    if (_bodyLevel != BodyRules.minLevel) rive.fire(BodyRules.triggerFor(_bodyLevel));
    notifyListeners();
  }

  /// 一餐存檔後呼叫：決定反應、排程體型變化。
  Future<void> onMealLogged(Meal meal) async {
    final outcome = BodyRules.outcome(_bodyLevel, meal.items);
    _reaction = ReactionEvent(++_seq, outcome.reaction, meal);
    notifyListeners();

    final changed = outcome.bodyLevel != _bodyLevel;
    _bodyLevel = outcome.bodyLevel;
    await _settings.setBodyLevel(_bodyLevel);
    if (changed) {
      _impactTimer?.cancel();
      _impactTimer = Timer(startDelay + impactDelay[outcome.reaction]!, () {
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
    _bodyLevel = BodyRules.minLevel;
    _reaction = null;
    await _settings.setBodyLevel(_bodyLevel);
    rive.fire(BodyRules.triggerFor(_bodyLevel));
    notifyListeners();
  }

  @override
  void dispose() {
    _impactTimer?.cancel();
    rive.dispose();
    super.dispose();
  }
}
