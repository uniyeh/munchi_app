# Munchi（測試版）

目前只有一頁：載入 `assets/character.riv`，自動列出 Rive View Model 的屬性，
trigger 一顆按鈕、number 有 +/-、boolean 有開關，用來確認小人動畫在 App 裡正常。

## 第一次執行（在 Mac 的終端機）

```bash
cd ~/Documents/Claude/Projects/Munchi/munchi_app
flutter create --platforms=ios --org tw.edu.nccu .   # 補齊 iOS 專案檔，不會覆蓋 lib/main.dart
flutter pub get
open -a Simulator                                     # 開 iPhone 模擬器
flutter run
```

## 更新角色

Rive 重新匯出後，覆蓋 `assets/character.riv`，在 `flutter run` 的終端機按 `R`（大寫，完整重啟）。

## 金鑰

之後串 AI 時，金鑰放在 `secrets.json`（已在 `.gitignore`），用
`flutter run --dart-define-from-file=secrets.json` 帶入。
