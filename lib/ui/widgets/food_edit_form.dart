import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/models/food_item.dart';
import '../../state/food_item_editor.dart';
import '../l10n/strings.dart';
import '../theme/munchi_theme.dart';
import 'ink_widgets.dart';

/// 編輯一道食物的表單：名稱、份量、熱量、健康程度。
/// 記一餐流程（FeedEditPanel）與紀錄詳情（RecordItemEditor）共用；
/// 按鈕要做什麼由外面傳進來。
class FoodEditForm extends StatefulWidget {
  const FoodEditForm({
    super.key,
    required this.editor,
    required this.onBack,
    required this.onSave,
    this.onDelete,
    this.saving = false,
  });

  final FoodItemEditor editor;
  final VoidCallback onBack;
  final VoidCallback onSave;

  /// null 時不顯示刪除鈕（新增食物時）。
  final VoidCallback? onDelete;
  final bool saving;

  @override
  State<FoodEditForm> createState() => _FoodEditFormState();
}

class _FoodEditFormState extends State<FoodEditForm> {
  FoodItemEditor get _e => widget.editor;
  late final TextEditingController _name = TextEditingController(text: _e.item.name);
  late final TextEditingController _kcal = TextEditingController(text: '${_e.item.kcal}');

  @override
  void dispose() {
    _name.dispose();
    _kcal.dispose();
    super.dispose();
  }

  /// 份量或 ± 改了熱量時，同步到輸入框。
  void _thenSyncKcal(VoidCallback change) {
    change();
    final kcal = _e.item.kcal;
    if (int.tryParse(_kcal.text) != kcal) _kcal.text = '$kcal';
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _e,
        builder: (context, _) => _build(context),
      );

  Widget _build(BuildContext context) {
    final s = AppStrings.of(context);
    final c = _e;
    final item = c.item;

    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: box.maxHeight),
          child: IntrinsicHeight(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    SquareIconButton(
                      icon: Icons.arrow_back_rounded,
                      label: s.back,
                      size: 44,
                      iconSize: 22,
                      radius: 14,
                      onPressed: widget.onBack,
                    ),
                    if (widget.onDelete != null)
                      SquareIconButton(
                        icon: Icons.delete_outline_rounded,
                        label: s.deleteFood,
                        size: 44,
                        iconSize: 22,
                        radius: 14,
                        shadow: 0,
                        borderColor: MunchiColors.danger,
                        iconColor: MunchiColors.danger,
                        onPressed: widget.onDelete,
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                SectionLabel(s.food),
                const SizedBox(height: 8),
                _InkTextField(
                  controller: _name,
                  hint: s.foodHint,
                  autofocus: c.isNew,
                  onChanged: c.setName,
                  style: MunchiText.of(17),
                ),
                const SizedBox(height: 18),
                SectionLabel(s.portion),
                const SizedBox(height: 8),
                SegmentedPicker<Portion>(
                  options: Portion.values,
                  selected: item.portion,
                  labelOf: s.portionName,
                  onSelected: (p) => _thenSyncKcal(() => c.setPortion(p)),
                ),
                const SizedBox(height: 18),
                SectionLabel(s.calories),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _StepButton(label: '−', onPressed: () => _thenSyncKcal(() => c.stepKcal(-10))),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _InkTextField(
                        controller: _kcal,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(4),
                        ],
                        textAlign: TextAlign.center,
                        suffix: s.kcal,
                        style: MunchiText.of(26),
                        onChanged: (v) => c.setKcal(int.tryParse(v) ?? 0),
                      ),
                    ),
                    const SizedBox(width: 10),
                    _StepButton(label: '+', onPressed: () => _thenSyncKcal(() => c.stepKcal(10))),
                  ],
                ),
                const SizedBox(height: 18),
                SectionLabel(s.health),
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (final (i, (sign, label, level)) in [
                      (1, s.healthyGroup, HealthLevel.healthy),
                      (0, s.okayGroup, HealthLevel.okay),
                      (-1, s.unhealthyGroup, HealthLevel.unhealthy),
                    ].indexed) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(
                        child: _HealthPill(
                          label: label,
                          color: MunchiColors.health(level),
                          selected: item.health.score.sign == sign,
                          onTap: () => c.setHealthGroup(sign),
                        ),
                      ),
                    ],
                  ],
                ),
                if (item.aiHealth != null) ...[
                  const SizedBox(height: 8),
                  Text(s.aiSuggested(item.aiHealth!), style: MunchiText.small),
                ],
                const Spacer(),
                const SizedBox(height: 18),
                PrimaryButton(
                  label: s.save,
                  height: 58,
                  fontSize: 20,
                  busy: widget.saving,
                  onPressed: c.canSave ? widget.onSave : null,
                ),
                Center(
                  child: TextLink(
                    label: s.cancel,
                    color: MunchiColors.muted,
                    fontSize: 14,
                    onPressed: widget.onBack,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InkTextField extends StatelessWidget {
  const _InkTextField({
    required this.controller,
    required this.onChanged,
    required this.style,
    this.hint,
    this.suffix,
    this.autofocus = false,
    this.keyboardType,
    this.inputFormatters,
    this.textAlign = TextAlign.start,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final TextStyle style;
  final String? hint;
  final String? suffix;
  final bool autofocus;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) => Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: InkStyle.box(radius: 14),
        child: TextField(
          controller: controller,
          onChanged: onChanged,
          autofocus: autofocus,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          textAlign: textAlign,
          style: style,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            isCollapsed: true,
            border: InputBorder.none,
            hintText: hint,
            hintStyle: style.copyWith(color: MunchiColors.faint),
            suffixText: suffix,
            suffixStyle: MunchiText.of(14, color: MunchiColors.muted),
          ),
        ),
      );
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => InkButton(
        onPressed: onPressed,
        width: 52,
        height: 52,
        radius: 16,
        shadow: 3,
        color: MunchiColors.button,
        padding: EdgeInsets.zero,
        child: Text(label, style: MunchiText.of(26)),
      );
}

class _HealthPill extends StatelessWidget {
  const _HealthPill({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        child: GestureDetector(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: 44,
            margin: EdgeInsets.only(bottom: selected ? 0 : 3),
            alignment: Alignment.center,
            decoration: InkStyle.box(
              color: selected ? color : MunchiColors.card,
              radius: 12,
              shadow: selected ? 3 : 0,
            ),
            child: Text(
              label,
              style: MunchiText.of(15, color: selected ? MunchiColors.ink : MunchiColors.muted),
            ),
          ),
        ),
      );
}
