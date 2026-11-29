import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

enum PhotoSource { camera, album }

/// 取得照片的介面；測試時可換成假的。
abstract interface class PhotoPicker {
  /// 使用者取消時回傳 null。
  Future<Uint8List?> pick(PhotoSource source);
}

/// image_picker 的實作：縮到最長邊 1024、JPEG 80%，減少上傳量。
class ImagePickerPhotoPicker implements PhotoPicker {
  ImagePickerPhotoPicker([ImagePicker? picker]) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<Uint8List?> pick(PhotoSource source) async {
    final file = await _picker.pickImage(
      source: source == PhotoSource.camera ? ImageSource.camera : ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 80,
      requestFullMetadata: false,
    );
    return file?.readAsBytes();
  }
}
