# Prism 2.4 · Build 63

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
(cd dist && shasum -a 256 -c Prism-2.4-Finder.sha256)
```

[Release checks / 發布前檢查](RELEASE.md) · [Runtime sources / 元件來源](RuntimePatch/source/BUILD.md)
本次修訂於初次設定時在使用者電腦保留 Wine 備用元件。舊版升級可能需要重新設定。未經 Apple 公證。詳見 RELEASE.md。
