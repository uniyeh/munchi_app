# Munchi 程式架構

Munchi 是用 Flutter 寫的 iOS App。流程是拍照或打字，由 AI 估算熱量，使用者確認後存成紀錄，畫面上的小人跟著變胖或變瘦。

這份文件說明程式怎麼分層、每一層負責什麼，以及常見的修改要從哪裡下手。

> 圖用 Mermaid 畫，GitHub 和 VS Code 的 Markdown 預覽都會直接顯示成圖。

---

## 1. 分層總覽

```mermaid
flowchart TB
    UI["<b>UI 層</b>　lib/ui/<br/>HomeScreen · CharacterStage · Feed 流程 · RecordsScreen · SettingsScreen<br/>theme · l10n · widgets"]
    STATE["<b>狀態層</b>　lib/state/（ChangeNotifier）<br/>FeedController · CharacterController · JournalController<br/>RecordsController · SettingsController"]
    DATA["<b>資料層</b>　lib/data/<br/>api/ VlmClient 介面（Gemini · Mock）<br/>repositories/ · db/（drift）· device/（相機、照片、CSV）"]
    RIVE["<b>Rive 轉接</b><br/>character/MunchiRive"]
    DOMAIN["<b>領域層</b>　lib/domain/（純 Dart，無 Flutter）<br/>models：FoodItem · Meal · Portion · HealthLevel<br/>rules：Body · Health · Day · Portion"]
    EXT[("<b>外部</b><br/>Gemini API · SQLite · 相機／相簿<br/>Documents/photos · character.riv")]
    ROOT["<b>組裝根</b>　app.dart<br/>AppDependencies：建立實作並注入"]

    ROOT -. 建立 .-> STATE
    ROOT -. 建立 .-> DATA
    UI --> STATE
    UI -. 讀模型 .-> DOMAIN
    STATE --> DOMAIN
    STATE --> DATA
    STATE --> RIVE
    DATA --> DOMAIN
    DATA --> EXT
    RIVE --> EXT

    classDef ui fill:#FCEFC2,stroke:#241F1A,stroke-width:2px,color:#241F1A
    classDef st fill:#E3F1CF,stroke:#241F1A,stroke-width:2px,color:#241F1A
    classDef dm fill:#CFEBD9,stroke:#241F1A,stroke-width:2px,color:#241F1A
    classDef da fill:#FCDDC1,stroke:#241F1A,stroke-width:2px,color:#241F1A
    classDef ex fill:#FFFFFF,stroke:#241F1A,stroke-width:2px,color:#241F1A
    class UI ui
    class STATE st
    class DOMAIN dm
    class DATA,RIVE da
    class EXT,ROOT ex
```

**依賴只能往下。**
- UI 只認得 controller。
- controller 透過介面使用資料層。
- 領域層不依賴任何人。

| 層 | 資料夾 | 負責 | 不可以 |
|---|---|---|---|
| UI | `lib/ui/` | 照設計稿畫畫面、把手勢轉成 controller 呼叫 | 直接碰資料庫、呼叫 API、寫商業規則 |
| 狀態 | `lib/state/` | 保存畫面狀態、串接流程、呼叫資料層 | import `package:flutter/material.dart`、處理版面 |
| 領域 | `lib/domain/` | 資料模型與規則（胖瘦、健康分數、連續天數） | import Flutter、資料庫、http |
| 資料 | `lib/data/` | 與外部溝通：AI、SQLite、相機、檔案 | 知道畫面長什麼樣 |
| 組裝 | `lib/app.dart` | 建立所有實作並注入（唯一知道「用哪個實作」的地方） | — |

---

## 2. 資料夾結構

