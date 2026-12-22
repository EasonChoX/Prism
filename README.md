# Prism 2.4 · Build 63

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
(cd dist && shasum -a 256 -c Prism-2.4-Finder.sha256)
```

[Release checks / 發布前檢查](RELEASE.md) · [Runtime sources / 元件來源](RuntimePatch/source/BUILD.md)

## Public packaging revision 1
See [release notes](RELEASE.md) and [third-party notices](THIRD_PARTY.md). The Wine fallback files are retained locally at setup. Existing users may need to rerun setup. This is an ad hoc signed build without Apple notarization.
