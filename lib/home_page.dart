import 'package:flutter/material.dart';
import 'package:rive/rive.dart';

import 'munchi_rive.dart';
import 'rive_test_page.dart';

/// 設計稿的顏色
class MunchiColors {
  static const background = Colors.white;
  static const button = Color(0xFFD9D9D9);
  static const track = Color(0xFFF3F3F3);
  static const fill = Color(0xFFF09C9C);
  static const ink = Colors.black;
}

const _monoStyle = TextStyle(
  fontFamily: 'Menlo',
  fontFamilyFallback: ['Courier', 'monospace'],
  fontWeight: FontWeight.w700,
  fontSize: 15,
  color: MunchiColors.ink,
);

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _munchi = MunchiRive();
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  // 今日熱量（之後改成從資料庫讀）
  double _todayKcal = 0;
  final double _goalKcal = 1800;

  @override
  void initState() {
    super.initState();
    _munchi.addListener(_refresh);
    _munchi.load();
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _munchi.removeListener(_refresh);
    _munchi.dispose();
    super.dispose();
  }

  void _openFeedSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => _FeedSheet(
        triggerNames: _munchi.triggers.keys.where((n) => n != 'next').toList(),
        onTestMeal: (name, kcal) {
          Navigator.pop(context);
          _munchi.fire(name);
          setState(() => _todayKcal += kcal);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: MunchiColors.background,
      drawer: _MunchiDrawer(
        onOpenRiveTest: () {
          Navigator.pop(context);
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const RiveTestPage()),
          );
        },
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(32, 24, 32, 32),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _SquareIconButton(
                    icon: Icons.menu,
                    tooltip: '選單',
                    onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                  ),
                  _SquareIconButton(
                    icon: Icons.settings_outlined,
                    tooltip: '設定',
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('設定頁即將推出')),
                    ),
                  ),
                ],
              ),
              Expanded(child: _buildCharacter()),
              _KcalBar(current: _todayKcal, goal: _goalKcal),
              const SizedBox(height: 36),
              _FeedButton(onPressed: _openFeedSheet),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCharacter() {
    if (_munchi.error != null) {
      return Center(
        child: Text('角色載入失敗：\n${_munchi.error}', textAlign: TextAlign.center),
      );
    }
    if (!_munchi.isReady) {
      return const Center(child: CircularProgressIndicator());
    }
    return RiveWidget(controller: _munchi.controller!, fit: Fit.contain);
  }
}

class _SquareIconButton extends StatelessWidget {
  const _SquareIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: MunchiColors.button,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onPressed,
          child: SizedBox(
            width: 60,
            height: 60,
            child: Icon(icon, size: 34, color: MunchiColors.ink),
          ),
        ),
      ),
    );
  }
}

class _KcalBar extends StatelessWidget {
  const _KcalBar({required this.current, required this.goal});

  final double current;
  final double goal;

  @override
  Widget build(BuildContext context) {
    final ratio = goal <= 0 ? 0.0 : (current / goal).clamp(0.0, 1.0);
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: SizedBox(
            height: 36,
            child: Stack(
              children: [
                Container(color: MunchiColors.track),
                TweenAnimationBuilder<double>(
                  tween: Tween(end: ratio),
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => FractionallySizedBox(
                    widthFactor: value,
                    child: Container(
                      decoration: BoxDecoration(
                        color: MunchiColors.fill,
                        borderRadius: BorderRadius.circular(18),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('${current.round()} kcal', style: _monoStyle),
            Text('${goal.round()} kcal', style: _monoStyle),
          ],
        ),
      ],
    );
  }
}

class _FeedButton extends StatelessWidget {
  const _FeedButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 74,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: MunchiColors.button,
          foregroundColor: MunchiColors.ink,
          shape: const StadiumBorder(),
          textStyle: const TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5,
          ),
        ),
        onPressed: onPressed,
        child: const Text('Feed'),
      ),
    );
  }
}

/// Feed 之後的選擇：拍照／選圖／打字（尚未實作），
/// 以及測試用按鈕，直接觸發 Rive 的 trigger 並加熱量。
class _FeedSheet extends StatelessWidget {
  const _FeedSheet({required this.triggerNames, required this.onTestMeal});

  final List<String> triggerNames;
  final void Function(String triggerName, double kcal) onTestMeal;

  static const _testKcal = 400.0;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('記錄這一餐', style: textTheme.titleLarge),
            const SizedBox(height: 8),
            const ListTile(
              enabled: false,
              leading: Icon(Icons.photo_camera_outlined),
              title: Text('拍照（即將推出）'),
            ),
            const ListTile(
              enabled: false,
              leading: Icon(Icons.photo_library_outlined),
              title: Text('從相簿選圖（即將推出）'),
            ),
            const ListTile(
              enabled: false,
              leading: Icon(Icons.edit_outlined),
              title: Text('打字輸入（即將推出）'),
            ),
            const Divider(height: 24),
            Text('測試：觸發動畫並加 ${_testKcal.round()} kcal',
                style: textTheme.labelLarge),
            const SizedBox(height: 8),
            if (triggerNames.isEmpty)
              const Text('角色檔裡沒有可用的 trigger。')
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final name in triggerNames)
                    OutlinedButton(
                      onPressed: () => onTestMeal(name, _testKcal),
                      child: Text(name),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _MunchiDrawer extends StatelessWidget {
  const _MunchiDrawer({required this.onOpenRiveTest});

  final VoidCallback onOpenRiveTest;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: Colors.white,
      child: SafeArea(
        child: ListView(
          children: [
            const ListTile(
              title: Text('Munchi',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
            ),
            const ListTile(
              enabled: false,
              leading: Icon(Icons.calendar_today_outlined),
              title: Text('飲食紀錄（即將推出）'),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.bug_report_outlined),
              title: const Text('Rive 測試頁'),
              subtitle: const Text('檢查所有動畫屬性'),
              onTap: onOpenRiveTest,
            ),
          ],
        ),
      ),
    );
  }
}
