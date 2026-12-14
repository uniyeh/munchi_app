import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/food_item.dart';
import '../../../domain/models/meal.dart';
import '../../../state/feed_controller.dart';
import '../../l10n/strings.dart';
import '../../theme/munchi_theme.dart';
import '../../widgets/dashed.dart';
import '../../widgets/ink_widgets.dart';
import '../../widgets/meal_time_picker.dart';
import 'feed_flow.dart';

/// 結果確認：照片、食物清單（點了可編輯）、總熱量、Feed!
class FeedResultPanel extends StatelessWidget {
  const FeedResultPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final c = context.watch<FeedController>();
    final items = c.items;
    final usedAi = items.any((i) => i.aiHealth != null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.mealSlot(MealSlot.at(c.eatenAt)), style: MunchiText.title),
                  _MealTimeButton(controller: c),
                ],
              ),
            ),
            PopupCloseButton(label: s.close, onPressed: () => closeFeedFlow(context)),
          ],
        ),
        const SizedBox(height: 12),
        _SourcePreview(aiCount: usedAi ? items.where((i) => i.aiHealth != null).length : null),
        const SizedBox(height: 22),
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              for (final (i, item) in items.indexed) ...[
                _FoodRow(item: item, onTap: () => c.editItem(i)),
                const SizedBox(height: 10),
              ],
              _AddFoodButton(label: s.addFood, onTap: c.addItem),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const DashedLine(),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(s.total, style: MunchiText.of(16)),
            const Spacer(),
            Text(fmtThousands(c.totalKcal), style: MunchiText.of(26)),
            Text(' ${s.kcal}', style: MunchiText.of(14, color: MunchiColors.muted)),
          ],
        ),
        const SizedBox(height: 12),
        PrimaryButton(
          label: s.feedNow,
          height: 58,
          fontSize: 22,
          busy: c.isSaving,
          onPressed: c.canFeed
              ? () async {
                  final nav = Navigator.of(context);
                  final messenger = ScaffoldMessenger.of(context);
                  final backfill = c.isBackfill;
                  final meal = await c.feed();
                  if (meal == null) return;
                  nav.pop();
                  if (backfill) {
                    messenger.showSnackBar(SnackBar(content: Text(s.backfilledTo(meal.eatenAt))));
                  }
                }
              : null,
        ),
        Center(
          child: TextLink(
            label: s.cancel,
            color: MunchiColors.muted,
            fontSize: 14,
            onPressed: () => closeFeedFlow(context),
          ),
        ),
      ],
    );
  }
}

/// 用餐時間：點了可以改日期與時間（補記過去的餐）。
class _MealTimeButton extends StatelessWidget {
  const _MealTimeButton({required this.controller});

  final FeedController controller;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final c = controller;
    return Semantics(
      button: true,
      label: s.changeTime,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () async {
          final t = await showMealTimePicker(context, initial: c.eatenAt, now: DateTime.now());
          if (t != null) c.setEatenAt(t);
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(s.mealTimeLine(c.eatenAt, isToday: !c.isBackfill), style: MunchiText.small),
                const SizedBox(width: 4),
                const Icon(Icons.edit_outlined, size: 14, color: MunchiColors.muted),
              ],
            ),
            if (c.isBackfill)
              Text(
                s.backfillNote,
                style: MunchiText.of(11, weight: FontWeight.w600, color: MunchiColors.flame),
              ),
          ],
        ),
      ),
    );
  }
}

/// 照片（或打字內容）預覽，左上角「AI 找到 N 樣」。
class _SourcePreview extends StatelessWidget {
  const _SourcePreview({required this.aiCount});

  final int? aiCount;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final c = context.read<FeedController>();
    final Widget inner;
    if (c.photo != null) {
      inner = Image.memory(c.photo!, fit: BoxFit.cover, width: double.infinity, height: double.infinity);
    } else if (c.text != null) {
      inner = Padding(
        padding: const EdgeInsets.fromLTRB(16, 36, 16, 12),
        child: Align(
          alignment: Alignment.topLeft,
          child: Text(
            '“${c.text}”',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: MunchiText.of(15, weight: FontWeight.w600, color: Colors.white),
          ),
        ),
      );
    } else {
      inner = const Center(child: Icon(Icons.restaurant_rounded, size: 40, color: Colors.white54));
    }

    return Container(
      height: 120,
      clipBehavior: Clip.antiAlias,
      decoration: InkStyle.box(color: MunchiColors.photoBg, radius: 18),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 內圓角 = 外圓角 18 − 框線 2，照片角才不會蓋到框線。
          ClipRRect(borderRadius: BorderRadius.circular(16), child: inner),
          if (aiCount != null)
            Positioned(
              left: 10,
              top: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: InkStyle.box(color: MunchiColors.aiBadge, radius: 999),
                child: Text(s.aiFound(aiCount!), style: MunchiText.of(12)),
              ),
            ),
        ],
      ),
    );
  }
}

class _FoodRow extends StatelessWidget {
  const _FoodRow({required this.item, required this.onTap});

  final FoodItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Semantics(
      button: true,
      label: item.name,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: InkStyle.box(color: MunchiColors.healthTint(item.health), radius: 16),
          child: Row(
            children: [
              HealthDot(item.health, size: 14),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.name, style: MunchiText.of(15), overflow: TextOverflow.ellipsis),
                    Text(s.portionLine(item.portion), style: MunchiText.small),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text('${item.kcal}', style: MunchiText.of(16)),
              Text(' ${s.kcal}', style: MunchiText.of(12, color: MunchiColors.muted)),
              const SizedBox(width: 6),
              const Icon(Icons.edit_outlined, size: 18, color: MunchiColors.ink),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddFoodButton extends StatelessWidget {
  const _AddFoodButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: GestureDetector(
          onTap: onTap,
          child: DashedBox(
            color: MunchiColors.ink,
            child: SizedBox(
              height: 48,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('+', style: MunchiText.of(20)),
                  const SizedBox(width: 8),
                  Text(label, style: MunchiText.of(14)),
                ],
              ),
            ),
          ),
        ),
      );
}
