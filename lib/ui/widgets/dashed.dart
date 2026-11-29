import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/munchi_theme.dart';

/// 虛線圓角框。
class DashedBox extends StatelessWidget {
  const DashedBox({
    super.key,
    required this.child,
    this.color = MunchiColors.dashed,
    this.radius = 16,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final Color color;
  final double radius;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _DashedRRectPainter(color, radius),
        child: Padding(padding: padding, child: child),
      );
}

/// 水平虛線。
class DashedLine extends StatelessWidget {
  const DashedLine({super.key, this.color = MunchiColors.ink});

  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 2,
        width: double.infinity,
        child: CustomPaint(painter: _DashedLinePainter(color)),
      );
}

const _dash = 6.0;
const _gap = 4.0;

class _DashedRRectPainter extends CustomPainter {
  _DashedRRectPainter(this.color, this.radius);

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    ).deflate(1);
    final path = Path()..addRRect(rect);
    canvas.drawPath(_dashPath(path), _paint(color));
  }

  @override
  bool shouldRepaint(covariant _DashedRRectPainter old) =>
      old.color != color || old.radius != radius;
}

class _DashedLinePainter extends CustomPainter {
  _DashedLinePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, size.height / 2)
      ..lineTo(size.width, size.height / 2);
    canvas.drawPath(_dashPath(path), _paint(color));
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter old) => old.color != color;
}

Paint _paint(Color c) => Paint()
  ..color = c
  ..strokeWidth = 2
  ..style = PaintingStyle.stroke;

Path _dashPath(Path source) {
  final out = Path();
  for (final PathMetric m in source.computeMetrics()) {
    var d = 0.0;
    while (d < m.length) {
      out.addPath(m.extractPath(d, d + _dash), Offset.zero);
      d += _dash + _gap;
    }
  }
  return out;
}
