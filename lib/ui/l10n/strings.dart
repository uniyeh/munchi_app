import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../data/api/vlm_client.dart';
import '../../domain/models/food_item.dart';
import '../../domain/models/meal.dart';
import '../../domain/rules/body_rules.dart';
import '../../state/settings_controller.dart';

/// 介面文字。新增語言：寫一個 AppStrings 子類別，加到 [AppStrings.forCode]。
/// 用法：`final s = AppStrings.of(context);`
abstract class AppStrings {
  const AppStrings();

  static AppStrings forCode(String code) => code == 'zh' ? const _Zh() : const _En();

  /// 在 build 裡用：語言改變時自動重畫。
  static AppStrings of(BuildContext context) =>
      forCode(context.select<SettingsController, String>((s) => s.language));

  /// 在按鈕事件等 build 以外的地方用。
  static AppStrings read(BuildContext context) =>
      forCode(context.read<SettingsController>().language);

  // 共用
  String get kcal => 'kcal';
  String get cancel;
  String get save;
  String get back;
  String get close;

  // 首頁
  String get bubbleEmpty;
  String get bubbleMore;
  String reactionLine(Reaction r);
  String streak(int days);
  String get today;
  String kcalLeft(int n);
  String kcalOver(int n);
  String get feed;
  String get records;
  String get settings;

  // Feed：選擇輸入
  String get feedTitle;
  String get takePhoto;
  String get uploadAlbum;
  String get or;
  String get typeWhatYouAte;

  // Feed：打字
  String get typeTitle;
  String get typeHint;
  String get analyze;

  // Feed：分析中
  String get analyzing;
  String analyzingStatus(double progress);

  // Feed：成功／失敗
  String foundFoods(int n);
  String get about;
  String get seeResults;
  String get failTitle;
  String get failSubtitle;
  List<String> failReasons(MealInputType input, VlmFailure? failure);
  String get tryAgain;
  String get typeInstead;

  // 結果
  String mealSlot(MealSlot slot);
  String todayAt(String time);

  /// 結果頁的用餐時間：今天只顯示時間，其他天加上日期。
  String mealTimeLine(DateTime t, {required bool isToday}) {
    final hm = '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    return isToday ? todayAt(hm) : '${dayTitle(t)} · $hm';
  }

  String get changeTime;
  String get done;
  String get backfillNote;
  String backfilledTo(DateTime day);
  String get addMealThisDay;
  String aiFound(int n);
  String portionLine(Portion p);
  String get addFood;
  String get total;
  String get feedNow;
  String get youWrote;

  // 編輯
  String get food;
  String get foodHint;
  String get portion;
  String portionName(Portion p);
  String get calories;
  String get health;
  String get healthyGroup;
  String get okayGroup;
  String get unhealthyGroup;
  String healthName(HealthLevel h);
  String aiSuggested(HealthLevel h);
  String get deleteFood;
  String get deleteFoodTitle;
  String get deleteFoodBody;

  // 紀錄
  String monthTitle(DateTime month);
  List<String> get weekdayLetters;
  String get scaleHealthy;
  String get scaleJunk;
  String get goal;
  String get prevMonth;
  String get nextMonth;
  String dayTitle(DateTime day);
  String mealsLogged(int n);
  String get swipeToClose;
  String goalDiff(int diff, int goal);
  String get noMeals;
  String get prevDay;
  String get nextDay;

  // 設定
  String get dailyGoal;
  String get goalHelp;
  String get language;
  String get data;
  String get exportCsv;
  String get clearAll;
  String get clearAllHelp;
  String get clearConfirmTitle;
  String get clearConfirmBody;
  String get delete;
  String get nothingToExport;
  String get cleared;
  String get version;
}

class _En extends AppStrings {
  const _En();

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override String get cancel => 'Cancel';
  @override String get save => 'Save';
  @override String get back => 'Back';
  @override String get close => 'Close';

