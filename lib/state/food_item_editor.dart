import 'package:flutter/foundation.dart';

import '../domain/models/food_item.dart';
import '../domain/rules/portion_rules.dart';

/// 編輯一道食物的狀態：記一餐流程與紀錄詳情共用。
/// 只管表單內容；存到哪裡由呼叫的人決定（FeedController 存回草稿，RecordsController 存進資料庫）。
class FoodItemEditor extends ChangeNotifier {
  FoodItemEditor.existing(FoodItem item)
      : original = item,
        _item = item;

  FoodItemEditor.blank()
      : original = null,
        _item = const FoodItem(
          name: '',
          portion: Portion.m,
          kcal: 0,
          health: HealthLevel.okay,
        );

  /// 編輯前的食物；新增時為 null。
  final FoodItem? original;
  FoodItem _item;

  FoodItem get item => _item;
  bool get isNew => original == null;
  bool get canSave => _item.name.trim().isNotEmpty;

  void setName(String name) => _set(_item.copyWith(name: name));

  /// 改份量時熱量照比例換算。
  void setPortion(Portion portion) => _set(_item.copyWith(
        portion: portion,
        kcal: PortionRules.rescaleKcal(_item.kcal, _item.portion, portion),
      ));

  void setKcal(int kcal) => _set(_item.copyWith(kcal: kcal.clamp(0, 9999)));

  void stepKcal(int delta) => setKcal(_item.kcal + delta);

  /// 編輯頁只有三顆按鈕（健康／普通／不健康），色尺有五級。
  /// 選的方向和 AI 原判斷相同時保留 AI 的級數（例如 +2），否則用 ±1。
  void setHealthGroup(int sign) {
    final ai = _item.aiHealth;
    final HealthLevel level;
    if (sign == 0) {
      level = HealthLevel.okay;
    } else if (ai != null && ai.score.sign == sign) {
      level = ai;
    } else {
      level = sign > 0 ? HealthLevel.healthy : HealthLevel.unhealthy;
    }
    _set(_item.copyWith(health: level));
  }

  /// 存檔用的結果：名稱去空白，有改過就標記 editedByUser。
  FoodItem result() {
    final changed = original == null || _item != original;
    return _item.copyWith(
      name: _item.name.trim(),
      editedByUser: _item.editedByUser || changed,
    );
  }

  void _set(FoodItem next) {
    _item = next;
    notifyListeners();
  }
}
