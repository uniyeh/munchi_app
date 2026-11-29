import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/food_item.dart';
import '../../../state/food_item_editor.dart';
import '../../../state/records_controller.dart';
import '../../l10n/strings.dart';
import '../../theme/munchi_theme.dart';
import '../../widgets/confirm_dialog.dart';
import '../../widgets/food_edit_form.dart';
import '../../widgets/panel_frame.dart';

/// 從紀錄詳情修改或刪除一道已存的食物（直接寫進資料庫）。
Future<void> showRecordItemEditor(BuildContext context, FoodItem item) {
  final records = context.read<RecordsController>();
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: MunchiColors.scrim,
    barrierLabel: 'Edit food',
    transitionDuration: const Duration(milliseconds: 200),
    transitionBuilder: (context, a, _, child) => FadeTransition(opacity: a, child: child),
    pageBuilder: (_, _, _) => Material(
      type: MaterialType.transparency,
      child: PanelFrame(child: _RecordItemEditor(item: item, records: records)),
    ),
  );
}

class _RecordItemEditor extends StatefulWidget {
  const _RecordItemEditor({required this.item, required this.records});

  final FoodItem item;
  final RecordsController records;

  @override
  State<_RecordItemEditor> createState() => _RecordItemEditorState();
}

class _RecordItemEditorState extends State<_RecordItemEditor> {
  late final FoodItemEditor _editor = FoodItemEditor.existing(widget.item);
  bool _saving = false;

  @override
  void dispose() {
    _editor.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final nav = Navigator.of(context);
    await widget.records.updateItem(_editor.result());
    nav.pop();
  }

  Future<void> _delete() async {
    final s = AppStrings.read(context);
    final nav = Navigator.of(context);
    final ok = await showInkConfirm(
      context,
      title: s.deleteFoodTitle,
      body: s.deleteFoodBody,
      confirmLabel: s.delete,
    );
    if (!ok) return;
    await widget.records.deleteItem(widget.item);
    nav.pop();
  }

  @override
  Widget build(BuildContext context) => FoodEditForm(
        editor: _editor,
        saving: _saving,
        onBack: () => Navigator.of(context).pop(),
        onSave: _save,
        onDelete: _delete,
      );
}
