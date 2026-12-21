# Prism 2.3.1 · Build 62

[首次開啟與安全性 / First launch](First-Launch.txt)


[English](README.md) · [繁體中文](README.zh-TW.md) · [Installation](INSTALL.md) · [Licenses](THIRD_PARTY.md)

Prism 在 Apple Silicon Mac 上透過 Wine 和 Steam 執行 Windows 遊戲，最低支援 macOS 14。所有建置使用同一個 Prism.app、原有偏好設定與 Steam 遊戲庫。舊 PrismCommunity 資料保留在原處，不自動合併。開啟前請先退出舊版。

檢查原始碼需要 Swift、macOS SDK 26 以上及 Python 3。公開包排除私人圖示和第三方預編譯元件。重建完整 App 需提供可信的 Prism 2.3 Finder 版程式，腳本會核對資源雜湊。

```sh
python3 verify56.py
bash check-source.sh
PRISM_CLEAN_TEST=1 bash test.sh
bash build-local.sh "/path/to/Prism 2.3.app"
```

[Release checks](RELEASE.md)
