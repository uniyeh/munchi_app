import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../state/settings_controller.dart';
import '../../l10n/strings.dart';
import '../../theme/munchi_theme.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/ink_widgets.dart';
import '../debug/rive_test_page.dart';

/// 設定頁：每日目標、語言、匯出／清除資料。
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final c = context.watch<SettingsController>();

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    SquareIconButton(
                      icon: Icons.arrow_back_rounded,
                      label: s.back,
                      onPressed: () {
                        // 離開設定頁時收起提示，避免蓋住首頁的 Feed 按鈕。
                        ScaffoldMessenger.of(context).hideCurrentSnackBar();
                        Navigator.of(context).pop();
                      },
                    ),
                    Text(s.settings, style: MunchiText.h1),
                    const SizedBox(width: 52),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // 小人從第一張卡片後面探頭
              Center(child: Transform.translate(offset: const Offset(0, 0), child: const MunchiHead(width: 104))),
              Transform.translate(
                offset: const Offset(0, -2),
                child: InkCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SectionLabel(s.dailyGoal),
                      const SizedBox(height: 12),
                      _GoalEditor(goal: c.dailyGoal),
                      const SizedBox(height: 12),
                      Text(s.goalHelp, style: MunchiText.of(13, weight: FontWeight.w400, color: MunchiColors.muted)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              InkCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionLabel(s.language),
                    const SizedBox(height: 12),
                    SegmentedPicker<String>(
                      options: const ['zh', 'en'],
                      selected: c.language,
                      labelOf: (code) => code == 'zh' ? '繁體中文' : 'English',
                      onSelected: c.setLanguage,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              InkCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionLabel(s.data),
                    const SizedBox(height: 12),
                    _DataButton(
                      icon: Icons.download_rounded,
                      label: s.exportCsv,
                      trailing: Icons.chevron_right_rounded,
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        final ok = await c.exportCsv();
                        if (!ok) messenger.showSnackBar(SnackBar(content: Text(s.nothingToExport)));
                      },
                    ),
                    const SizedBox(height: 12),
                    _DataButton(
                      icon: Icons.delete_outline_rounded,
                      label: s.clearAll,
                      color: MunchiColors.danger,
                      onPressed: () => _confirmClear(context, s, c),
                    ),
                    const SizedBox(height: 12),
                    Text(s.clearAllHelp, style: MunchiText.of(12, weight: FontWeight.w400, color: MunchiColors.muted)),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              // 長按版本號打開 Rive 測試頁（開發用）。
              GestureDetector(
                onLongPress: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const RiveTestPage()),
                ),
                child: Center(child: Text(s.version, style: MunchiText.small)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmClear(BuildContext context, AppStrings s, SettingsController c) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showInkConfirm(
      context,
      title: s.clearConfirmTitle,
      body: s.clearConfirmBody,
      confirmLabel: s.delete,
    );
    if (!ok) return;
    await c.clearAllRecords();
    messenger.showSnackBar(SnackBar(content: Text(s.cleared)));
  }
}

/// 每日目標：− [數字] +，數字可直接輸入。
class _GoalEditor extends StatefulWidget {
  const _GoalEditor({required this.goal});

  final int goal;

  @override
  State<_GoalEditor> createState() => _GoalEditorState();
}

class _GoalEditorState extends State<_GoalEditor> {
  late final TextEditingController _text = TextEditingController(text: '${widget.goal}');
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus) _commit();
    });
  }

  @override
  void didUpdateWidget(covariant _GoalEditor old) {
    super.didUpdateWidget(old);
    if (!_focus.hasFocus && _text.text != '${widget.goal}') _text.text = '${widget.goal}';
  }

  void _commit() {
    final v = int.tryParse(_text.text);
    final c = context.read<SettingsController>();
    if (v == null) {
      _text.text = '${c.dailyGoal}';
      return;
    }
    c.setDailyGoal(v).then((_) {
      if (mounted) _text.text = '${c.dailyGoal}';
    });
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final c = context.read<SettingsController>();
    return Row(
      children: [
        _Step(label: '−', onPressed: () => c.stepDailyGoal(-1)),
        const SizedBox(width: 10),
        Expanded(
          child: Container(
            height: 52,
            alignment: Alignment.center,
            decoration: InkStyle.box(color: MunchiColors.background, radius: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                SizedBox(
                  width: 82,
                  child: TextField(
                    controller: _text,
                    focusNode: _focus,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.right,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(4),
                    ],
                    onSubmitted: (_) => _commit(),
                    style: MunchiText.of(26),
                    decoration: const InputDecoration(isCollapsed: true, border: InputBorder.none),
                  ),
                ),
                const SizedBox(width: 6),
                Text(s.kcal, style: MunchiText.of(15, color: MunchiColors.muted)),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        _Step(label: '+', onPressed: () => c.stepDailyGoal(1)),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => InkButton(
        onPressed: onPressed,
        width: 48,
        height: 48,
        radius: 14,
        shadow: 3,
        color: MunchiColors.button,
        padding: EdgeInsets.zero,
        child: Text(label, style: MunchiText.of(26)),
      );
}

class _DataButton extends StatelessWidget {
  const _DataButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.trailing,
    this.color = MunchiColors.ink,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final IconData? trailing;
  final Color color;

  @override
  Widget build(BuildContext context) => InkButton(
        onPressed: onPressed,
        height: 52,
        radius: 16,
        shadow: 0,
        borderColor: color,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: MunchiText.of(15, color: color))),
            if (trailing != null) Icon(trailing, size: 22, color: color),
          ],
        ),
      );
}
