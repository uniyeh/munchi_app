import 'package:flutter/material.dart';

import '../../domain/models/food_item.dart';

/// 設計稿的顏色。全 App 只從這裡取色。
class MunchiColors {
  const MunchiColors._();

  static const background = Color(0xFFFFF7E8);
  static const ink = Color(0xFF241F1A);
  static const muted = Color(0xFF6F655A);
  static const faint = Color(0xFFCFC4B3);
  static const dashed = Color(0xFFD6CAB6);
  static const grid = Color(0xFFE8DCC6);
  static const card = Colors.white;
  static const button = Color(0xFFF6CF5E);
  static const track = Color(0xFFF1E6D2);
  static const danger = Color(0xFFB3261E);
  static const flame = Color(0xFFF2994A);
  static const photoBg = Color(0xFF2E2A26);
  static const aiBadge = Color(0xFF7CF3B0);
  static const scrim = Color(0x73241F1A); // ink 45%

  /// 健康色尺：+2 … −2
  static Color health(HealthLevel h) => switch (h) {
        HealthLevel.veryHealthy => const Color(0xFF3FA66B),
        HealthLevel.healthy => const Color(0xFF8CC152),
        HealthLevel.okay => const Color(0xFFF2C94C),
        HealthLevel.unhealthy => const Color(0xFFF2994A),
        HealthLevel.junk => const Color(0xFFE05A4E),
      };

  /// 色尺的淡色（卡片底色）
  static Color healthTint(HealthLevel h) => switch (h) {
        HealthLevel.veryHealthy => const Color(0xFFCFEBD9),
        HealthLevel.healthy => const Color(0xFFE3F1CF),
        HealthLevel.okay => const Color(0xFFFCEFC2),
        HealthLevel.unhealthy => const Color(0xFFFCDDC1),
        HealthLevel.junk => const Color(0xFFF8CCC7),
      };
}

/// 2px 黑框＋實心位移陰影，是整套設計的基本造型。
class InkStyle {
  const InkStyle._();

  static const border = BorderSide(color: MunchiColors.ink, width: 2);

  static List<BoxShadow> shadow(double dy) => [
        BoxShadow(color: MunchiColors.ink, offset: Offset(0, dy)),
      ];

  static BoxDecoration box({
    Color color = MunchiColors.card,
    double radius = 22,
    double shadow = 0,
    Color borderColor = MunchiColors.ink,
  }) =>
      BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor, width: 2),
        boxShadow: shadow > 0 ? InkStyle.shadow(shadow) : null,
      );
}

/// 文字樣式。字型 Intel One Mono；中文自動退回系統字。
class MunchiText {
  const MunchiText._();

  static const family = 'IntelOneMono';

  static TextStyle of(double size, {FontWeight weight = FontWeight.w700, Color color = MunchiColors.ink}) =>
      TextStyle(
        fontFamily: family,
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: 1.25,
      );

  static final h1 = of(22);
  static final title = of(20);
  static final body = of(15);
  static final label = of(13, color: MunchiColors.muted).copyWith(letterSpacing: 13 * 0.08);
  static final small = of(12, weight: FontWeight.w600, color: MunchiColors.muted);
}

ThemeData buildMunchiTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: MunchiText.family,
    scaffoldBackgroundColor: MunchiColors.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: MunchiColors.button,
      surface: MunchiColors.background,
    ),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
  );
  return base.copyWith(
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: MunchiColors.ink,
      selectionColor: MunchiColors.button,
      selectionHandleColor: MunchiColors.ink,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: MunchiColors.ink,
      contentTextStyle: MunchiText.of(14, color: Colors.white),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