```
lib/
├── main.dart                     # 進入點：初始化 Rive → 建立依賴 → runApp
├── app.dart                      # 組裝根：AppDependencies + MultiProvider
├── config/
│   └── app_config.dart           # 從 .env（--dart-define）讀設定
├── domain/                       # ── 純 Dart，可單獨測試 ──
│   ├── models/
│   │   ├── food_item.dart        # FoodItem、Portion(S/M/L)、HealthLevel(+2…−2)
│   │   └── meal.dart             # Meal、MealDraft、MealInputType、MealSlot
│   └── rules/
│       ├── body_rules.dart       # 一餐 → 反應（被砸／便便／普通）＋ 新體型
│       ├── health_rules.dart     # 熱量加權的健康分數
│       ├── day_rules.dart        # 依日期分組、連續天數
│       └── portion_rules.dart    # 改份量時換算熱量
├── data/
│   ├── api/                      # ── 外部 AI 連接層（可抽換）──
│   │   ├── vlm_client.dart       # 介面 + 錯誤類型
│   │   ├── vlm_prompt.dart       # 提示詞、JSON schema、解析（各服務商共用）
│   │   ├── gemini_vlm_client.dart
│   │   ├── mock_vlm_client.dart  # 沒金鑰時的假資料
│   │   └── vlm_client_factory.dart
│   ├── db/
│   │   ├── app_database.dart     # drift 資料表定義
│   │   └── app_database.g.dart   # 自動產生（build_runner）
│   ├── repositories/
│   │   ├── meal_repository.dart  # 餐點 CRUD，資料表 ⇄ domain 轉換
│   │   └── settings_repository.dart
│   └── device/
│       ├── photo_picker.dart     # 介面 + image_picker 實作
│       ├── photo_storage.dart    # 照片存檔（只存檔名）
│       └── csv_exporter.dart
├── character/
│   └── munchi_rive.dart          # 載入 .riv、整理 View Model 屬性
├── state/
│   ├── feed_controller.dart      # 記一餐流程狀態機（每次打開 Feed 新建）
│   ├── food_item_editor.dart     # 編輯一道食物的表單狀態（Feed 與紀錄共用）
│   ├── character_controller.dart # 體型階數、反應事件、何時觸發 Rive
│   ├── journal_controller.dart   # 監看所有紀錄，提供今日／每日統計、連續天數
│   ├── records_controller.dart   # 紀錄頁的月份；修改／刪除已存的食物
│   └── settings_controller.dart  # 目標、語言、匯出、清除
└── ui/
    ├── theme/munchi_theme.dart   # 顏色、健康色尺、黑框樣式、字型
    ├── l10n/strings.dart         # 中英文字
    ├── widgets/                  # InkButton、InkCard、HealthDot、DashedBox…
    │   ├── food_edit_form.dart   # 編輯食物表單（Feed 與紀錄共用）
    │   ├── panel_frame.dart      # 遮罩上的大面板
    │   └── confirm_dialog.dart   # 刪除確認框
    └── screens/
        ├── home/                 # 首頁、小人舞台、反應動畫、彩虹便便
        ├── feed/                 # 彈出框外框、四個小框、結果、編輯
        ├── records/              # 紀錄頁、折線圖、單日詳情、修改已存的食物
        ├── settings/
        └── debug/rive_test_page.dart   # 長按設定頁版本號打開
```

---

## 3. 外部連接層（AI）

App 其他地方只認得 `VlmClient` 這個介面，不知道背後是哪一家 AI。

```mermaid
classDiagram
    direction LR
    class VlmClient {
        <<interface>>
        +analyzePhoto(jpeg, language) List~FoodItem~
        +analyzeText(text, language) List~FoodItem~
    }
    class VlmPrompt {
        +forPhoto(language)$
        +forText(text, language)$
        +schema$
        +parse(raw)$ List~FoodItem~
    }
    class GeminiVlmClient
    class MockVlmClient
    class FutureBackendProxyClient {
        之後上架用
    }
    class VlmException {
        +failure: VlmFailure
    }

    VlmClient <|.. GeminiVlmClient
    VlmClient <|.. MockVlmClient
    VlmClient <|.. FutureBackendProxyClient
    GeminiVlmClient ..> VlmPrompt : 共用提示詞與解析
    FutureBackendProxyClient ..> VlmPrompt
    GeminiVlmClient ..> VlmException : 失敗時丟出
```

- **`vlm_prompt.dart`** 放所有服務商共用的部分：
  - 提示詞
  - JSON schema：`portion` 只能是 S／M／L，`health` 只能是五級之一
  - 解析與錯誤分類
