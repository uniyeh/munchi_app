# Munchi

拍照或打字記錄一餐，AI 估算熱量，畫面上的小人會跟著你吃的東西變胖、變瘦、被漢堡砸、拉出彩虹便便。

- iOS，Flutter
- 程式架構、分層與修改指南見 [ARCHITECTURE.md](ARCHITECTURE.md)

## 執行

```bash
cd munchi_app
flutter pub get
open -a Simulator
flutter run --dart-define-from-file=.env
```

也可以直接雙擊上一層的 `run_munchi.command`：它會開模擬器，有 `.env` 時自動帶入。

需要 Flutter 3.50 以上（Dart 3.10+）與 Xcode 27（macOS 26.6 以上）。可以先雙擊上一層的 `setup_ios.command` 檢查環境。

## AI 金鑰

1. 複製 `.env.example` 成 `.env`，在 `GEMINI_API_KEY=` 後面貼上 Google AI Studio 的金鑰。
2. `.env` 已在 `.gitignore`，不會進 git。它是在編譯時帶入，不會被當成 asset 打包。

沒有 `.env` 或金鑰是空的時，App 會改用假資料（MockVlmClient），流程一樣能走完。

金鑰會被編進 App，只適合裝在自己手機 Demo；上架前要改走後端代理（見 ARCHITECTURE.md 第 3 節）。

## 測試

```bash
flutter test
```

## 改了資料表之後

```bash
dart run build_runner build
```

會重新產生 `lib/data/db/app_database.g.dart`。

## 更新小人

Rive 重新匯出後覆蓋 `assets/character.riv`，在 `flutter run` 的終端機按 `R` 完整重啟。

小人的 View Model 至少要有 trigger `eat0`、`eat1`、`eat2`，分別是預設、胖一階、胖兩階。

長按設定頁最下面的版本號，可以打開 Rive 測試頁，檢查所有動畫屬性。

## 字型

Intel One Mono（SIL Open Font License，授權見 `assets/fonts/OFL.txt`）。
