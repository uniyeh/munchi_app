import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../domain/models/meal.dart';

/// 把紀錄匯出成 CSV，交給系統分享面板（存到檔案、AirDrop…）。
class CsvExporter {
  static String toCsv(List<Meal> meals) {
    final fmt = DateFormat('yyyy-MM-dd HH:mm');
    final buf = StringBuffer('date,meal_id,food,portion,kcal,health\n');
    for (final m in meals) {
      for (final i in m.items) {
        buf.writeln([
          fmt.format(m.eatenAt),
          m.id,
          _escape(i.name),
          i.portion.code,
          i.kcal,
          i.health.score,
        ].join(','));
      }
    }
    return buf.toString();
  }

  static String _escape(String s) =>
      s.contains(RegExp(r'[",\n]')) ? '"${s.replaceAll('"', '""')}"' : s;

  Future<void> share(List<Meal> meals) async {
    final dir = await getTemporaryDirectory();
    final stamp = DateFormat('yyyyMMdd').format(DateTime.now());
    final file = File('${dir.path}/munchi_records_$stamp.csv');
    // 加 BOM，Excel 打開中文才不會亂碼。
    await file.writeAsString('﻿${toCsv(meals)}');
    await SharePlus.instance.share(ShareParams(files: [XFile(file.path)]));
  }
}
