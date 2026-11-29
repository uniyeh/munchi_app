import 'package:flutter/material.dart';

import '../../../domain/rules/day_rules.dart';
import '../../theme/munchi_theme.dart';

/// 每日熱量折線圖：沒記錄的日子斷開，點的顏色是當天的健康程度，虛線是目標。
/// 以設計稿 318×150 為座標系繪製，再等比縮放。
class MonthChart extends StatelessWidget {
  const MonthChart({
    super.key,
    required this.days,
    required this.goal,
    required this.goalLabel,
    required this.today,
  });

  final List<DaySummary> days;
  final int goal;
  final String goalLabel;
  final DateTime today;

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Daily calories chart',
        child: CustomPaint(
          painter: _ChartPainter(days, goal, goalLabel),
          size: Size.infinite,
        ),
      );
}

class _ChartPainter extends CustomPainter {
  _ChartPainter(this.days, this.goal, this.goalLabel);

  final List<DaySummary> days;
  final int goal;
  final String goalLabel;

  static const _w = 318.0, _h = 150.0;
  static const _left = 40.0, _right = 310.0;
  static const _goalY = 67.0;

  /// 每 600 kcal 42.8 px（設計稿的刻度）。
  static const _pxPerKcal = 42.8 / 600;

  double _y(int kcal) => (_goalY - (kcal - goal) * _pxPerKcal).clamp(8.0, 124.0);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / _w, size.height / _h);

    final grid = Paint()
      ..color = MunchiColors.grid
      ..strokeWidth = 1;
    for (final k in [goal - 600, goal, goal + 600]) {
      final y = _y(k);
      canvas.drawLine(Offset(_left, y), Offset(_right, y), grid);
      _text(canvas, _k(k), Offset(34, y), align: TextAlign.right);
    }

    // 目標虛線
    final dash = Paint()
      ..color = MunchiColors.ink
      ..strokeWidth = 1.5;
    for (var x = _left; x < _right; x += 8) {
      canvas.drawLine(Offset(x, _goalY), Offset(x + 4, _goalY), dash);
    }
    _text(canvas, goalLabel, const Offset(_right, _goalY - 9), align: TextAlign.right, bold: true);

    final n = days.length;
    final step = (_right - _left) / (n - 1);
    Offset pos(int i) => Offset(_left + i * step, _y(days[i].totalKcal));

    // 折線：連續有紀錄的日子連起來
    final line = Paint()
      ..color = MunchiColors.ink
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    Path? path;
    for (var i = 0; i < n; i++) {
      if (days[i].isEmpty) {
        if (path != null) canvas.drawPath(path, line);
        path = null;
        continue;
      }
      final p = pos(i);
      if (path == null) {
        path = Path()..moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    if (path != null) canvas.drawPath(path, line);

    // 點
    final stroke = Paint()
      ..color = MunchiColors.ink
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < n; i++) {
      if (days[i].isEmpty) continue;
      final p = pos(i);
      canvas.drawCircle(p, 5, Paint()..color = MunchiColors.health(days[i].health));
      canvas.drawCircle(p, 5, stroke);
    }

    // X 軸日期：1、8、15、22、29 號
    for (var d = 1; d <= n; d += 7) {
      final day = days[d - 1].day;
      _text(canvas, '${day.month}/${day.day}', Offset(_left + (d - 1) * step, 142),
          align: TextAlign.center);
    }

    canvas.restore();
  }

  static String _k(int kcal) {
    final v = kcal / 1000;
    return v == v.roundToDouble() ? '${v.round()}k' : '${v.toStringAsFixed(1)}k';
  }

  void _text(Canvas canvas, String s, Offset anchor, {TextAlign align = TextAlign.left, bool bold = false}) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: MunchiText.of(10,
            weight: bold ? FontWeight.w700 : FontWeight.w400,
            color: bold ? MunchiColors.ink : MunchiColors.muted),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final dx = switch (align) {
      TextAlign.right => anchor.dx - tp.width,
      TextAlign.center => anchor.dx - tp.width / 2,
      _ => anchor.dx,
    };
    tp.paint(canvas, Offset(dx, anchor.dy - tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _ChartPainter old) =>
      old.days != days || old.goal != goal || old.goalLabel != goalLabel;
}
