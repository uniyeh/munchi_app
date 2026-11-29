import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../state/feed_controller.dart';
import '../../widgets/food_edit_form.dart';

/// 記一餐流程裡的「編輯食物」：存回草稿，不寫資料庫。
class FeedEditPanel extends StatelessWidget {
  const FeedEditPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.read<FeedController>();
    final editor = c.editor;
    if (editor == null) return const SizedBox.shrink();
    return FoodEditForm(
      editor: editor,
      onBack: c.cancelEdit,
      onSave: c.saveEdit,
      onDelete: editor.isNew ? null : c.deleteEditing,
    );
  }
}
