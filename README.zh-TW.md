# Prism 2.0 · Build 58

## 2.0 開源準備

純原始碼可編譯啟動器並執行測試。完整可玩 App 仍需要實測包中的資源。請在乾淨目錄執行 `bash build-local.sh "/完整路徑/Prism 1.6.1.app"`，亦支援 2.0。此工具只讀取雜湊符合的資源。勿上傳私人測試包。新版變更請見 CHANGELOG.md。遊戲驗收採用 matrix58.csv，先前結果不代表本版通過。


這是 Apple Silicon Mac 的私人測試候選版。公開發布前仍須審查第三方元件、圖示權利及簽署流程。MIT 適用 Prism 原創程式碼。詳見 THIRD_PARTY.md。

## 首次安裝

在 macOS 14 或以上系統解壓 Finder ZIP，保留原版 App。確認來源後開啟，從遊戲設定選擇繁體中文或英文，按「設定並開啟 Steam」。若 macOS 顯示 Rosetta 安裝提示，依系統要求確認。Prism 會複查 Intel 程式能否執行，再準備 Wine 11.18、DXMT 0.81 和 Windows 版 Steam。請自行登入 Steam。個別遊戲可能要求另行確認前置安裝。請勿停用 macOS 安全機制。Wine 無法隔離惡意程式。

## 設定與復原

結束所有遊戲、Steam 及 Wine 後，可從遊戲設定匯出已知存檔。範圍為 Steam userdata 下的數字遊戲資料夾中的 remote，以及 PrismClean/Saved/SaveGames。請保留其他遊戲的獨立備份。輸出含個人資料，請勿公開。還原時先另存現有資料，再依備份中的 drive_c 相對路徑逐一比對。未提供自動還原。

「檢查並修復執行環境」會校驗核心元件。重建成功後舊版本保留在 Application Support/Prism 下的 RuntimeBackup- 目錄。發現原始檔損壞時請勿直接換回。原有 Steam-140 和設定識別碼沿用。請勿在遊戲進行中切換 App 版本。

## 已知限制

DYO、TrackMania Nations Forever、Island Saver 仍需實測。後室觀戰白屏可在啟動前開啟觀戰診斷，發生時切回 Prism，在診斷中按「標記目前白畫面」。僅擷取該次日誌尾端的分類計數，不擷取螢幕。多人回溯原因未定。

## 建置

完整私人原始碼包使用 Apple Silicon Mac、Apple Command Line Tools 和 Python 3，執行 bash package.sh。精簡版不含圖示與預編譯元件，可用 bash check-source.sh 測試及編譯啟動器。兩者都不含遊戲、個人存檔或 Steam 安裝程式。

## Build 57

Play no longer creates temporary graphics test environments. In Game Settings run the x86 test for DYO or TrackMania (D3D9) or Island Saver (D3D11). Each renderer uses one temporary prefix. Cancel stops remaining checks. Only matching validated results are used during this Prism session. Island Saver may try Unity OpenGL on the next launch after a recorded default D3D11 creation failure with 0x80004005. No gameplay fixes certified.

一般啟動不再建立圖形測試環境。若遊戲未能開啟，請至遊戲設定選擇 x86 測試。手動測試仍可能顯示 Wine 視窗。這次只保留同一工作階段、相符遊戲環境的通過結果。Island Saver 的 OpenGL 候選仍待實玩驗證。後室死亡白屏仍待重現。請勿公開原始紀錄或帳號資料。
