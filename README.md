# Prism 2.3.1 · Build 62

[首次開啟與安全性 / First launch](First-Launch.txt)


[English](README.md) · [繁體中文](README.zh-TW.md) · [Installation](INSTALL.md) · [Licenses](THIRD_PARTY.md)

Prism runs Windows games through Wine and Steam on Apple silicon Macs running macOS 14 or later. One app uses the original Prism preferences and Steam library. Previous PrismCommunity data stays separate and untouched. Close all previous versions before opening Prism.

Source checks require Swift, macOS SDK 26 or later and Python 3. To package the same app from this source export, supply a trusted existing Prism 2.3 Finder app with matching resources. The export excludes the private icon and compiled third-party inputs.

```sh
python3 verify56.py
bash check-source.sh
PRISM_CLEAN_TEST=1 bash test.sh
bash build-local.sh "/path/to/Prism 2.3.app"
```

[Release checks](RELEASE.md)
