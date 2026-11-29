import 'package:flutter/material.dart';
import 'package:rive/rive.dart';

import 'app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await RiveNative.init();
  final deps = await AppDependencies.create();
  runApp(MunchiApp(deps: deps));
}