- **每個實作只負責「怎麼送出、怎麼拿回文字」。** 換服務商時，提示詞和回傳格式不會跟著走樣。
- **錯誤統一成 `VlmFailure`**（`noFood`、`network`、`badResponse`、`auth`），失敗頁依此顯示原因。
- **`vlm_client_factory.dart`** 依 `VLM_PROVIDER` 挑選實作。沒有金鑰時自動用 `MockVlmClient`，App 照樣能 Demo。

**新增一家 AI（例如 OpenAI，或上架前改走後端代理）：**
1. 新增 `lib/data/api/openai_vlm_client.dart`，`implements VlmClient`，用 `VlmPrompt` 組請求、解析回應。
2. 在 `app_config.dart` 加金鑰欄位。
3. 在 `vlm_client_factory.dart` 加一個 `case 'openai'`。
4. 在 `test/` 加一個像 `gemini_client_test.dart` 的測試（用 `MockClient` 檢查送出的內容）。

畫面和 controller 都不用改。

---

## 4. 狀態與控制

### Controller 一覽

| Controller | 生命週期 | 持有的狀態 | 依賴 |
|---|---|---|---|
| `SettingsController` | 整個 App | 每日目標、語言 | SettingsRepository、MealRepository、CharacterController |
| `JournalController` | 整個 App | 所有餐點（監看資料庫）→ 今日、每日統計、連續天數 | MealRepository |
| `CharacterController` | 整個 App | 體型階數、目前要播的反應 | SettingsRepository、MunchiRive |
| `RecordsController` | 紀錄頁開著時 | 目前看的月份；修改、刪除已存的食物 | JournalController、MealRepository |
| `FeedController` | 每次打開 Feed | 流程步驟、輸入來源、食物草稿、進度 | VlmClient、PhotoPicker、MealRepository |
| `FoodItemEditor` | 編輯一道食物時 | 表單內容（名稱、份量、熱量、健康） | 無；存到哪裡由呼叫者決定 |

- **長壽命的 controller** 在 `AppDependencies.create()` 建立，用 `ChangeNotifierProvider.value` 往下傳。
- **短壽命的 controller** 在頁面或對話框裡用 `ChangeNotifierProvider(create:)` 建立，關掉頁面就自動 `dispose`。
- **畫面取 controller 的方式**：
  - `context.watch<T>()` 或 `context.select<T, R>()` 只讀需要的欄位。
  - 呼叫方法用 `context.read<T>()`。

### 記一餐：從按下 Feed 到小人反應

```mermaid
sequenceDiagram
    autonumber
    actor U as 使用者
    participant UI as Feed 畫面
    participant F as FeedController
    participant P as PhotoPicker
    participant V as VlmClient
    participant R as MealRepository
    participant C as CharacterController
    participant S as CharacterStage（首頁）
    participant Rive as MunchiRive

    U->>UI: Take a photo
    UI->>F: pickPhoto(camera)
    F->>P: pick()
    P-->>F: JPEG bytes
    F->>F: step = analyzing，開始假進度（逼近 90%）
    F->>V: analyzePhoto(bytes, language)
    V-->>F: List<FoodItem>
    F->>F: progress = 100% → 等 0.4 秒 → step = success
    U->>UI: See results → 修改食物 → Feed!
    UI->>F: feed()
    F->>R: add(MealDraft)（寫入 DB、存照片）
    R-->>F: Meal
    F->>C: onMealLogged(meal)
    C->>C: BodyRules.outcome() → 反應＋新體型，存檔
    C-->>S: notify（ReactionEvent）
    UI->>UI: 關閉 Feed 視窗
    S->>S: 0.3 秒後播反應動畫（被砸／便便／開心）
    C->>Rive: 撞擊時間點 fire("eat1")
    R-->>S: 資料庫變動 → JournalController 更新今日熱量
```

### Feed 狀態機

每一步對應設計稿的一個畫面。`FeedStep` 是唯一決定畫面顯示哪個框的值。

```mermaid
stateDiagram-v2
    [*] --> choose
    choose --> analyzing: 拍照／選圖
    choose --> typeText: Type what you ate
    typeText --> choose: Back
    typeText --> analyzing: Analyze
    analyzing --> success: AI 回傳食物
    analyzing --> failed: 沒食物／網路／超時 20 秒
    success --> result: See results
    failed --> analyzing: Try again
    failed --> edit: Type it instead
    result --> edit: 點食物／Add food
    edit --> result: Save／Delete
    edit --> failed: Cancel（從失敗頁進來時）
    edit --> result: Cancel
    result --> [*]: Feed!（存檔）
    result --> [*]: Cancel／✕（丟棄）
    choose --> [*]: ✕
    analyzing --> [*]: Cancel／✕（之後回來的結果丟棄）
```

