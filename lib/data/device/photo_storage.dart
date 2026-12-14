import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// 餐點照片存在 App 的 Documents/photos/。
/// 資料庫只存檔名：iOS 每次更新 App 容器路徑可能改變，存完整路徑會失效。
/// 網頁版（介紹頁的試玩）沒有檔案系統：照片不存，紀錄頁顯示預設圖。
class PhotoStorage {
  PhotoStorage({Future<Directory> Function()? baseDir})
      : _baseDir = baseDir ?? getApplicationDocumentsDirectory;

  final Future<Directory> Function() _baseDir;
  Directory? _dir;

  Future<Directory> _photosDir() async {
    if (_dir != null) return _dir!;
    final dir = Directory('${(await _baseDir()).path}/photos');
    if (!await dir.exists()) await dir.create(recursive: true);
    return _dir = dir;
  }

  /// 存檔並回傳檔名。
  Future<String> save(List<int> bytes, DateTime takenAt) async {
    final name = 'meal_${takenAt.millisecondsSinceEpoch}.jpg';
    if (kIsWeb) return name;
    final file = File('${(await _photosDir()).path}/$name');
    await file.writeAsBytes(bytes, flush: true);
    return name;
  }

  /// 由檔名取得檔案；不存在時回傳 null。
  Future<File?> fileFor(String name) async {
    if (kIsWeb) return null;
    final file = File('${(await _photosDir()).path}/$name');
    return await file.exists() ? file : null;
  }

  Future<void> delete(String name) async {
    if (kIsWeb) return;
    final file = await fileFor(name);
    await file?.delete();
  }

  Future<void> deleteAll() async {
    if (kIsWeb) return;
    final dir = await _photosDir();
    if (await dir.exists()) await dir.delete(recursive: true);
    _dir = null;
  }
}