  @override String get bubbleEmpty => 'What are we eating today?';
  @override String get bubbleMore => 'Anything else today?';
  @override
  String reactionLine(Reaction r) => switch (r) {
        Reaction.hit => 'WAA~!',
        Reaction.poop => 'Ahh~ so light!',
        Reaction.munch => 'Yum yum!',
      };
  @override String streak(int days) => '$days-day streak';
  @override String get today => 'TODAY';
  @override String kcalLeft(int n) => '${fmtThousands(n)} kcal left';
  @override String kcalOver(int n) => '${fmtThousands(n)} kcal over';
  @override String get feed => 'Feed';
  @override String get records => 'Records';
  @override String get settings => 'Settings';

  @override String get feedTitle => 'Feed Munchi';
  @override String get takePhoto => 'Take a photo';
  @override String get uploadAlbum => 'Upload from album';
  @override String get or => 'or';
  @override String get typeWhatYouAte => 'Type what you ate';

  @override String get typeTitle => 'What did you eat?';
  @override String get typeHint => 'e.g. egg pancake roll and soy milk';
  @override String get analyze => 'Analyze';

  @override String get analyzing => 'Analyzing…';
  @override
  String analyzingStatus(double p) => p >= 1
      ? 'Done!'
      : p < 0.4
          ? 'Spotting foods…'
          : p < 0.75
              ? 'Reading portions…'
              : 'Counting kcal…';

  @override String foundFoods(int n) => n == 1 ? 'Found 1 food!' : 'Found $n foods!';
  @override String get about => 'about';
  @override String get seeResults => 'See results';
  @override String get failTitle => 'Hmm, what is this?';
  @override String get failSubtitle => "Munchi couldn't recognize this meal";
  @override
  List<String> failReasons(MealInputType input, VlmFailure? f) => switch (f) {
        VlmFailure.auth => ['AI key is missing or out of quota', 'Check .env'],
        VlmFailure.network => ['Connection hiccup', 'Munchi took too long to answer'],
        _ when input == MealInputType.text => ["Couldn't find food in the text", 'Try naming each dish'],
        _ => ['Photo too blurry or too dark', 'No food in the picture', 'Connection hiccup'],
      };
  @override String get tryAgain => 'Try again';
  @override String get typeInstead => 'Type it instead';

  @override
  String mealSlot(MealSlot s) => switch (s) {
        MealSlot.breakfast => 'Breakfast',
        MealSlot.lunch => 'Lunch',
        MealSlot.dinner => 'Dinner',
        MealSlot.snack => 'Snack',
      };
  @override String todayAt(String time) => 'Today · $time';
  @override String get changeTime => 'Change meal time';
  @override String get done => 'Done';
  @override String get backfillNote => "Logged for an earlier day — Munchi won't react.";
  @override String backfilledTo(DateTime d) => 'Added to ${dayTitle(d)}';
  @override String get addMealThisDay => 'Add a meal to this day';
  @override String aiFound(int n) => n == 1 ? 'AI found 1 food' : 'AI found $n foods';
  @override String portionLine(Portion p) => 'Portion ${p.code}';
  @override String get addFood => 'Add food';
  @override String get total => 'Total';
  @override String get feedNow => 'Feed!';
  @override String get youWrote => 'You wrote';

  @override String get food => 'FOOD';
  @override String get foodHint => 'Food name';
  @override String get portion => 'PORTION';
  @override
  String portionName(Portion p) => switch (p) {
        Portion.s => 'Small',
        Portion.m => 'Regular',
        Portion.l => 'Large',
      };
  @override String get calories => 'CALORIES';
  @override String get health => 'HEALTH';
  @override String get healthyGroup => 'Healthy';
  @override String get okayGroup => 'Okay';
  @override String get unhealthyGroup => 'Unhealthy';
  @override
  String healthName(HealthLevel h) => switch (h) {
        HealthLevel.veryHealthy => 'Very healthy',
        HealthLevel.healthy => 'Healthy',
        HealthLevel.okay => 'Okay',
        HealthLevel.unhealthy => 'Unhealthy',
        HealthLevel.junk => 'Junk',
      };
  @override
  String aiSuggested(HealthLevel h) =>
      "AI suggested: ${healthName(h)} · changing this changes Munchi's reaction";
  @override String get deleteFood => 'Delete this food';
  @override String get deleteFoodTitle => 'Delete this food?';
  @override String get deleteFoodBody => "It will be removed from this day's record. This can't be undone.";

