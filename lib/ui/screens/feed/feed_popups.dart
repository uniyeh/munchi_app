import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/device/photo_picker.dart';
import '../../../domain/models/food_item.dart';
import '../../../state/feed_controller.dart';
import '../../l10n/strings.dart';
import '../../theme/munchi_theme.dart';
import '../../widgets/dashed.dart';
import '../../widgets/ink_widgets.dart';
import 'feed_flow.dart';

/// 四個小彈出框的內容：選擇輸入、打字、分析中、成功、失敗。
/// 外框（大小、位置、✕、小人頭）由 [PopupFrame] 統一處理。

const _gap = SizedBox(height: 14);

class ChooseCard extends StatelessWidget {
  const ChooseCard({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final c = context.read<FeedController>();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const IconBadge(icon: Icons.restaurant_rounded, color: MunchiColors.button),
        _gap,
        Text(s.feedTitle, style: MunchiText.h1),
        const SizedBox(height: 18),
        PrimaryButton(
          label: s.takePhoto,
          icon: Icons.photo_camera_outlined,
          onPressed: () => c.pickPhoto(PhotoSource.camera),
        ),
        const SizedBox(height: 12),
        PrimaryButton(
          label: s.uploadAlbum,
          icon: Icons.photo_library_outlined,
          color: MunchiColors.card,
          onPressed: () => c.pickPhoto(PhotoSource.album),
        ),
        _gap,
        Row(
          children: [
            const Expanded(child: DashedLine(color: MunchiColors.dashed)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(s.or, style: MunchiText.of(12, color: MunchiColors.muted)),
            ),
            const Expanded(child: DashedLine(color: MunchiColors.dashed)),
          ],
        ),
        const SizedBox(height: 4),
        TextLink(label: s.typeWhatYouAte, icon: Icons.edit_outlined, onPressed: c.openTextInput),
      ],
    );
  }
}

/// 打字輸入（設計稿沒有這頁，沿用彈出框樣式）。
class TypeTextCard extends StatefulWidget {
  const TypeTextCard({super.key});

  @override
  State<TypeTextCard> createState() => _TypeTextCardState();
}

class _TypeTextCardState extends State<TypeTextCard> {
  late final TextEditingController _text =
      TextEditingController(text: context.read<FeedController>().text ?? '');

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final c = context.read<FeedController>();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const IconBadge(icon: Icons.edit_outlined, color: MunchiColors.button),
        _gap,
        Text(s.typeTitle, style: MunchiText.h1),
        _gap,
        Container(
          height: 110,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: InkStyle.box(color: MunchiColors.background, radius: 16),
          child: TextField(
            controller: _text,
            autofocus: true,
            maxLines: null,
            expands: true,
            textInputAction: TextInputAction.done,
            onSubmitted: c.submitText,
            onChanged: (_) => setState(() {}),
            style: MunchiText.of(16, weight: FontWeight.w600),
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: s.typeHint,
              hintStyle: MunchiText.of(15, weight: FontWeight.w500, color: MunchiColors.faint),
            ),
          ),
        ),
        const SizedBox(height: 16),
        PrimaryButton(
          label: s.analyze,
          icon: Icons.auto_awesome_rounded,
          onPressed: _text.text.trim().isEmpty ? null : () => c.submitText(_text.text),
        ),
        const SizedBox(height: 4),
        TextLink(label: s.back, color: MunchiColors.muted, fontSize: 14, onPressed: c.backToChoose),
      ],
    );
  }
}

class AnalyzingCard extends StatelessWidget {
  const AnalyzingCard({super.key});

  static const _segments = 10;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final progress = context.select<FeedController, double>((c) => c.progress);
    final filled = (progress * _segments).floor();
    final pct = (progress * 100).round();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const IconBadge(icon: Icons.restaurant_rounded, color: MunchiColors.button),
        _gap,
        Text(s.analyzing, style: MunchiText.h1),
        _gap,
        Semantics(
          label: s.analyzing,
          value: '$pct%',
          child: Container(
            height: 26,
            padding: const EdgeInsets.all(3),
            decoration: InkStyle.box(radius: 10),
            child: Row(
              children: [
                for (var i = 0; i < _segments; i++) ...[
                  if (i > 0) const SizedBox(width: 3),
                  Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      decoration: BoxDecoration(
                        color: i < filled ? MunchiColors.ink : Colors.transparent,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(s.analyzingStatus(progress), style: MunchiText.of(12, color: MunchiColors.muted)),
            Text('$pct%', style: MunchiText.of(12, color: MunchiColors.muted)),
          ],
        ),
        _gap,
        TextLink(
          label: s.cancel,
          color: MunchiColors.muted,
          fontSize: 14,
          onPressed: () => closeFeedFlow(context),
        ),
      ],
    );
  }
}

class SuccessCard extends StatelessWidget {
  const SuccessCard({super.key});

  static const _maxChips = 4;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final c = context.watch<FeedController>();
    final items = c.items;
    final shown = items.take(_maxChips).toList();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconBadge(
          icon: Icons.check_rounded,
          color: MunchiColors.health(HealthLevel.veryHealthy),
        ),
        _gap,
        Text(s.foundFoods(items.length), style: MunchiText.h1, textAlign: TextAlign.center),
        _gap,
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in shown)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: InkStyle.box(color: MunchiColors.healthTint(item.health), radius: 999),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    HealthDot(item.health, size: 12),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(item.name,
                          style: MunchiText.of(13), overflow: TextOverflow.ellipsis),
                    ),
                  ],
                ),
              ),
            if (items.length > _maxChips)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: InkStyle.box(radius: 999),
                child: Text('+${items.length - _maxChips}', style: MunchiText.of(13)),
              ),
          ],
        ),
        _gap,
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(s.about, style: MunchiText.of(14, color: MunchiColors.muted)),
            const SizedBox(width: 6),
            Text(fmtThousands(c.totalKcal), style: MunchiText.of(30)),
            const SizedBox(width: 6),
            Text(s.kcal, style: MunchiText.of(15, color: MunchiColors.muted)),
          ],
        ),
        _gap,
        PrimaryButton(label: s.seeResults, onPressed: c.showResult),
      ],
    );
  }
}

class FailedCard extends StatelessWidget {
  const FailedCard({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final c = context.watch<FeedController>();
    final reasons = s.failReasons(c.inputType, c.failure);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconBadge(
          icon: Icons.question_mark_rounded,
          color: MunchiColors.healthTint(HealthLevel.junk),
        ),
        _gap,
        Text(s.failTitle, style: MunchiText.h1, textAlign: TextAlign.center),
        const SizedBox(height: 4),
        Text(s.failSubtitle,
            style: MunchiText.of(14, weight: FontWeight.w400, color: MunchiColors.muted),
            textAlign: TextAlign.center),
        _gap,
        DashedBox(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, r) in reasons.indexed) ...[
                if (i > 0) const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: MunchiColors.health(HealthLevel.junk),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(r, style: MunchiText.of(14, weight: FontWeight.w600))),
                  ],
                ),
              ],
            ],
          ),
        ),
        _gap,
        if (c.canReanalyze) ...[
          PrimaryButton(label: s.tryAgain, onPressed: c.reanalyze),
          const SizedBox(height: 12),
        ],
        PrimaryButton(
          label: s.typeInstead,
          icon: Icons.edit_outlined,
          color: MunchiColors.card,
          onPressed: c.typeInstead,
        ),
      ],
    );
  }
}
