import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rive/rive.dart' show Fit, RiveWidget;

import '../../../domain/rules/body_rules.dart';
import '../../../state/character_controller.dart';
import '../../../state/journal_controller.dart';
import '../../l10n/strings.dart';
import '../../theme/munchi_theme.dart';
import 'rainbow_poop.dart';

/// 首頁中間：對話泡泡＋Rive 小人＋反應動畫（被砸／彩虹便便／吃得開心）。
///
/// .riv 有 hit／poop 動畫時，被砸與便便由 Rive 播（CharacterController 觸發），
/// 這裡只負責對話泡泡；舊版 .riv 沒有這些動畫時，才用 Flutter 的 [_ReactionLayer] 畫。
class CharacterStage extends StatefulWidget {
  const CharacterStage({super.key});

  @override
  State<CharacterStage> createState() => _CharacterStageState();
}

class _CharacterStageState extends State<CharacterStage> with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(vsync: this);
  Reaction? _playing;
  int? _handledId;
  Timer? _startTimer;

  static const _durations = {
    Reaction.hit: Duration(milliseconds: 1600),
    Reaction.poop: Duration(milliseconds: 2600),
    Reaction.munch: Duration(milliseconds: 1100),
  };

  late final CharacterController _character = context.read<CharacterController>();

  @override
  void initState() {
    super.initState();
    _character.addListener(_onCharacterChanged);
  }

  void _onCharacterChanged() {
    final event = _character.reaction;
    if (event != null && event.id != _handledId) {
      _handledId = event.id;
      _startTimer?.cancel();
      _startTimer = Timer(CharacterController.startDelay, () => _play(event));
    }
  }

  Future<void> _play(ReactionEvent event) async {
    if (!mounted) return;
    setState(() => _playing = event.reaction);
    _anim.duration = _durations[event.reaction];
    await _anim.forward(from: 0);
    if (!mounted) return;
    setState(() => _playing = null);
    _character.clearReaction(event.id);
  }

  @override
  void dispose() {
    _character.removeListener(_onCharacterChanged);
    _startTimer?.cancel();
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final character = context.watch<CharacterController>();
    final hasMealsToday = context.select<JournalController, bool>((j) => !j.today.isEmpty);

    return AnimatedBuilder(
      animation: _anim,
      builder: (context, _) {
        final t = _anim.value;
        // Rive 負責 hit／poop 時，Flutter 不畫食物、便便，也不晃小人。
        final flutterFx = !character.riveReactions || _playing == Reaction.munch;
        final bubble = _playing != null && (!flutterFx || _bubbleVisible(_playing!, t))
            ? s.reactionLine(_playing!)
            : hasMealsToday
            ? s.bubbleMore
            : s.bubbleEmpty;

        return LayoutBuilder(
          builder: (context, box) {
            // 小人尺寸依 [_crop] 比例；空間不夠時等比縮小。
            final baseHeight = _baseWidth * _crop.height / _crop.width;
            final scale = math.min(1.0, (box.maxHeight - 90) / baseHeight).clamp(0.5, 1.0);
            final w = _baseWidth * scale, h = baseHeight * scale;
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _SpeechBubble(text: bubble),
                const SizedBox(height: 24),
                SizedBox(
                  width: math.max(w, 300),
                  height: h + 6,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.topCenter,
                    children: [
                      Positioned(
                        bottom: 0,
                        child: Container(
                          width: 132 * scale,
                          height: 14,
                          decoration: BoxDecoration(
                            color: MunchiColors.ink.withValues(alpha: 0.12),
                            borderRadius: const BorderRadius.all(Radius.elliptical(66, 7)),
                          ),
                        ),
                      ),
                      Positioned(
                        top: _charDrop * scale,
                        child: Transform(
                          alignment: Alignment.bottomCenter,
                          transform: flutterFx ? _bodyTransform(_playing, t) : Matrix4.identity(),
                          child: SizedBox(width: w, height: h, child: _rive(character)),
                        ),
                      ),
                      if (_playing != null && flutterFx)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: _ReactionLayer(reaction: _playing!, t: t, scale: scale),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _rive(CharacterController c) {
    final rive = c.rive;
    if (rive.error != null) {
      return Center(child: Text('Rive: ${rive.error}', style: MunchiText.small));
    }
    if (!rive.isReady) {
      return const Center(child: CircularProgressIndicator(color: MunchiColors.ink));
    }
    // 以 artboard 裡角色所在的範圍（[_crop]）對齊版面；範圍外不裁掉，
    // 這樣從畫面上方丟進來的食物、旁邊的便便也看得到（artboard 背景須為透明）。
    return LayoutBuilder(
      builder: (context, box) {
        final k = box.maxWidth / _crop.width;
        return IgnorePointer(
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: -_crop.left * k,
                top: -_crop.top * k,
                width: _artboard.width * k,
                height: _artboard.height * k,
                child: RiveWidget(controller: rive.controller!, fit: Fit.fill),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Rive artboard 尺寸（iPhone 14 畫布）。
  static const _artboard = Size(390, 844);

  /// 角色在 artboard 裡的範圍（含手臂、最胖體型，四周留約 10px）。
  /// 改了 .riv 的角色位置就改這裡。
  static const _crop = Rect.fromLTRB(50, 115, 340, 420);

  /// 角色在畫面上的寬度（空間足夠時）。
  static const _baseWidth = 260.0;

  static bool _bubbleVisible(Reaction r, double t) => switch (r) {
    Reaction.hit => t > 0.38,
    Reaction.poop => t > 0.45,
    Reaction.munch => true,
  };

  /// 小人本身的晃動：被砸時左右抖、用力時壓扁、開心時彈一下。
  static Matrix4 _bodyTransform(Reaction? r, double t) {
    final m = Matrix4.identity();
    switch (r) {
      case Reaction.hit:
        final local = _seg(t, 0.4, 0.75);
        if (local > 0 && local < 1) {
          final shake = math.sin(local * math.pi * 6) * 10 * (1 - local);
          final tilt = math.sin(local * math.pi * 6) * 0.06 * (1 - local);
          m
            ..translateByDouble(shake, 0, 0, 1)
            ..rotateZ(tilt);
        }
      case Reaction.poop:
        final strain = _seg(t, 0.05, 0.42);
        if (strain > 0 && strain < 1) {
          final squash = math.sin(strain * math.pi) * 0.08;
          final jitter = math.sin(strain * math.pi * 14) * 2;
          m
            ..translateByDouble(jitter, 0, 0, 1)
            ..scaleByDouble(1 + squash * 0.6, 1 - squash, 1, 1);
        }
      case Reaction.munch:
        final b = math.sin(_seg(t, 0, 0.5) * math.pi) * 0.07;
        m.scaleByDouble(1 + b * 0.5, 1 + b, 1, 1);
      case null:
        break;
    }
    return m;
  }
}

/// 小人往下移多少，讓腳踩在影子上。
const _charDrop = 10.0;

/// 把 t 映射到區間 [a, b] 內的 0…1（區間外夾住）。
double _seg(double t, double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0);

class _ReactionLayer extends StatelessWidget {
  const _ReactionLayer({required this.reaction, required this.t, required this.scale});

  final Reaction reaction;
  final double t;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final cx = box.maxWidth / 2;
        final children = <Widget>[];

        switch (reaction) {
          case Reaction.hit:
            // 漢堡從右上角飛進來，砸在頭上後彈開淡出。
            final fly = Curves.easeIn.transform(_seg(t, 0, 0.4));
            final bounce = _seg(t, 0.4, 0.8);
            final start = Offset(box.maxWidth + 40, -120);
            final hit = Offset(cx + 20 * scale, (40 + _charDrop) * scale);
            var pos = Offset.lerp(start, hit, fly)!;
            var angle = fly * math.pi * 2;
            var opacity = 1.0;
            if (bounce > 0) {
              pos = hit + Offset(bounce * 90, -math.sin(bounce * math.pi) * 60 + bounce * 40);
              angle += bounce * 3;
              opacity = 1 - bounce;
            }
            children.add(
              Positioned(
                left: pos.dx - 28,
                top: pos.dy - 28,
                child: Opacity(
                  opacity: opacity,
                  child: Transform.rotate(
                    angle: angle,
                    child: const Text('🍔', style: TextStyle(fontSize: 48)),
                  ),
                ),
              ),
            );
            // 撞擊星星
            final pow = _seg(t, 0.38, 0.62);
            if (pow > 0 && pow < 1) {
              children.add(
                Positioned(
                  left: hit.dx - 50,
                  top: hit.dy - 50,
                  child: Opacity(
                    opacity: 1 - pow,
                    child: Transform.scale(scale: 0.6 + pow * 0.8, child: const _Burst(size: 100)),
                  ),
                ),
              );
            }

          case Reaction.poop:
            // 用力 → 便便從小人身後掉到地上、彈一下 → 閃亮亮 → 淡出。
            final drop = _seg(t, 0.4, 0.55);
            final pop = Curves.elasticOut.transform(_seg(t, 0.5, 0.75));
            final fade = 1 - _seg(t, 0.88, 1);
            if (drop > 0) {
              final y = box.maxHeight - 70 * scale - (1 - drop) * 40;
              children.add(
                Positioned(
                  left: cx + 70 * scale,
                  top: y,
                  child: Opacity(
                    opacity: fade,
                    child: Transform.scale(
                      scale: 0.3 + 0.7 * (drop < 1 ? drop : pop),
                      alignment: Alignment.bottomCenter,
                      child: RainbowPoop(size: 72 * scale),
                    ),
                  ),
                ),
              );
            }
            final sparkle = _seg(t, 0.55, 0.95);
            if (sparkle > 0) {
              for (var i = 0; i < 4; i++) {
                final a = i * math.pi / 2 + sparkle * 1.2;
                final r = 46 * scale + sparkle * 20;
                children.add(
                  Positioned(
                    left: cx + 106 * scale + math.cos(a) * r - 10,
                    top: box.maxHeight - 40 * scale + math.sin(a) * r * 0.7 - 10,
                    child: Opacity(
                      opacity: fade * (1 - (sparkle - 0.6).clamp(0, 1)),
                      child: const Text('✨', style: TextStyle(fontSize: 20)),
                    ),
                  ),
                );
              }
            }

          case Reaction.munch:
            final hearts = _seg(t, 0.2, 1);
            for (var i = 0; i < 3; i++) {
              final dx = (i - 1) * 50.0;
              children.add(
                Positioned(
                  left: cx + dx - 12,
                  top: 30 - hearts * 60 - i * 8,
                  child: Opacity(
                    opacity: (1 - hearts).clamp(0, 1),
                    child: const Text('💛', style: TextStyle(fontSize: 22)),
                  ),
                ),
              );
            }
        }

        return Stack(clipBehavior: Clip.none, children: children);
      },
    );
  }
}

class _Burst extends StatelessWidget {
  const _Burst({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _BurstPainter());
}

class _BurstPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final path = Path();
    const spikes = 10;
    for (var i = 0; i < spikes * 2; i++) {
      final r = i.isEven ? size.width / 2 : size.width / 4;
      final a = i * math.pi / spikes - math.pi / 2;
      final p = c + Offset(math.cos(a) * r, math.sin(a) * r);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    path.close();
    canvas.drawPath(path, Paint()..color = MunchiColors.button);
    canvas.drawPath(
      path,
      Paint()
        ..color = MunchiColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SpeechBubble extends StatelessWidget {
  const _SpeechBubble({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.bottomCenter,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
          child: Container(
            key: ValueKey(text),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: InkStyle.box(radius: 20),
            child: Text(text, style: MunchiText.of(15, weight: FontWeight.w600)),
          ),
        ),
        // 泡泡的小尾巴
        Positioned(
          bottom: -7,
          child: Transform.rotate(
            angle: math.pi / 4,
            child: Container(
              width: 14,
              height: 14,
              decoration: const BoxDecoration(
                color: MunchiColors.card,
                border: Border(right: InkStyle.border, bottom: InkStyle.border),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
