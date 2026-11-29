import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/food_item.dart';
import '../../../state/journal_controller.dart';
import '../../../state/settings_controller.dart';
import '../../l10n/strings.dart';
import '../../theme/munchi_theme.dart';
import '../../widgets/ink_widgets.dart';
import '../feed/feed_flow.dart';
import '../records/records_screen.dart';
import '../settings/settings_screen.dart';
import 'character_stage.dart';

/// 首頁：小人、今日熱量、Feed 按鈕。
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SquareIconButton(
                    icon: Icons.format_list_bulleted_rounded,
                    label: s.records,
                    onPressed: () => Navigator.of(
                      context,
                    ).push(MaterialPageRoute(builder: (_) => const RecordsScreen())),
                  ),
                  const _StreakChip(),
                  SquareIconButton(
                    icon: Icons.settings_outlined,
                    label: s.settings,
                    onPressed: () => Navigator.of(
                      context,
                    ).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
                  ),
                ],
              ),
              const Expanded(child: CharacterStage()),
              const _TodayCard(),
              const SizedBox(height: 22),
              InkButton(
                onPressed: () => showFeedFlow(context),
                color: MunchiColors.button,
                height: 68,
                shadow: 5,
                width: double.infinity,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.photo_camera_outlined, size: 30, color: MunchiColors.ink),
                    const SizedBox(width: 12),
                    Text(s.feed, style: MunchiText.of(28)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StreakChip extends StatelessWidget {
  const _StreakChip();

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final streak = context.select<JournalController, int>((j) => j.streak);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: InkStyle.box(radius: 999),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.local_fire_department_rounded,
            size: 20,
            color: streak > 0 ? MunchiColors.flame : MunchiColors.faint,
          ),
          const SizedBox(width: 6),
          Text(s.streak(streak), style: MunchiText.of(14)),
        ],
      ),
    );
  }
}

/// 今日熱量卡：數字、剩餘、熱量條（顏色依今天的健康程度）。
class _TodayCard extends StatelessWidget {
  const _TodayCard();

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final goal = context.select<SettingsController, int>((c) => c.dailyGoal);
    final today = context.watch<JournalController>().today;
    final kcal = today.totalKcal;
    final left = goal - kcal;
    final ratio = goal <= 0 ? 0.0 : (kcal / goal).clamp(0.0, 1.0);
    final barColor = today.isEmpty
        ? MunchiColors.health(HealthLevel.healthy)
        : MunchiColors.health(today.health);

    return InkCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SectionLabel(s.today),
              Text(
                left >= 0 ? s.kcalLeft(left) : s.kcalOver(-left),
                style: MunchiText.of(13, weight: FontWeight.w600, color: MunchiColors.muted),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(fmtThousands(kcal), style: MunchiText.of(32)),
              const SizedBox(width: 6),
              Text(
                '/ ${fmtThousands(goal)} kcal',
                style: MunchiText.of(16, weight: FontWeight.w600, color: MunchiColors.muted),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Semantics(
            label: '${fmtThousands(kcal)} / ${fmtThousands(goal)} kcal',
            child: Container(
              height: 18,
              clipBehavior: Clip.antiAlias,
              decoration: InkStyle.box(color: MunchiColors.track, radius: 999),
              // 外框有圓角，裡面的填色也要裁成同樣的圓角，否則直角會蓋到框線。
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: ratio),
                    duration: const Duration(milliseconds: 600),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => FractionallySizedBox(
                      widthFactor: v,
                      child: Container(
                        decoration: BoxDecoration(
                          color: barColor,
                          borderRadius: const BorderRadius.horizontal(right: Radius.circular(999)),
                          border: v > 0 && v < 1 ? const Border(right: InkStyle.border) : null,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
