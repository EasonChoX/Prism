# Prism 3.0 · Build 74

**[Download Prism.app / 下載應用程式](https://github.com/EasonChoX/Prism/releases/download/v3.0/Prism-3.0-B74-Finder.zip)** · [DMG](https://github.com/EasonChoX/Prism/releases/download/v3.0/Prism-3.0-B74.dmg) · Apple Silicon · macOS 14+ · [Release notes / 版本說明](RELEASE-NOTES.md)

Unzip the Finder ZIP and open Prism.app, or open the DMG and drag Prism to Applications. No compiler is required. Initial setup needs internet access. The app is ad hoc signed and not notarized.

[首次開啟與安全性 / First launch](First-Launch.txt)


[English](README.md) · [繁體中文](README.zh-TW.md) · [Installation](INSTALL.md) · [Licenses](THIRD_PARTY.md)

Prism runs Windows games through Wine and Steam on Apple silicon Macs running macOS 14 or later. One app uses the original Prism preferences and Steam library. Previous PrismCommunity data stays separate and untouched. Close all previous versions before opening Prism.

Build on Apple silicon with Xcode or Command Line Tools (SDK 26.5 recommended), Python 3, Git, GNU Bison 3.8.2, Ninja and Meson 1.10.0. Use a fresh directory without spaces. Downloads verified Wine and DXMT inputs and LLVM-MinGW. Compiles the patched modules, x86/x64 probes, icon and launcher. No previous app required. The base runtime still downloads at first setup.

```sh
brew install bison ninja
python3 -m venv .build/meson
.build/meson/bin/pip install meson==1.10.0
export PATH="$(brew --prefix bison)/bin:$PWD/.build/meson/bin:$PATH"
bash build-local.sh
(cd dist && shasum -a 256 -c Prism-3.0-B74-Finder.sha256)
```

[Release checks / 發布前檢查](RELEASE.md) · [Runtime sources / 元件來源](RuntimePatch/source/BUILD.md)

## Trying Build 74

The MacBuild kit contains the verified components required to build the launcher offline. On Apple silicon, extract the complete folder and run Build-Prism.command with Xcode or Command Line Tools and Python 3 installed. Keep the prior app and a backup of your data. The first runtime installation requires network access.

Select a title in the sidebar. One button handles installation, downloads, launch and stop. Open Steam sits below the cover. Settings contains voluntary reports. More contains Steam management, sorting and local GOG or Epic import. The game menu lets you save a favorite or a local result. Email sign-in is optional and requires a configured service. The supplied pilot endpoint has no public registration.

Read [engine behavior](COMPATIBILITY.md), [release checks](RELEASE.md), [test matrix](matrix74.csv) and [service configuration](Cloud/README.md). This source candidate still needs a native macOS build and real play tests.
