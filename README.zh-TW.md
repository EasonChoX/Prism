# Prism 2.1 · Build 59

[English](README.md) · [安裝](INSTALL.md) · [相容性](COMPATIBILITY.md)

Prism 讓 Apple Silicon Mac 透過 Wine 和 Steam 執行 Windows 遊戲。社群版採用原版 Wine 11.18 和 DXMT 0.81，與既有私人測試版分開存放。兩版相容性可能不同。

## 從原始碼建置

請在 macOS 14 以上的 Apple Silicon Mac 安裝 Apple 命令列工具、支援 SwiftUI 的 SDK 和 Python 3，於專案根目錄執行下列指令。

```sh
python3 verify56.py
bash check-source.sh
PRISM_CLEAN_TEST=1 bash test.sh
bash build-community.sh
shasum -a 256 -c Prism-2.1-Community.sha256
```

社群版不需要舊版 App，未內含私人圖示、預編譯圖形診斷程式及修改版圖形元件。首次設定仍需連網、Rosetta 和個人 Steam 帳號。社群版不會匯入舊版遊戲資料，請保留舊版和存檔。原創啟動器採 MIT，第三方元件及修補檔遵循各自授權，詳見 THIRD_PARTY.md。
