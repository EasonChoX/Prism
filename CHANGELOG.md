# 2.4 · Build 63

Library search shows matches in the main pane, including Steam IDs and local filenames. Clear to return or choose a result without launching. Store search requires an explicit click.

# 2.3.1 · Build 62

One Prism.app using the original private identity, runtime, settings and Steam-140 library. Old Community data is left untouched.

# 2.3 · Build 61

Community and private builds share the byte-pinned patched Wine/DXMT core, Steam arguments, graphics routing and diagnostics. Upgrade existing Community runtime and prior System32 DLLs with verified hashes and backups. No account or save migration. Live Steam login and game tests pending.

# 2.2 · Build 60

Community now builds as Prism.app with a generated icon and a modern SDK requirement. Settings show version and local feedback drafts. Library starts with sidebar visible. No runtime migration.

# 2.1 · Build 59

- Split Swift game launch and sidebar code. Added stable release notifications with manual checks and deferral.
- Added independent Community build and CI test artifact. Private runtime data remains separate.
- 拆分 Swift 啟動及側邊欄程式，加入新版提醒、手動檢查及獨立社群版建置。

# 2.0 · Build 58 · 2026-12-21

- Language selection now lives in Game Settings.
- A white-screen marker uses up to 15 seconds of recently written events (64 KiB cap). Media Foundation failure counters are separate from graphics warnings. No codec is installed.
- Diagnostic summaries redact additional credentials, Windows paths and IPv4 addresses. Raw Wine logs remain private.
- DYO timeout guidance distinguishes a live process from a missing launch.
- Added source export checks and a local app build with pinned resources.
- No new renderer, gameplay certification, or public update feed.
