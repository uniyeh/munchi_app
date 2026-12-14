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

Gemini 主模型忙線（503）或太慢時，會自動改用 `GEMINI_FALLBACK_MODEL`（預設 `gemini-flash-lite-latest`）。

金鑰會被編進 App，只適合裝在自己手機 Demo；上架前要改走後端代理（見 ARCHITECTURE.md 第 3 節）。

## 網頁版（介紹頁的線上試玩）

```bash
flutter build web --release --no-web-resources-cdn
```

- 不要帶 `.env`：網頁版是公開的，金鑰會被看到，所以一律用假資料 AI。
- 輸出在 `build/web/`，複製到介紹頁 repo 的 `app/`（可刪掉 `*.symbols`、`*.map`），再把 `index.html` 的 `<base href="/">` 改成 `<base href="./">`。
- 資料庫靠 `web/sqlite3.wasm` 與 `web/drift_worker.js`；網頁版不存照片。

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

Rive 重新匯出後覆蓋 `assets/character.riv`。換了資產檔，按 `R` 不會重新載入：要按 `q` 結束，再重新執行 `flutter run`（或雙擊 `run_munchi.command`）。

小人的 View Model（`Munchi`）：

- Trigger `eat0`、`eat1`、`eat2`：最瘦、中等、最胖。
- Trigger `hit`、`poop`：被砸、拉便便。
- Image `food`：被砸時丟的食物圖，程式會換成 `assets/images/food/` 裡的 PNG。

注意：artboard 背景要透明；`hit`／`poop` 的長度改了，要一起改 `CharacterController.riveReactionLength`。詳見 ARCHITECTURE.md 第 5 節。

長按設定頁最下面的版本號，可以打開 Rive 測試頁，檢查所有動畫屬性。

## 圖片素材

- `assets/images/food/`：被砸時丟的食物圖（256×256 透明 PNG），`source/` 裡是 SVG 原始檔。
- `assets/images/icon/`：App icon 原始檔；iOS 用的各尺寸在 `ios/Runner/Assets.xcassets/AppIcon.appiconset/`。

## 字型

Intel One Mono（SIL Open Font License，授權見 `assets/fonts/OFL.txt`）。