### 編輯食物：一份表單，兩個地方用

```mermaid
flowchart LR
    Form["FoodEditForm<br/>（畫面）"] --> Editor["FoodItemEditor<br/>名稱／份量換算／熱量／健康"]
    Feed["FeedEditPanel"] -->|"onSave → 存回草稿"| FC["FeedController"]
    Rec["RecordItemEditor<br/>（單日詳情點食物）"] -->|"onSave／onDelete → 寫資料庫"| RC["RecordsController"]
    Feed --> Form
    Rec --> Form
    RC --> Repo["MealRepository<br/>updateItem／deleteItem"]
```

- 份量換算、健康三選一保留 AI 級數等規則只寫在 `FoodItemEditor`，兩邊行為一定一致。
- 從紀錄刪掉一餐的最後一道食物時，整餐（含照片）一起刪掉。
- 修改過去的紀錄不會改變小人體型；首頁與紀錄頁會因為 `JournalController` 監看資料庫而自動更新。

**假進度條**：
- 每 120ms 補上「剩餘距離到 90%」的 6%，先快後慢，永遠停在 90% 以下。
- AI 回來才補到 100%。
- 每次分析都有遞增的 request id，取消或再試一次後，舊的結果會被忽略。

---

## 5. 小人系統

```mermaid
flowchart LR
    Meal["一餐的食物"] --> HR["HealthRules<br/>健康分數（熱量的 1.5 次方加權）"]
    HR -->|"≥ +0.5"| Poop["poop：變瘦一階"]
    HR -->|"≤ −0.5"| Hit["hit：變胖一階"]
    HR -->|其他| Munch["munch：不變"]
    Poop & Hit & Munch --> BR["BodyRules<br/>夾在 0…2"]
    BR --> CC["CharacterController<br/>存 body_level"]
    CC -->|"impactDelay 後"| Rive["Rive trigger<br/>eat0 / eat1 / eat2"]
    CC -->|ReactionEvent| Stage["CharacterStage<br/>Flutter 反應動畫"]
```

- **規則都在 `domain/rules/`。** 門檻和階數在 `body_rules.dart`，加權方式在 `health_rules.dart`。
- **整餐健康分數**：每道菜的權重是「熱量的 1.5 次方」，高熱量的主食影響比較大。例如滷肉飯 520 kcal 配 80、120 kcal 的小菜，主食約佔 85%。想加重或減輕，改 `HealthRules.kcalWeightExponent`（1 = 與熱量成正比）。
- **開機時恢復體型**：`CharacterController.load()` 讀回存檔的階數，觸發對應的 `eatN`，讓 Rive 回到上次的體型。
- **被砸和便便的動作**目前用 Flutter 畫在小人上層（`character_stage.dart`、`rainbow_poop.dart`），因為 `.riv` 裡只有 eat0–eat2。Rive 做好這兩段動畫後，在 `CharacterController.onMealLogged` 觸發對應的 trigger，再把 `_ReactionLayer` 拿掉即可。
- **動畫時間點**：`CharacterController.startDelay` 和 `impactDelay` 控制何時切換體型。這兩個值必須和 `CharacterStage` 動畫的撞擊點一致，改其中一邊時另一邊要一起改。

---

## 6. 資料庫

```mermaid
erDiagram
    meals ||--o{ meal_items : "1 對多（刪除連動）"
    meals {
        int id PK
        datetime eaten_at
        text input_type "photo / text / manual"
        text photo_file "只存檔名"
        text raw_text
    }
    meal_items {
        int id PK
        int meal_id FK
        text name
        text portion "S / M / L"
        int kcal
        int health "−2…+2"
        int ai_health "AI 原判斷"
        bool edited_by_user
        int position
    }
    key_values {
        text key PK "daily_goal_kcal / language / body_level"
        text value
    }
```