  @override String monthTitle(DateTime m) => '${_months[m.month - 1]} ${m.year}';
  @override List<String> get weekdayLetters => const ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  @override String get scaleHealthy => 'Healthy';
  @override String get scaleJunk => 'Junk';
  @override String get goal => 'goal';
  @override String get prevMonth => 'Previous month';
  @override String get nextMonth => 'Next month';
  @override String dayTitle(DateTime d) => '${_weekdays[d.weekday - 1]} · ${_months[d.month - 1]} ${d.day}';
  @override String mealsLogged(int n) => n == 1 ? '1 meal logged' : '$n meals logged';
  @override String get swipeToClose => 'swipe down to close';
  @override
  String goalDiff(int diff, int goal) => diff > 0
      ? '$diff kcal over your ${_fmt(goal)} goal'
      : '${-diff} kcal under your ${_fmt(goal)} goal';
  @override String get noMeals => 'Nothing logged this day';
  @override String get prevDay => 'Previous day';
  @override String get nextDay => 'Next day';

  @override String get dailyGoal => 'DAILY GOAL';
  @override String get goalHelp => 'When the bar on Home fills up, Munchi is full for the day.';
  @override String get language => 'LANGUAGE';
  @override String get data => 'DATA';
  @override String get exportCsv => 'Export records (.csv)';
  @override String get clearAll => 'Clear all records';
  @override
  String get clearAllHelp =>
      "Clearing removes every meal and resets Munchi to its default shape. This can't be undone.";
  @override String get clearConfirmTitle => 'Clear all records?';
  @override String get clearConfirmBody => "Every meal and photo will be deleted. This can't be undone.";
  @override String get delete => 'Delete';
  @override String get nothingToExport => 'No records to export yet';
  @override String get cleared => 'All records cleared';
  @override String get version => 'Munchi v0.2';
}

class _Zh extends AppStrings {
  const _Zh();

  static const _weekdays = ['週一', '週二', '週三', '週四', '週五', '週六', '週日'];

  @override String get cancel => '取消';
  @override String get save => '儲存';
  @override String get back => '返回';
  @override String get close => '關閉';

  @override String get bubbleEmpty => '今天要餵我吃什麼？';
  @override String get bubbleMore => '還要再吃點什麼嗎？';
  @override
  String reactionLine(Reaction r) => switch (r) {
        Reaction.hit => '哇～！',
        Reaction.poop => '呼～好輕鬆！',
        Reaction.munch => '好吃好吃！',
      };
  @override String streak(int days) => '連續 $days 天';
  @override String get today => '今天';
  @override String kcalLeft(int n) => '還剩 ${fmtThousands(n)} kcal';
  @override String kcalOver(int n) => '超過 ${fmtThousands(n)} kcal';
  @override String get feed => '餵食';
  @override String get records => '紀錄';
  @override String get settings => '設定';

  @override String get feedTitle => '餵 Munchi';
  @override String get takePhoto => '拍照';
  @override String get uploadAlbum => '從相簿選擇';
  @override String get or => '或';
  @override String get typeWhatYouAte => '打字輸入';

  @override String get typeTitle => '吃了什麼？';
  @override String get typeHint => '例如：蛋餅和豆漿';
  @override String get analyze => '分析';

  @override String get analyzing => '分析中…';
  @override
  String analyzingStatus(double p) => p >= 1
      ? '完成！'
      : p < 0.4
          ? '找食物中…'
          : p < 0.75
              ? '估份量中…'
              : '算熱量中…';

  @override String foundFoods(int n) => '找到 $n 樣食物！';
  @override String get about => '約';
  @override String get seeResults => '看結果';
  @override String get failTitle => '嗯…這是什麼？';
  @override String get failSubtitle => 'Munchi 認不出這一餐';
  @override
  List<String> failReasons(MealInputType input, VlmFailure? f) => switch (f) {
        VlmFailure.auth => ['AI 金鑰沒設定或額度用完', '檢查 .env'],
        VlmFailure.network => ['網路不太穩', 'Munchi 想太久了'],
        _ when input == MealInputType.text => ['文字裡找不到食物', '試著寫出每道菜的名字'],
        _ => ['照片太模糊或太暗', '照片裡沒有食物', '網路不太穩'],
      };
  @override String get tryAgain => '再試一次';
  @override String get typeInstead => '改用打字';

