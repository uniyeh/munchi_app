import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app.dart';
import '../../../state/feed_controller.dart';
import '../../l10n/strings.dart';
import '../../theme/munchi_theme.dart';
import '../../widgets/ink_widgets.dart';
import '../../widgets/panel_frame.dart';
import 'feed_edit_panel.dart';
import 'feed_popups.dart';
import 'feed_result_panel.dart';

/// 打開「記一餐」流程。蓋一層半透明遮罩，擋住下層的點擊。
/// 每次打開建立新的 [FeedController]，關閉時自動丟棄。
/// [eatenAt] 不給就是現在；從紀錄頁補記過去的某一天時帶入那一天。
Future<void> showFeedFlow(BuildContext context, {DateTime? eatenAt}) {
  final deps = context.read<AppDependencies>();
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: MunchiColors.scrim,
    barrierLabel: 'Feed',
    transitionDuration: const Duration(milliseconds: 200),
    transitionBuilder: (context, a, _, child) => FadeTransition(opacity: a, child: child),
    pageBuilder: (dialogContext, _, _) => ChangeNotifierProvider(
      create: (_) => FeedController(
        vlm: deps.vlm,
        picker: deps.photoPicker,
        meals: deps.meals,
        language: () => deps.settings.language,
        onMealSaved: deps.character.onMealLogged,
        timeout: deps.config.analyzeTimeout,
        eatenAt: eatenAt,
      ),
      child: const _FeedFlowView(),
    ),
  );
}

/// 關閉流程：先取消進行中的分析，再關掉視窗（草稿直接丟棄）。
void closeFeedFlow(BuildContext context) {
  context.read<FeedController>().cancelAnalysis();
  Navigator.of(context).pop();
}

class _FeedFlowView extends StatelessWidget {
  const _FeedFlowView();

  @override
  Widget build(BuildContext context) {
    final step = context.select<FeedController, FeedStep>((c) => c.step);
    final isPanel = step == FeedStep.result || step == FeedStep.edit;

    final Widget content = switch (step) {
      FeedStep.choose => const ChooseCard(),
      FeedStep.typeText => const TypeTextCard(),
      FeedStep.analyzing => const AnalyzingCard(),
      FeedStep.success => const SuccessCard(),
      FeedStep.failed => const FailedCard(),
      FeedStep.result => const FeedResultPanel(),
      FeedStep.edit => const FeedEditPanel(),
    };

    return Material(
      type: MaterialType.transparency,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOutBack,
        transitionBuilder: (child, a) => FadeTransition(
          opacity: a,
          child: ScaleTransition(scale: Tween(begin: 0.94, end: 1.0).animate(a), child: child),
        ),
        child: KeyedSubtree(
          key: ValueKey(step),
          child: isPanel ? PanelFrame(child: content) : PopupFrame(child: content),
        ),
      ),
    );
  }
}

/// 四個小彈出框共用的框：位置、大小一致，小人頭從上方探出來。
class PopupFrame extends StatelessWidget {
  const PopupFrame({super.key, required this.child});

  /// 設計稿：卡片高 420，距螢幕頂 168（含狀態列）。
  static const cardHeight = 420.0;
  static const headHeight = 77.0;
  static const designTop = 168.0;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final screenH = mq.size.height;
    final keyboard = mq.viewInsets.bottom;
    // 鍵盤打開時往上推，避免擋住輸入框。
    final maxTop = screenH - keyboard - cardHeight - headHeight - 16;
    final top = math.max(mq.padding.top + 8, math.min(designTop, maxTop));

    return Stack(
      children: [
        AnimatedPositioned(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          left: 24,
          right: 24,
          top: top,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const MunchiHead(width: 124),
              Transform.translate(
                offset: const Offset(0, -3),
                child: Container(
                  constraints: const BoxConstraints(minHeight: cardHeight),
                  width: double.infinity,
                  decoration: InkStyle.box(radius: 26, shadow: 5),
                  child: Stack(
                    fit: StackFit.passthrough,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
                        child: Align(child: child),
                      ),
                      Positioned(
                        top: 12,
                        right: 12,
                        child: PopupCloseButton(
                          label: AppStrings.of(context).close,
                          onPressed: () => closeFeedFlow(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 彈出框右上角的 ✕。
class PopupCloseButton extends StatelessWidget {
  const PopupCloseButton({super.key, required this.onPressed, required this.label});

  final VoidCallback onPressed;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onPressed,
          child: const SizedBox.square(
            dimension: 44,
            child: Icon(Icons.close_rounded, size: 22, color: MunchiColors.ink),
          ),
        ),
      );
}
