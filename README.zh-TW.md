# Prism 3.0 · Build 74

**[Download Prism.app / 下載應用程式](https://github.com/EasonChoX/Prism/releases/download/v3.0/Prism-3.0-B74-Finder.zip)** · [DMG](https://github.com/EasonChoX/Prism/releases/download/v3.0/Prism-3.0-B74.dmg) · Apple Silicon · macOS 14+ · [Release notes / 版本說明](RELEASE-NOTES.md)

解壓縮 Finder ZIP，雙擊 Prism.app 即可開啟。也可打開 DMG 將 Prism 拖到「應用程式」。首次設定需要網路。此版本只有本機臨時簽章，未經 Apple 公證。

[首次開啟與安全性 / First launch](First-Launch.txt)


[English](README.md) · [繁體中文](README.zh-TW.md) · [Installation](INSTALL.md) · [Licenses](THIRD_PARTY.md)

Prism 在 Apple Silicon Mac 上透過 Wine 和 Steam 執行 Windows 遊戲，最低支援 macOS 14。所有建置使用同一個 Prism.app、原有偏好設定與 Steam 遊戲庫。舊 PrismCommunity 資料保留在原處，不自動合併。開啟前請先退出舊版。

請在 Apple Silicon Mac 使用沒有空格的全新目錄，先安裝 Xcode 或 Command Line Tools（建議 SDK 26.5）、Python 3、Git 和 Homebrew。下列指令會安裝建置工具，下載並驗證上游材料，編譯修改過的 Wine 與 DXMT 模組、診斷工具、圖示和啟動器。無須舊版 Prism。首次設定仍會下載基礎執行環境。

```sh
brew install bison ninja
python3 -m venv .build/meson
.build/meson/bin/pip install meson==1.10.0
export PATH="$(brew --prefix bison)/bin:$PWD/.build/meson/bin:$PATH"
bash build-local.sh
(cd dist && shasum -a 256 -c Prism-3.0-B74-Finder.sha256)
```

[Release checks / 發布前檢查](RELEASE.md) · [Runtime sources / 元件來源](RuntimePatch/source/BUILD.md)
本次修訂於初次設定時在使用者電腦保留 Wine 備用元件。舊版升級可能需要重新設定。未經 Apple 公證。詳見 RELEASE.md。

## Build 74 測試版

已經有 MacBuild 壓縮檔時，先完整解壓，直接執行根目錄的 Build-Prism.command 即可。建置需要 Apple Silicon Mac、Xcode 或 Command Line Tools 與 Python 3。可執行 Test-Prism.command 做本機驗收。建置器會建立新的輸出資料夾，保留舊 App。遊戲庫與使用者偏好沿用原本的資料，升級前請先備份。

- 主視窗保留側邊欄與大封面。選取遊戲後，主按鈕按狀態顯示安裝、查看下載、開始或結束。封面下只留一顆「開啟 Steam」。
- 齒輪內可傳送回報。右鍵選單可收藏、記錄本機測試結果或查看詳細資料。「更多」提供排序、Steam 管理和 GOG／Epic 本機匯入。匯入會搜尋所選資料夾和第一層最多 128 個子資料夾的資訊檔，仍需原本的遊戲檔案及必要的啟動器。
- Wine 和 DXMT 在取消或下載失敗後可接續未完成的封包。安裝前會核對檔案。Steam 安裝程式每次重新取得。
- [智慧相容性引擎](COMPATIBILITY.md) 會依執行檔、架構和測試結果選擇啟動方式。確認實際可玩後，可在遊戲選單記錄成功。效能控制中心可查詢雲端建議。查詢會傳送該遊戲的 Steam 編號。
- 帳號與回報各自獨立，可直接使用本機遊戲庫。舊測試站預設未開放註冊。新服務尚待另外部署，詳見 [雲端設定](Cloud/README.md)。
- 本包尚待 macOS 編譯、原生介面和 [遊戲實測](matrix74.csv)。請勿將模擬測試視為遊戲通過。
