# Prism 3.0 · Build 74

**[下載 Prism.app（Finder ZIP）](https://github.com/EasonChoX/Prism/releases/download/v3.0/Prism-3.0-B74-Finder.zip)**　·　[下載 DMG](https://github.com/EasonChoX/Prism/releases/download/v3.0/Prism-3.0-B74.dmg)

解壓縮 Finder ZIP 後，雙擊 Prism.app 即可開啟，無需編譯。

Unzip the Finder ZIP and double-click Prism.app. No developer tools required.

支援 Apple Silicon、macOS 14 以上。請先退出舊版 Prism 和 Steam，備份重要存檔，再開啟新版。若使用 DMG，請將 Prism 拖到「應用程式」後開啟。第一次設定需要網路與 Rosetta 2。

- 在側邊欄即時搜尋本機遊戲，使用 ⌘F 快速聚焦。「＋」可搜尋 Steam 和加入遊戲。
- 在同一個按鈕開始或結束遊戲。Steam 按鈕也會依執行狀態切換。
- PCE 智慧相容性引擎可依遊戲選擇執行設定。相容性依遊戲和硬體而異。
- 在設定中查看診斷與回報選項。使用本機遊戲庫不需要 Prism 帳號。

本版本使用本機臨時簽署，未經 Apple 公證。請核對 Prism-3.0-B74-SHA256SUMS.txt，並確認下載來源。遊戲、Steam 帳號與遊戲授權需自行準備。

## Downloads

- **Prism-3.0-B74.dmg** — Drag Prism to Applications. Apple silicon, macOS 14 or later. Internet and Rosetta 2 required for setup. Ad hoc signed and not notarized.
- Prism-3.0-B74-Finder.zip — Ready-to-open Mac app, also used by the built-in updater.
- Prism-3.0-B74-GitHub.zip — Launcher source, build scripts and GitHub workflow.
- Prism-3.0-B74-Inputs.zip — Corresponding component sources, patches, launcher and license notices.
- Prism-3.0-B74-SHA256SUMS.txt — SHA-256 checksums for the four downloads.

## Verification / 發布驗收

The source checks cover PCE routing, simulated probes, setup logic and component checksums. The packaging script checks the local signature, mounts the DMG read-only and compares its executable with the Finder ZIP. These checks do not certify individual games.

原始碼檢查涵蓋 PCE 路由、模擬偵測、安裝邏輯及元件校驗。建置腳本會驗證本機簽章、唯讀掛載 DMG，並核對兩種下載格式的執行檔。各遊戲仍需實機測試。

Prism is MIT licensed. For third-party licenses and corresponding sources, see Prism-3.0-B74-Inputs.zip and THIRD_PARTY.md.
