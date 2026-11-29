import 'package:flutter/material.dart';

import '../../domain/models/food_item.dart';
import '../theme/munchi_theme.dart';

/// 可按的黑框按鈕：按下時往下沉、陰影消失，像實體按鍵。
class InkButton extends StatefulWidget {
  const InkButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.color = MunchiColors.card,
    this.borderColor = MunchiColors.ink,
    this.radius = 999,
    this.shadow = 4,
    this.width,
    this.height = 54,
    this.semanticLabel,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
  });

  final VoidCallback? onPressed;
  final Widget child;
  final Color color;
  final Color borderColor;
  final double radius;
  final double shadow;
  final double? width;
  final double height;
  final String? semanticLabel;
  final EdgeInsets padding;

  @override
  State<InkButton> createState() => _InkButtonState();
}

class _InkButtonState extends State<InkButton> {
  bool _down = false;

  void _set(bool v) {
    if (widget.onPressed == null || _down == v) return;
    setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final sink = _down ? widget.shadow : 0.0;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: widget.onPressed,
        child: Opacity(
          opacity: enabled ? 1 : 0.45,
          child: Padding(
            padding: EdgeInsets.only(bottom: widget.shadow),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 70),
              transform: Matrix4.translationValues(0, sink, 0),
              width: widget.width,
              height: widget.height,
              padding: widget.padding,
              alignment: Alignment.center,
              decoration: InkStyle.box(
                color: widget.color,
                radius: widget.radius,
                shadow: widget.shadow - sink,
                borderColor: widget.borderColor,
              ),
              child: DefaultTextStyle.merge(
                style: MunchiText.of(17),
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 頂端列的方形圖示按鈕（52×52）。
class SquareIconButton extends StatelessWidget {
  const SquareIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.size = 52,
    this.iconSize = 26,
    this.radius = 16,
    this.borderColor = MunchiColors.ink,
    this.iconColor = MunchiColors.ink,
    this.shadow = 3,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final double size;
  final double iconSize;
  final double radius;
  final Color borderColor;
  final Color iconColor;
  final double shadow;

  @override
  Widget build(BuildContext context) => InkButton(
        onPressed: onPressed,
        semanticLabel: label,
        width: size,
        height: size,
        radius: radius,
        shadow: shadow,
        borderColor: borderColor,
        padding: EdgeInsets.zero,
        child: Icon(icon, size: iconSize, color: iconColor),
      );
}

/// 主要的黃色膠囊按鈕。
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 54,
    this.fontSize = 17,
    this.color = MunchiColors.button,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final double fontSize;
  final Color color;
  final bool busy;

  @override
  Widget build(BuildContext context) => InkButton(
        onPressed: busy ? null : onPressed,
        color: color,
        height: height,
        width: double.infinity,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (busy)
              const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: MunchiColors.ink),
              )
            else if (icon != null)
              Icon(icon, size: fontSize + 5, color: MunchiColors.ink),
            if (busy || icon != null) const SizedBox(width: 10),
            Flexible(
              child: Text(label, style: MunchiText.of(fontSize), overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      );
}

/// 底線文字連結（Cancel、Type what you ate…）。
class TextLink extends StatelessWidget {
  const TextLink({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color = MunchiColors.ink,
    this.fontSize = 15,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color color;
  final double fontSize;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: fontSize + 3, color: color),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: MunchiText.of(fontSize, color: color).copyWith(
                    decoration: TextDecoration.underline,
                    decorationColor: color,
                    decorationThickness: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

/// 白底黑框卡片。
class InkCard extends StatelessWidget {
  const InkCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = MunchiColors.card,
    this.radius = 22,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color color;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: InkStyle.box(color: color, radius: radius),
        child: child,
      );
}

/// 健康色圓點。
class HealthDot extends StatelessWidget {
  const HealthDot(this.level, {super.key, this.size = 16});

  final HealthLevel level;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: MunchiColors.health(level),
          shape: BoxShape.circle,
          border: Border.all(color: MunchiColors.ink, width: 2),
        ),
      );
}

/// 探頭的小人頭（彈出框、設定頁、紀錄詳情）。
class MunchiHead extends StatelessWidget {
  const MunchiHead({super.key, this.width = 124});

  final double width;

  @override
  Widget build(BuildContext context) => Image.asset(
        'assets/images/munchi_head.png',
        width: width,
        height: width * 220 / 355,
        fit: BoxFit.contain,
        semanticLabel: 'Munchi',
      );
}

/// 圓形色塊圖示（彈出框頂端的 64×64 圓）。
class IconBadge extends StatelessWidget {
  const IconBadge({super.key, required this.icon, required this.color, this.size = 64});

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: MunchiColors.ink, width: 2),
          boxShadow: InkStyle.shadow(3),
        ),
        child: Icon(icon, size: size * 0.47, color: MunchiColors.ink),
      );
}

/// 分段選擇器（份量 S/M/L、語言）。
class SegmentedPicker<T> extends StatelessWidget {
  const SegmentedPicker({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    required this.labelOf,
  });

  final List<T> options;
  final T selected;
  final ValueChanged<T> onSelected;
  final String Function(T) labelOf;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(4),
        decoration: InkStyle.box(radius: 16),
        child: Row(
          children: [
            for (final (i, o) in options.indexed) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: Semantics(
                  button: true,
                  selected: o == selected,
                  child: GestureDetector(
                    onTap: () => onSelected(o),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: o == selected ? MunchiColors.button : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: o == selected ? MunchiColors.ink : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: Text(
                        labelOf(o),
                        style: MunchiText.of(15,
                            color: o == selected ? MunchiColors.ink : MunchiColors.muted),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
}

/// 小標（TODAY、DAILY GOAL…）。
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(text, style: MunchiText.label);
}
