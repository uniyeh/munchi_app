import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app.dart';
import '../../../domain/models/food_item.dart';
import '../../../domain/rules/day_rules.dart';
import '../../../state/journal_controller.dart';
import '../../../state/records_controller.dart';
import '../../../state/settings_controller.dart';
import '../../l10n/strings.dart';
import '../../theme/munchi_theme.dart';
import '../../widgets/dashed.dart';
import '../../widgets/ink_widgets.dart';
import '../settings/settings_screen.dart';
import 'month_chart.dart';
import 'record_detail_sheet.dart';

/// 紀錄頁：月份切換、每日熱量折線圖、健康色月曆。
class RecordsScreen extends StatelessWidget {
  const RecordsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) => RecordsController(
        context.read<JournalController>(),
        context.read<AppDependencies>().meals,
      ),
      child: const _RecordsView(),
    );
  }
}

class _RecordsView extends StatelessWidget {
  const _RecordsView();

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final c = context.watch<RecordsController>();
    final goal = context.select<SettingsController, int>((x) => x.dailyGoal);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    SquareIconButton(
                      icon: Icons.home_outlined,
                      label: s.back,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    Text(s.records, style: MunchiText.h1),
                    SquareIconButton(
                      icon: Icons.settings_outlined,
                      label: s.settings,
                      onPressed: () => Navigator.of(
                        context,
                      ).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: InkStyle.box(radius: 999),
                child: Row(
                  children: [
                    _ArrowButton(
                      icon: Icons.chevron_left_rounded,
                      label: s.prevMonth,
                      onPressed: c.previousMonth,
                    ),
                    Expanded(
                      child: Text(
                        s.monthTitle(c.month),
                        textAlign: TextAlign.center,
                        style: MunchiText.of(18),
                      ),
                    ),
                    _ArrowButton(
                      icon: Icons.chevron_right_rounded,
                      label: s.nextMonth,
                      onPressed: c.canGoNext ? c.nextMonth : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              InkCard(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
                child: Column(
                  children: [
                    AspectRatio(
                      aspectRatio: 318 / 150,
                      child: MonthChart(
                        days: c.days,
                        goal: goal,
                        goalLabel: s.goal,
                        today: c.today,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _HealthLegend(healthy: s.scaleHealthy, junk: s.scaleJunk),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const _Calendar(),
            ],
          ),
        ),
      ),
    );
  }
}

class _ArrowButton extends StatelessWidget {
  const _ArrowButton({required this.icon, required this.label, required this.onPressed});

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    enabled: onPressed != null,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onPressed,
      child: SizedBox.square(
        dimension: 44,
        child: Icon(
          icon,
          size: 26,
          color: onPressed == null ? MunchiColors.faint : MunchiColors.ink,
        ),
      ),
    ),
  );
}

class _HealthLegend extends StatelessWidget {
  const _HealthLegend({required this.healthy, required this.junk});

  final String healthy;
  final String junk;

  @override
  Widget build(BuildContext context) {
    final style = MunchiText.of(11, color: MunchiColors.muted);
    return Row(
      children: [
        Text(healthy, style: style),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            height: 14,
            clipBehavior: Clip.antiAlias,
            decoration: InkStyle.box(radius: 999),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: Row(
                children: [
                  for (final (i, h) in HealthLevel.values.indexed)
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: MunchiColors.health(h),
                          border: i == 0 ? null : const Border(left: InkStyle.border),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(junk, style: style),
      ],
    );
  }
}

class _Calendar extends StatelessWidget {
  const _Calendar();

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final c = context.watch<RecordsController>();
    final leading = c.month.weekday - 1; // 週一開始

    return InkCard(
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 16),
      child: GridView.count(
        crossAxisCount: 7,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 8,
        childAspectRatio: 1.05,
        children: [
          for (final w in s.weekdayLetters)
            Center(
              child: Text(w, style: MunchiText.of(12, color: MunchiColors.muted)),
            ),
          for (var i = 0; i < leading; i++) const SizedBox.shrink(),
          for (final day in c.days)
            _DayCell(day: day, isToday: day.day == c.today, isFuture: c.isFuture(day.day)),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({required this.day, required this.isToday, required this.isFuture});

  final DaySummary day;
  final bool isToday;
  final bool isFuture;

  @override
  Widget build(BuildContext context) {
    final label = Text(
      '${day.day.day}',
      style: MunchiText.of(
        14,
        color: isFuture
            ? MunchiColors.faint
            : day.isEmpty
            ? MunchiColors.muted
            : MunchiColors.ink,
      ),
    );

    Widget circle;
    if (isFuture) {
      circle = SizedBox.square(dimension: 40, child: Center(child: label));
    } else if (day.isEmpty) {
      circle = SizedBox.square(
        dimension: 40,
        child: DashedBox(radius: 20, child: Center(child: label)),
      );
    } else {
      circle = Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: MunchiColors.health(day.health),
          shape: BoxShape.circle,
          border: Border.all(color: MunchiColors.ink, width: 2),
        ),
        child: label,
      );
    }

    if (isToday) {
      circle = Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: MunchiColors.ink, width: 2),
        ),
        child: circle,
      );
    }

    return Center(
      child: Semantics(
        button: !isFuture,
        excludeSemantics: true,
        label: '${day.day.month}/${day.day.day}',
        child: GestureDetector(
          onTap: isFuture ? null : () => showRecordDetail(context, day.day),
          child: FittedBox(child: circle),
        ),
      ),
    );
  }
}
