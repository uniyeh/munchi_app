import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/api/vlm_client.dart';
import '../data/device/photo_picker.dart';
import '../data/repositories/meal_repository.dart';
import '../domain/models/food_item.dart';
import '../domain/models/meal.dart';
import '../domain/rules/day_rules.dart';
import 'food_item_editor.dart';

/// 記一餐流程的每一步，對應設計稿的每個畫面。
enum FeedStep {
  /// 選擇輸入方式（拍照／相簿／打字）
  choose,

  /// 打字輸入
  typeText,

  /// 分析中（假進度條）
  analyzing,

  /// 分析成功
  success,

  /// 分析失敗
  failed,

  /// 結果確認
  result,

  /// 編輯一道食物
  edit,
}

/// 記一餐流程的狀態機。每次打開 Feed 建立一個新的，關閉就丟掉。
///
/// 流程：choose →（typeText）→ analyzing → success → result ⇄ edit → feed()
///                                       ↘ failed → analyzing／edit
/// 結果頁的 Cancel 或 ✕ 直接關閉（草稿丟棄）。
class FeedController extends ChangeNotifier {
  FeedController({
    required VlmClient vlm,
    required PhotoPicker picker,
    required MealRepository meals,
    required String Function() language,
    required Future<void> Function(Meal meal) onMealSaved,
    this.timeout = const Duration(seconds: 20),
    DateTime? eatenAt,
    DateTime Function()? clock,
  })  : _vlm = vlm,
        _picker = picker,
        _meals = meals,
        _language = language,
        _onMealSaved = onMealSaved,
        _clock = clock ?? DateTime.now,
        startedAt = (clock ?? DateTime.now)() {
    _eatenAt = _notFuture(eatenAt ?? startedAt);
  }

  final VlmClient _vlm;
  final PhotoPicker _picker;
  final MealRepository _meals;
  final String Function() _language;
  final Future<void> Function(Meal meal) _onMealSaved;
  final DateTime Function() _clock;

  /// 分析超過這個時間就算失敗。
  final Duration timeout;

  /// 打開 Feed 的時間。
  final DateTime startedAt;

  late DateTime _eatenAt;

  /// 這一餐的時間：預設是打開 Feed 的時間，結果頁可以改（補記過去的餐）。
  DateTime get eatenAt => _eatenAt;

  /// 補記：這一餐不是今天吃的。存檔後不觸發小人反應、不改體型，
  /// 和修改過去的紀錄一樣。
  bool get isBackfill => DayRules.dayOf(_eatenAt) != DayRules.dayOf(_clock());

  /// 改這一餐的時間；不能晚於現在。
  void setEatenAt(DateTime t) {
    _eatenAt = _notFuture(t);
    notifyListeners();
  }

  DateTime _notFuture(DateTime t) {
    final now = _clock();
    return t.isAfter(now) ? now : t;
  }

  /// 假進度條最多跑到這裡，等 AI 回來才補到 100%。
  static const progressCap = 0.9;
  static const _tick = Duration(milliseconds: 120);
  static const _finishPause = Duration(milliseconds: 400);

  FeedStep _step = FeedStep.choose;
  MealInputType _inputType = MealInputType.manual;
  Uint8List? _photo;
  String? _text;
  List<FoodItem> _items = const [];
  double _progress = 0;
  VlmFailure? _failure;
  bool _saving = false;
  bool _disposed = false;

  int _request = 0;
  Timer? _ticker;

  // 編輯中的食物
  int? _editingIndex;
  FoodItemEditor? _editor;
  FeedStep _editReturn = FeedStep.result;

  FeedStep get step => _step;
  MealInputType get inputType => _inputType;
  Uint8List? get photo => _photo;
  String? get text => _text;
  List<FoodItem> get items => List.unmodifiable(_items);
  double get progress => _progress;
  VlmFailure? get failure => _failure;
  bool get isSaving => _saving;
  int get totalKcal => _items.fold(0, (s, i) => s + i.kcal);

  /// 有照片或文字時才能重新分析。
  bool get canReanalyze => _photo != null || (_text?.isNotEmpty ?? false);

  /// 編輯中的食物（只在 [FeedStep.edit] 有值）。
  FoodItemEditor? get editor => _editor;

  // ---------------------------------------------------------------- 輸入

  /// 拍照或選圖；使用者取消時停在原畫面。
  Future<void> pickPhoto(PhotoSource source) async {
    final bytes = await _picker.pick(source);
    if (bytes == null || _disposed) return;
    _photo = bytes;
    _text = null;
    _inputType = MealInputType.photo;
    await _analyze();
  }