- **總熱量和每日健康程度不存**，每次從 `meal_items` 算，避免資料不同步。
- **照片只存檔名。** iOS 更新 App 後容器路徑可能改變，存完整路徑會失效。
- **改資料表的步驟**：
  1. 改 `app_database.dart`。
  2. `schemaVersion` +1，在 `migration` 寫升級步驟。
  3. 執行 `dart run build_runner build` 重新產生 `.g.dart`。

---

## 7. UI 慣例

- **顏色只從 `MunchiColors` 取**，健康色用 `MunchiColors.health(level)` 和 `healthTint(level)`。
- **黑框加位移陰影**統一用 `InkStyle.box()`；可按的元件用 `InkButton`，按下會下沉。
- **文字一律從 `AppStrings.of(context)` 取**，不在畫面裡寫死字串。
  - 新增語言：寫一個 `AppStrings` 子類別。
  - 新增字串：在抽象類別和兩個語言類別各加一行。
- **四個小彈出框**（選擇、打字、分析中、成功／失敗）共用 `PopupFrame`：
  - 位置和大小統一：距頂 168、卡片至少 420 高。
  - 小人頭和右上角的 ✕ 也在這裡。
  - 鍵盤打開時整個框自動往上推。
- **全螢幕半透明遮罩**由 `showGeneralDialog(barrierColor: MunchiColors.scrim)` 提供，擋住下層點擊。

---

## 8. 設定與金鑰

```
.env（不進 git）──flutter run --dart-define-from-file──▶ AppConfig.fromEnvironment()
```

| 鍵 | 說明 | 預設 |
|---|---|---|
| `VLM_PROVIDER` | `gemini` 或 `mock` | `gemini` |
| `GEMINI_API_KEY` | Google AI Studio 的金鑰；空白時自動改用 mock | 空 |
| `GEMINI_MODEL` | 模型名稱 | `gemini-3.6-flash` |

金鑰會編進 App 裡，只適合裝在自己手機 Demo。上架前要改成後端代理，做法見第 3 節「新增一家 AI」。

---

## 9. 測試

```bash
flutter test
```

| 檔案 | 測什麼 |
|---|---|
| `test/domain_rules_test.dart` | 健康分數加權（1.5 次方）、胖瘦規則、份量換算、連續天數（含跨月）、餐別 |
| `test/vlm_prompt_test.dart` | AI 回傳解析、去掉 code fence、沒食物、格式錯誤 |
| `test/gemini_client_test.dart` | Gemini 請求格式（路徑、金鑰標頭、圖片、schema）、HTTP 錯誤分類 |
| `test/meal_repository_test.dart` | 讀回的食物帶 id、修改食物、刪掉最後一道食物時整餐與照片一起刪 |
| `test/feed_controller_test.dart` | 完整記一餐流程（in-memory SQLite）、取消選圖、失敗後手動新增、編輯換算、取消後忽略結果、超時 |

測試能這樣寫，是因為：
- 領域層是純 Dart，可以直接呼叫。
- `VlmClient`、`PhotoPicker`、`PhotoStorage`、資料庫都從建構子注入，測試時換成假的實作。

---

## 10. 常見修改從哪裡下手

| 想改的事 | 檔案 |
|---|---|
| 健康／不健康的門檻、胖瘦階數 | `domain/rules/body_rules.dart` |
| 整餐健康分數的熱量加權 | `domain/rules/health_rules.dart` 的 `kcalWeightExponent` |
| 份量倍率（S 0.7、L 1.4） | `domain/models/food_item.dart` 的 `Portion` |
| 給 AI 的提示詞、回傳欄位 | `data/api/vlm_prompt.dart` |
| 換 AI 服務商 | 新增 `data/api/xxx_vlm_client.dart` ＋ `vlm_client_factory.dart` |
| 分析超時時間 | `config/app_config.dart` |
| 假進度條速度 | `state/feed_controller.dart` 的 `_startFakeProgress` |
| 顏色、字型 | `ui/theme/munchi_theme.dart` |
| 文字、翻譯 | `ui/l10n/strings.dart` |
| 反應動畫 | `ui/screens/home/character_stage.dart` ＋ `CharacterController.impactDelay` |
| 資料表欄位 | `data/db/app_database.dart` → build_runner |
