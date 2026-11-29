import 'package:flutter/material.dart';

import '../../domain/models/food_item.dart';
import '../l10n/strings.dart';
import '../theme/munchi_theme.dart';
import 'ink_widgets.dart';

/// 危險操作的確認框（刪除）。按確認回傳 true。
Future<bool> showInkConfirm(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
}) async {
  final s = AppStrings.read(context);
  final ok = await showDialog<bool>(
    context: context,
    barrierColor: MunchiColors.scrim,
    builder: (context) => Dialog(
      backgroundColor: Colors.transparent,
      child: InkCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: MunchiText.h1, textAlign: TextAlign.center),
            const SizedBox(height: 10),
            Text(body,
                style: MunchiText.of(14, weight: FontWeight.w400, color: MunchiColors.muted),
                textAlign: TextAlign.center),
            const SizedBox(height: 18),
            PrimaryButton(
              label: confirmLabel,
              color: MunchiColors.health(HealthLevel.junk),
              onPressed: () => Navigator.of(context).pop(true),
            ),
            TextLink(
              label: s.cancel,
              color: MunchiColors.muted,
              fontSize: 14,
              onPressed: () => Navigator.of(context).pop(false),
            ),
          ],
        ),
      ),
    ),
  );
  return ok ?? false;
}
