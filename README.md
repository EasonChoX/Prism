# Prism 2.1 · Build 59

[繁體中文](README.zh-TW.md) · [Installation](INSTALL.md) · [Compatibility](COMPATIBILITY.md) · [Contributing](CONTRIBUTING.md)

Prism launches Windows games through Wine and Steam on Apple silicon Macs. The source edition builds a standalone experimental Community app with a separate library. It uses upstream Wine 11.18 and DXMT 0.81. The private build uses modified components. Game compatibility can differ.

## Build from a clean checkout

Use macOS 14 or later on Apple silicon with Apple command line tools, a SwiftUI-capable SDK and Python 3. Run from the repository root.

```sh
python3 verify56.py
bash check-source.sh
PRISM_CLEAN_TEST=1 bash test.sh
bash build-community.sh
shasum -a 256 -c Prism-2.1-Community.sha256
```

Unzip the resulting Community ZIP. No previous Prism app or private binaries are needed. First setup needs internet, Rosetta and your own Steam login. The Community app omits proprietary artwork, prebuilt graphics probes and local graphics patches. It does not migrate private Steam data. Keep backups. See [release checks](RELEASE.md) for limitations.

Prism checks the latest public stable GitHub release at launch by default. Disable this in Game Settings. No update is installed automatically. Do not post raw logs or account data.

The launcher is MIT licensed. Third-party patches and components retain their own terms. Read [third-party notices](THIRD_PARTY.md) before redistribution.
