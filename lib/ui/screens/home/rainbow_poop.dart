import 'package:flutter/material.dart';

import '../../theme/munchi_theme.dart';

/// 彩虹便便：三層圓角堆疊，填彩虹條紋，加上豆豆眼和微笑。
class RainbowPoop extends StatelessWidget {
  const RainbowPoop({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(size, size * 0.9), painter: _PoopPainter());
}

class _PoopPainter extends CustomPainter {
  static const _rainbow = [
    Color(0xFFE05A4E),
    Color(0xFFF2994A),
    Color(0xFFF2C94C),
    Color(0xFF8CC152),
    Color(0xFF4A9FD8),
    Color(0xFF8B6FD6),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final shape = Path()
      // 底層
      ..addRRect(RRect.fromLTRBR(0, h * 0.62, w, h, Radius.circular(h * 0.19)))
      // 中層
      ..addRRect(RRect.fromLTRBR(w * 0.12, h * 0.34, w * 0.88, h * 0.7, Radius.circular(h * 0.18)))
      // 頂層＋尖尖
      ..addRRect(RRect.fromLTRBR(w * 0.26, h * 0.1, w * 0.74, h * 0.42, Radius.circular(h * 0.16)))
      ..moveTo(w * 0.42, h * 0.14)
      ..quadraticBezierTo(w * 0.52, -h * 0.04, w * 0.62, h * 0.04)
      ..quadraticBezierTo(w * 0.58, h * 0.12, w * 0.6, h * 0.16)
      ..close();

    final outline = Path.combine(PathOperation.union, shape, Path());

    canvas.save();
    canvas.clipPath(outline);
    final stripe = h / _rainbow.length;
    for (var i = 0; i < _rainbow.length; i++) {
      canvas.drawRect(Rect.fromLTWH(0, i * stripe, w, stripe + 1), Paint()..color = _rainbow[i]);
    }
    canvas.restore();

    canvas.drawPath(
      outline,
      Paint()
        ..color = MunchiColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );

    // 臉
    final eye = Paint()..color = MunchiColors.ink;
    canvas.drawCircle(Offset(w * 0.4, h * 0.52), w * 0.045, eye);
    canvas.drawCircle(Offset(w * 0.6, h * 0.52), w * 0.045, eye);
    canvas.drawArc(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.6), width: w * 0.16, height: h * 0.1),
      0.2,
      2.7,
      false,
      Paint()
        ..color = MunchiColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
