import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/food_item.dart';
import '../../../state/records_controller.dart';
import '../../../state/settings_controller.dart';
import '../../l10n/strings.dart';
import '../../theme/munchi_theme.dart';
import '../../widgets/dashed.dart';
import '../../widgets/ink_widgets.dart';
import '../feed/feed_flow.dart';
import 'record_item_editor.dart';

/// 打開某一天的詳情（下滑關閉，左右箭頭或左右滑換日）。
Future<void> showRecordDetail(BuildContext context, DateTime day) {
  final records = context.read<RecordsController>();
  // SafeArea 與底部面板都會拿掉上方安全區，直接向 View 量。
  final topInset = MediaQueryData.fromView(View.of(context)).padding.top;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: MunchiColors.scrim,
    builder: (_) => ChangeNotifierProvider.value(
      value: records,
      child: _RecordDetailSheet(initialDay: day, topInset: topInset),
    ),
  );
}

class _RecordDetailSheet extends StatefulWidget {
  const _RecordDetailSheet({required this.initialDay, required this.topInset});

  final DateTime initialDay;

  /// 與螢幕頂端的距離（設計稿：狀態列下方再留 17）。
  final double topInset;

  @override
  State<_RecordDetailSheet> createState() => _RecordDetailSheetState();
}

class _RecordDetailSheetState extends State<_RecordDetailSheet> {
  late DateTime _day = widget.initialDay;

  void _shift(int days) =>
      setState(() => _day = DateTime(_day.year, _day.month, _day.day + days));

  /// 左右滑換日：往左滑看下一天（不能超過今天），往右滑看前一天。
  /// 用放手時的速度判斷，輕輕帶過或上下捲動清單都不會誤觸。
  void _onSwipe(DragEndDetails d, {required bool canNext}) {
    final v = d.primaryVelocity ?? 0;
    if (v > 300) {
      _shift(-1);
    } else if (v < -300 && canNext) {
      _shift(1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final c = context.watch<RecordsController>();
    final goal = context.select<SettingsController, int>((x) => x.dailyGoal);
    final summary = c.dayOf(_day);
    final items = summary.items;
    final mq = MediaQuery.of(context);
    final canNext = _day.isBefore(c.today);

    return Container(
      height: mq.size.height - widget.topInset - 17,
      decoration: const BoxDecoration(
        color: MunchiColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        border: Border(top: InkStyle.border),
      ),
      child: Stack(
        children: [
          GestureDetector(
            behavior: HitTestBehavior.translucent,
            // 讀螢幕軟體用左右箭頭按鈕換日；不排除的話整頁會被併成一個語意節點。
            excludeFromSemantics: true,
            onHorizontalDragEnd: (d) => _onSwipe(d, canNext: canNext),
            child: Padding(
              padding: EdgeInsets.fromLTRB(0, 10, 0, 28 + mq.padding.bottom / 2),
              child: Column(
                children: [
                  Container(
                    width: 48,
                    height: 6,
                    decoration: BoxDecoration(
                      color: MunchiColors.dashed,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(s.swipeToClose, style: MunchiText.of(11, weight: FontWeight.w600, color: MunchiColors.muted)),
                  const SizedBox(height: 14),
                  const MunchiHead(width: 130),
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 58),
                    height: 2,
                    color: MunchiColors.ink,
                  ),
                  const SizedBox(height: 16),
                  Text(s.dayTitle(_day), style: MunchiText.h1),
                  const SizedBox(height: 2),
                  Text(s.mealsLogged(summary.meals.length),
                      style: MunchiText.of(13, weight: FontWeight.w600, color: MunchiColors.muted)),
                  const SizedBox(height: 14),
                  Expanded(
                    child: items.isEmpty
                        ? Center(child: Text(s.noMeals, style: MunchiText.of(14, color: MunchiColors.muted)))
                        : ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 58),
                            itemCount: items.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 12),
                            itemBuilder: (context, i) => _ItemCard(
                              item: items[i],
                              onTap: () => showRecordItemEditor(context, items[i]),
                            ),
                          ),
                  ),
                  Center(
                    child: TextLink(
                      label: s.addMealThisDay,
                      icon: Icons.add_rounded,
                      fontSize: 14,
                      onPressed: () => showFeedFlow(
                        context,
                        // 今天就用現在的時間；過去的某一天先放中午，結果頁可以再改。
                        eatenAt: _day == c.today ? null : DateTime(_day.year, _day.month, _day.day, 12),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 58),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const DashedLine(),
                        const SizedBox(height: 14),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(s.total, style: MunchiText.of(16)),
                            const Spacer(),
                            Text('${fmtThousands(summary.totalKcal)} ${s.kcal}', style: MunchiText.of(26)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        if (!summary.isEmpty)
                          Text(s.goalDiff(summary.totalKcal - goal, goal), style: MunchiText.small),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 8,
            top: 0,
            bottom: 0,
            child: Center(
              child: SquareIconButton(
                icon: Icons.chevron_left_rounded,
                label: s.prevDay,
                size: 44,
                radius: 999,
                onPressed: () => _shift(-1),
              ),
            ),
          ),
          Positioned(
            right: 8,
            top: 0,
            bottom: 0,
            child: Center(
              child: SquareIconButton(
                icon: Icons.chevron_right_rounded,
                label: s.nextDay,
                size: 44,
                radius: 999,
                onPressed: canNext ? () => _shift(1) : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({required this.item, required this.onTap});

  final FoodItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: item.name,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
            decoration: InkStyle.box(color: MunchiColors.healthTint(item.health), radius: 18),
            child: Row(
              children: [
                HealthDot(item.health),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.name, style: MunchiText.of(16), overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 2),
                      Text('${item.kcal} kcal', style: MunchiText.of(14, weight: FontWeight.w500)),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(right: 6),
                  child: Icon(Icons.edit_outlined, size: 18, color: MunchiColors.ink),
                ),
              ],
            ),
          ),
        ),
      );
}
