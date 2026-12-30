# 🍅 Tomato Timer 蕃茄鐘

釘在**螢幕最上方、永遠置頂**的蕃茄鐘。用 Flutter 開發，一套程式碼覆蓋
macOS / Windows / iOS / Android / Web。

## 功能

- 🏗️ **專注時蓋台北 101**：藍圖 → 一樓一樓蓋起來，25 分鐘剛好完成 101 樓並亮燈 ✨
- ⏳ **休息時是物理沙漏**：沙粒會流動堆積，滴完自動翻轉一圈
- 點一下小圖可以把置頂橫條**展開成大視圖**（看施工進度和樓層數）
- 🍅 25 分鐘專注 → ☕️ 5 分鐘小歇，每完成 4 輪安排 🌴 15 分鐘長休
- 時長、輪數、自動開始、音效都可以在設定裡調整，並保存到本地
- **桌面版**：迷你置頂橫條釘在螢幕頂端，永遠在最上層
  - 整條可拖曳移動位置
  - 雙擊橫條 = 開始 / 暫停
  - 倒數同步顯示在視窗標題（工作列、Command-Tab 也看得到）
  - 點 ⚙️ 設定時橫條自動展開成面板
- **手機 / Web 版**：置中卡片介面，同一套核心邏輯
- 時間到時橫條會**可愛地閃爍** 🎉（音效預設關閉，想開可在設定打開）
- 今日完成蕃茄數統計，跨天自動重置

## 平台支援

| 平台 | 狀態 | 說明 |
| --- | --- | --- |
| macOS | ✅ 主要目標 | 置頂橫條模式 |
| Windows | ✅ 同一套程式碼 | 置頂橫條模式 |
| iOS / Android | 🧭 可建置 | 卡片介面 |
| Web | 🧭 可建置 | 卡片介面 |
| Linux | 🗺️ Roadmap | 加入 `linux` platform 即可 |

## 開發

```bash
./run.sh          # 啟動（沒建置過會自動建置）
./run.sh build    # 重新建置後啟動
./run.sh stop     # 結束蕃茄鐘

flutter pub get

# 桌面（置頂橫條）
flutter run -d macos
flutter run -d windows

# 手機 / Web（卡片介面）
flutter run -d chrome
flutter run                 # 連接的 iOS / Android 裝置或模擬器

# 測試與檢查
flutter analyze
flutter test

# 打包
flutter build macos
flutter build windows
flutter build apk
flutter build ipa
flutter build web
```

提示音是 `scripts/make_bell.py` 產生的（純 Python stdlib），想換聲音可以改參數重新產生：

```bash
python3 scripts/make_bell.py assets/sounds/bell.wav
```

## 專案結構

```
lib/
├── main.dart                  # App 進入點、視窗初始化、頁面路由
├── models/
│   ├── timer_phase.dart       # 專注 / 小歇 / 長休 階段定義
│   └── pomodoro_config.dart   # 設定（時長、自動開始、音效）
├── state/
│   └── pomodoro_controller.dart  # 核心狀態機（ChangeNotifier）
├── services/
│   ├── window_service.dart    # 置頂橫條視窗管理（桌面限定）
│   ├── alert_service.dart     # 提示音（audioplayers）
│   └── preferences_service.dart  # 設定持久化
└── ui/
    ├── timer_bar.dart         # 桌面：螢幕最上方置頂橫條
    ├── timer_card.dart        # 手機 / Web：卡片介面
    └── settings_panel.dart    # 設定面板
```

## Roadmap

- [ ] macOS 菜單列（menu bar）常駐模式
- [ ] 系統通知中心通知（階段結束推播）
- [ ] Linux 支援
- [ ] iOS / Android 上架設定（圖示、bundle id、權限）
- [ ] 統計頁：每週專注紀錄

## 授權

MIT
