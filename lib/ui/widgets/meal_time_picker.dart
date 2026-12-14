import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../theme/munchi_theme.dart';
import 'ink_widgets.dart';

/// 選這一餐的日期與時間（補記用）。可選範圍：一年前到現在。按「完成」才回傳。
Future<DateTime?> showMealTimePicker(
  BuildContext context, {
  required DateTime initial,
  required DateTime now,
}) {
  final s = AppStrings.read(context);
  var picked = initial;
  return showModalBottomSheet<DateTime>(
    context: context,
    backgroundColor: Colors.transparent,
    barrierColor: MunchiColors.scrim,
    builder: (sheetContext) => Container(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + MediaQuery.of(sheetContext).padding.bottom),
      decoration: const BoxDecoration(
        color: MunchiColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: InkStyle.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              TextLink(
                label: s.cancel,
                color: MunchiColors.muted,
                onPressed: () => Navigator.of(sheetContext).pop(),
              ),
              Expanded(
                child: Center(child: Text(s.changeTime, style: MunchiText.of(16))),
              ),
              TextLink(label: s.done, onPressed: () => Navigator.of(sheetContext).pop(picked)),
            ],
          ),
          SizedBox(
            height: 216,
            child: CupertinoTheme(
              data: CupertinoThemeData(
                textTheme: CupertinoTextThemeData(
                  dateTimePickerTextStyle: MunchiText.of(20, weight: FontWeight.w600),
                ),
              ),
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.dateAndTime,
                use24hFormat: true,
                initialDateTime: initial.isAfter(now) ? now : initial,
                minimumDate: now.subtract(const Duration(days: 365)),
                maximumDate: now,
                onDateTimeChanged: (t) => picked = t,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
