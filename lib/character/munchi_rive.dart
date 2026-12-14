import 'package:flutter/foundation.dart' show ChangeNotifier, debugPrint;
import 'package:flutter/services.dart' show rootBundle;
import 'package:rive/rive.dart';

/// 載入 Munchi 的 .riv，並把 View Model 屬性整理成好用的方法。
/// 頁面只要呼叫 [fire]、[setNumber]、[setImageAsset]，不用碰 Rive 細節。
class MunchiRive extends ChangeNotifier {
  MunchiRive({this.asset = 'assets/character.riv'});

  final String asset;

  File? _file;
  RiveWidgetController? controller;
  ViewModelInstance? _vm;

  final Map<String, ViewModelInstanceTrigger> triggers = {};
  final Map<String, ViewModelInstanceNumber> numbers = {};
  final Map<String, ViewModelInstanceBoolean> booleans = {};
  final Map<String, ViewModelInstanceAssetImage> images = {};
  final List<String> others = [];

  String? error;
  bool get isReady => controller != null;

  Future<void> load() async {
    try {
      final file = await File.asset(asset, riveFactory: Factory.rive);
      if (file == null) {
        throw Exception('找不到或無法讀取 $asset');
      }
      final c = RiveWidgetController(file);
      final vm = c.dataBind(DataBind.auto());

      for (final p in vm.properties) {
        final name = p.name;
        final t = vm.trigger(name);
        if (t != null) {
          triggers[name] = t;
          continue;
        }
        final n = vm.number(name);
        if (n != null) {
          numbers[name] = n;
          continue;
        }
        final img = vm.image(name);
        if (img != null) {
          images[name] = img;
          continue;
        }
        final b = vm.boolean(name);
        if (b != null) {
          booleans[name] = b;
          continue;
        }
        others.add('$name（${p.type}）');
      }

      _file = file;
      controller = c;
      _vm = vm;
    } catch (e) {
      error = '$e';
    }
    notifyListeners();
  }

  /// 觸發一個 trigger；名稱不存在時回傳 false。
  bool fire(String name) {
    final t = triggers[name];
    if (t == null) return false;
    t.trigger();
    return true;
  }

  bool has(String trigger) => triggers.containsKey(trigger);

  /// 把 App 內的圖片（PNG）設給 Rive 的 Image 屬性；屬性不存在或解碼失敗回傳 false。
  Future<bool> setImageAsset(String name, String assetPath) async {
    final prop = images[name];
    if (prop == null) {
      debugPrint('[Munchi] Rive 沒有 Image 屬性「$name」（目前有：${images.keys.toList()}）');
      return false;
    }
    final data = await rootBundle.load(assetPath);
    final image = await Factory.rive.decodeImage(data.buffer.asUint8List());
    if (image == null) {
      debugPrint('[Munchi] 圖片解碼失敗：$assetPath');
      return false;
    }
    prop.value = image;
    debugPrint('[Munchi] 已換上食物圖：$assetPath');
    return true;
  }

  double? number(String name) => numbers[name]?.value;

  bool setNumber(String name, double value) {
    final n = numbers[name];
    if (n == null) return false;
    n.value = value;
    notifyListeners();
    return true;
  }

  bool setBoolean(String name, bool value) {
    final b = booleans[name];
    if (b == null) return false;
    b.value = value;
    notifyListeners();
    return true;
  }

  @override
  void dispose() {
    _vm?.dispose();
    controller?.dispose();
    _file?.dispose();
    super.dispose();
  }
}
