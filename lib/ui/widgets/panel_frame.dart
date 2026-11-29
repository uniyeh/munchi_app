import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/munchi_theme.dart';

/// 全螢幕遮罩上的大面板（結果頁、編輯食物）。距上下左右留白與設計稿一致，鍵盤打開時自動縮短。
class PanelFrame extends StatelessWidget {
  const PanelFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return Stack(
      children: [
        Positioned(
          left: 18,
          right: 18,
          top: mq.padding.top + 16,
          bottom: math.max(24.0, mq.padding.bottom) + mq.viewInsets.bottom,
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
            decoration: InkStyle.box(color: MunchiColors.background, radius: 28, shadow: 5),
            child: child,
          ),
        ),
      ],
    );
  }
}