  @override
  String mealSlot(MealSlot s) => switch (s) {
        MealSlot.breakfast => '早餐',
        MealSlot.lunch => '午餐',
        MealSlot.dinner => '晚餐',
        MealSlot.snack => '點心',
      };
  @override String todayAt(String time) => '今天 · $time';
  @override String get changeTime => '修改用餐時間';
  @override String get done => '完成';
  @override String get backfillNote => '補記過去的餐，小人不會有反應。';
  @override String backfilledTo(DateTime d) => '已補記到 ${dayTitle(d)}';
  @override String get addMealThisDay => '補記這一天';
  @override String aiFound(int n) => 'AI 找到 $n 樣';
  @override String portionLine(Portion p) => '份量 ${portionName(p)}';
  @override String get addFood => '新增食物';
  @override String get total => '總計';
  @override String get feedNow => '餵食！';
  @override String get youWrote => '你寫的';

  @override String get food => '食物';
  @override String get foodHint => '食物名稱';
  @override String get portion => '份量';
  @override
  String portionName(Portion p) => switch (p) {
        Portion.s => '小',
        Portion.m => '中',
        Portion.l => '大',
      };
  @override String get calories => '熱量';
  @override String get health => '健康程度';
  @override String get healthyGroup => '健康';
  @override String get okayGroup => '普通';
  @override String get unhealthyGroup => '不健康';
  @override
  String healthName(HealthLevel h) => switch (h) {
        HealthLevel.veryHealthy => '很健康',
        HealthLevel.healthy => '健康',
        HealthLevel.okay => '普通',
        HealthLevel.unhealthy => '不健康',
        HealthLevel.junk => '垃圾食物',
      };
  @override String aiSuggested(HealthLevel h) => 'AI 判斷：${healthName(h)} · 修改會改變 Munchi 的反應';
  @override String get deleteFood => '刪除這道食物';
  @override String get deleteFoodTitle => '要刪除這道食物嗎？';
  @override String get deleteFoodBody => '會從這天的紀錄移除，無法復原。';

  @override String monthTitle(DateTime m) => '${m.year} 年 ${m.month} 月';
  @override List<String> get weekdayLetters => const ['一', '二', '三', '四', '五', '六', '日'];
  @override String get scaleHealthy => '健康';
  @override String get scaleJunk => '垃圾';
  @override String get goal => '目標';
  @override String get prevMonth => '上個月';
  @override String get nextMonth => '下個月';
  @override String dayTitle(DateTime d) => '${d.month} 月 ${d.day} 日 · ${_weekdays[d.weekday - 1]}';
  @override String mealsLogged(int n) => '記了 $n 餐';
  @override String get swipeToClose => '往下滑關閉';
  @override
  String goalDiff(int diff, int goal) => diff > 0
      ? '超過目標 ${_fmt(goal)} kcal 共 $diff kcal'
      : '比目標 ${_fmt(goal)} kcal 少 ${-diff} kcal';
  @override String get noMeals => '這天沒有紀錄';
  @override String get prevDay => '前一天';
  @override String get nextDay => '後一天';

  @override String get dailyGoal => '每日目標';
  @override String get goalHelp => '首頁的熱量條填滿時，Munchi 今天就吃飽了。';
  @override String get language => '語言';
  @override String get data => '資料';
  @override String get exportCsv => '匯出紀錄（.csv）';
  @override String get clearAll => '清除所有紀錄';
  @override String get clearAllHelp => '清除會刪掉每一餐，Munchi 也會回到預設體型。無法復原。';
  @override String get clearConfirmTitle => '要清除所有紀錄嗎？';
  @override String get clearConfirmBody => '所有餐點與照片都會刪除，無法復原。';
  @override String get delete => '刪除';
  @override String get nothingToExport => '還沒有紀錄可以匯出';
  @override String get cleared => '已清除所有紀錄';
  @override String get version => 'Munchi v0.2';
}

/// 千分位：1800 → 1,800
String _fmt(int n) => fmtThousands(n);

String fmtThousands(int n) {
  final s = n.abs().toString();
  final buf = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return buf.toString();
}
