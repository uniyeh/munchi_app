import 'package:flutter/material.dart';
import 'package:rive/rive.dart';

import '../../../character/munchi_rive.dart';

/// 開發用：列出 .riv 的所有 View Model 屬性，逐一測試。
class RiveTestPage extends StatefulWidget {
  const RiveTestPage({super.key});

  @override
  State<RiveTestPage> createState() => _RiveTestPageState();
}

class _RiveTestPageState extends State<RiveTestPage> {
  final _munchi = MunchiRive();
  String _lastAction = '尚未操作';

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

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Rive 測試頁')),
      body: SafeArea(
        child: _munchi.error != null
            ? Center(child: Text('載入失敗：\n${_munchi.error}'))
            : !_munchi.isReady
                ? const Center(child: CircularProgressIndicator())
                : Column(
                    children: [
                      Expanded(
                        child: RiveWidget(
                          controller: _munchi.controller!,
                          fit: Fit.contain,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('最近操作：$_lastAction'),
                            const SizedBox(height: 8),
                            if (_munchi.triggers.isEmpty &&
                                _munchi.numbers.isEmpty &&
                                _munchi.booleans.isEmpty)
                              const Text(
                                  '沒有讀到屬性：請確認 Rive 的 Data 面板有選 Bind view model。'),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final name in _munchi.triggers.keys)
                                  FilledButton(
                                    onPressed: () {
                                      _munchi.fire(name);
                                      setState(() => _lastAction = '觸發 $name');
                                    },
                                    child: Text(name),
                                  ),
                              ],
                            ),
                            for (final name in _munchi.numbers.keys)
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '$name：${_munchi.number(name)!.toStringAsFixed(2)}',
                                      style: textTheme.bodyLarge,
                                    ),
                                  ),
                                  IconButton.outlined(
                                    onPressed: () => _munchi.setNumber(
                                        name, _munchi.number(name)! - 1),
                                    icon: const Icon(Icons.remove),
                                  ),
                                  const SizedBox(width: 8),
                                  IconButton.outlined(
                                    onPressed: () => _munchi.setNumber(
                                        name, _munchi.number(name)! + 1),
                                    icon: const Icon(Icons.add),
                                  ),
                                ],
                              ),
                            for (final name in _munchi.booleans.keys)
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(name),
                                value: _munchi.booleans[name]!.value,
                                onChanged: (v) => _munchi.setBoolean(name, v),
                              ),
                            if (_munchi.others.isNotEmpty)
                              Text('其他屬性：${_munchi.others.join('、')}',
                                  style: textTheme.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}
