import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'character/munchi_rive.dart';
import 'config/app_config.dart';
import 'data/api/vlm_client.dart';
import 'data/api/vlm_client_factory.dart';
import 'data/db/app_database.dart';
import 'data/device/photo_picker.dart';
import 'data/device/photo_storage.dart';
import 'data/repositories/meal_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'state/character_controller.dart';
import 'state/journal_controller.dart';
import 'state/settings_controller.dart';
import 'ui/screens/home/home_screen.dart';
import 'ui/theme/munchi_theme.dart';

/// 所有服務與長壽命的 controller，在 App 啟動時建立一次。
/// 這是唯一知道「誰用哪個實作」的地方（組裝根）。
class AppDependencies {
  @visibleForTesting
  AppDependencies({
    required this.config,
    required this.database,
    required this.vlm,
    required this.photoPicker,
    required this.photoStorage,
    required this.meals,
    required this.settingsRepo,
    required this.character,
    required this.settings,
    required this.journal,
  });

  final AppConfig config;
  final AppDatabase database;
  final VlmClient vlm;
  final PhotoPicker photoPicker;
  final PhotoStorage photoStorage;
  final MealRepository meals;
  final SettingsRepository settingsRepo;
  final CharacterController character;
  final SettingsController settings;
  final JournalController journal;

  static Future<AppDependencies> create({AppConfig? config}) async {
    final cfg = config ?? AppConfig.fromEnvironment();
    final db = AppDatabase();
    final photos = PhotoStorage();
    final meals = MealRepository(db, photos);
    final settingsRepo = SettingsRepository(db);
    final character = CharacterController(settingsRepo, MunchiRive());
    final settings = SettingsController(settingsRepo, meals: meals, character: character);
    final journal = JournalController(meals);

    await settings.load();
    journal.start();
    // 小人載入不擋開機，載好會自己更新畫面。
    character.load();

    return AppDependencies(
      config: cfg,
      database: db,
      vlm: createVlmClient(cfg),
      photoPicker: ImagePickerPhotoPicker(),
      photoStorage: photos,
      meals: meals,
      settingsRepo: settingsRepo,
      character: character,
      settings: settings,
      journal: journal,
    );
  }
}

class MunchiApp extends StatelessWidget {
  const MunchiApp({super.key, required this.deps});

  final AppDependencies deps;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider.value(value: deps),
        ChangeNotifierProvider.value(value: deps.settings),
        ChangeNotifierProvider.value(value: deps.journal),
        ChangeNotifierProvider.value(value: deps.character),
      ],
      child: MaterialApp(
        title: 'Munchi',
        debugShowCheckedModeBanner: false,
        theme: buildMunchiTheme(),
        home: const HomeScreen(),
      ),
    );
  }
}
