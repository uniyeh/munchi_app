import '../models/food_item.dart';

class PortionRules {
  const PortionRules._();

  /// 改份量時按比例換算熱量，取整到 10。
  static int rescaleKcal(int kcal, Portion from, Portion to) {
    if (from == to) return kcal;
    final scaled = kcal * to.factor / from.factor;
    return ((scaled / 10).round() * 10).clamp(0, 99990);
  }
}
