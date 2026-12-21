# Prism 2.0 · Build 58

## Build 58 · Source edition

Prism is a macOS launcher for Windows games through Wine and Steam on Apple silicon. See [Changes](CHANGELOG.md) and [Compatibility](COMPATIBILITY.md). This tree omits all prebuilt binaries and artwork. On an Apple silicon Mac with macOS 14+, Apple command line tools and Python 3, run the following from the repository root.

```sh
python3 verify56.py
bash check-source.sh
PRISM_CLEAN_TEST=1 bash test.sh
```

These commands compile and test the launcher. Building a playable bundle currently requires verified resources from an existing private app. Run `bash build-local.sh "/path/to/Prism 1.6.1.app"` in a clean checkout. The same command accepts the 2.0 app. Never commit imported assets. See THIRD_PARTY.md and RuntimePatch/source/BUILD.md for provenance and limitations. The Finder kit is private and ad hoc signed.


[繁體中文](README.zh-TW.md)

Private release candidate for Apple silicon. Open Prism and choose Set Up and Open Steam. Approve the macOS Rosetta prompt if needed. Sign in to Steam yourself. Only use trusted software. Existing Steam-140 data stays in place. The Settings export covers Steam remote and PrismClean SaveGames only. Keep separate backups of all other saves. Backups are private.

The launcher checks for a working Intel execution path, verifies pinned Wine and DXMT archives, and stages repairs before swapping runtime folders. Failed graphics modes are remembered per game context. Steam handles supported prerequisite scripts. The PE import check is a heuristic. No automatic game downloads, telemetry or silent license acceptance. No public update server configured.

Use an Apple silicon Mac with macOS 14 or later, Swift, Apple command line tools and Python 3. Run bash test.sh and PRISM_CLEAN_TEST=1 bash test.sh. The source-only edition supports tests and compilation with bash check-source.sh. The full private kit also includes pinned binary inputs and artwork. In that kit run bash package.sh to generate the Finder and source archives. Rosetta is needed to run Wine. Use only trusted games. Wine is not a security sandbox.

## Compatibility and release

See matrix58.csv and RELEASE.md. No Build 58 gameplay certification. Do not publish binary assets before reviewing THIRD_PARTY.md. Source-only contributors can run python3 verify56.py and bash check-source.sh. Maintainers may set PrismReleaseRepository in Info.plist to a reviewed GitHub owner/repo before signing. Update checks are opt-in and link to a stable release without executing it.

## Build 57

Play no longer creates temporary graphics test environments. In Game Settings run the x86 test for DYO or TrackMania (D3D9) or Island Saver (D3D11). Each renderer uses one temporary prefix. Cancel stops remaining checks. Only matching validated results are used during this Prism session. Island Saver may try Unity OpenGL on the next launch after a recorded default D3D11 creation failure with 0x80004005. No gameplay fixes certified.

一般啟動不再建立圖形測試環境。若遊戲未能開啟，請至遊戲設定選擇 x86 測試。手動測試仍可能顯示 Wine 視窗。這次只保留同一工作階段、相符遊戲環境的通過結果。Island Saver 的 OpenGL 候選仍待實玩驗證。後室死亡白屏仍待重現。請勿公開原始紀錄或帳號資料。