  void openTextInput() => _go(FeedStep.typeText);

  void backToChoose() => _go(FeedStep.choose);

  Future<void> submitText(String text) async {
    final t = text.trim();
    if (t.isEmpty) return;
    _text = t;
    _photo = null;
    _inputType = MealInputType.text;
    await _analyze();
  }

  // ---------------------------------------------------------------- 分析

  /// 失敗頁的「再試一次」。
  Future<void> reanalyze() async {
    if (canReanalyze) await _analyze();
  }

  /// 取消分析：之後才回來的結果會被忽略。
  void cancelAnalysis() {
    _request++;
    _ticker?.cancel();
  }

  Future<void> _analyze() async {
    final id = ++_request;
    _failure = null;
    _progress = 0;
    _go(FeedStep.analyzing);
    _startFakeProgress();

    try {
      final language = _language();
      final future = _photo != null
          ? _vlm.analyzePhoto(_photo!, language: language)
          : _vlm.analyzeText(_text!, language: language);
      final result = await future.timeout(timeout);
      if (id != _request || _disposed) return;

      _ticker?.cancel();
      _progress = 1;
      notifyListeners();
      await Future<void>.delayed(_finishPause);
      if (id != _request || _disposed) return;

      _items = result;
      _go(FeedStep.success);
    } on VlmException catch (e) {
      _fail(id, e.failure);
    } on TimeoutException {
      _fail(id, VlmFailure.network);
    } catch (e) {
      debugPrint('[Munchi] analyze error: $e');
      _fail(id, VlmFailure.badResponse);
    }
  }

  void _fail(int id, VlmFailure failure) {
    if (id != _request || _disposed) return;
    _ticker?.cancel();
    _failure = failure;
    _go(FeedStep.failed);
  }

  /// 先快後慢逼近 [progressCap]：每次補上剩餘距離的 6%。
  void _startFakeProgress() {
    _ticker?.cancel();
    _ticker = Timer.periodic(_tick, (_) {
      _progress += (progressCap - _progress) * 0.06;
      notifyListeners();
    });
  }

  // ---------------------------------------------------------------- 結果

  void showResult() => _go(FeedStep.result);

  void editItem(int index) {
    _editingIndex = index;
    _openEditor(FoodItemEditor.existing(_items[index]), returnTo: FeedStep.result);
  }

  void addItem() {
    _editingIndex = null;
    _openEditor(FoodItemEditor.blank(), returnTo: FeedStep.result);
  }

  /// 失敗頁的「改用打字」：直接手動新增一道食物。
  void typeInstead() {
    _editingIndex = null;
    _openEditor(FoodItemEditor.blank(), returnTo: FeedStep.failed);
  }

  void _openEditor(FoodItemEditor editor, {required FeedStep returnTo}) {
    _editor = editor;
    _editReturn = returnTo;
    _go(FeedStep.edit);
  }

  // ---------------------------------------------------------------- 編輯

  void saveEdit() {
    final editor = _editor;
    if (editor == null || !editor.canSave) return;
    final item = editor.result();
    final list = [..._items];
    if (_editingIndex == null) {
      list.add(item);
    } else {
      list[_editingIndex!] = item;
    }
    _items = list;
    _go(FeedStep.result);
  }

  void cancelEdit() => _go(_editReturn);

  void deleteEditing() {
    if (_editingIndex != null) {
      _items = [..._items]..removeAt(_editingIndex!);
    }
    _go(FeedStep.result);
  }

  // ---------------------------------------------------------------- 存檔

  bool get canFeed => _items.isNotEmpty && !_saving;

  /// 存成紀錄並通知小人；成功回傳存好的一餐。
  Future<Meal?> feed() async {
    if (!canFeed) return null;
    _saving = true;
    notifyListeners();
    try {
      final meal = await _meals.add(MealDraft(
        eatenAt: _eatenAt,
        inputType: _inputType,
        items: _items,
        photoBytes: _photo,
        rawText: _text,
      ));
      if (!isBackfill) await _onMealSaved(meal);
      return meal;
    } finally {
      _saving = false;
      if (!_disposed) notifyListeners();
    }
  }

  void _go(FeedStep step) {
    if (_disposed) return;
    _step = step;
    // 離開編輯頁就丟掉表單（不 dispose：切換動畫期間舊畫面還在聽它，沒人引用後會被回收）。
    if (step != FeedStep.edit) _editor = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _request++;
    _ticker?.cancel();
    super.dispose();
  }
}
