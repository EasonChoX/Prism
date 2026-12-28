# 3.0 · Build 74 R6 · Live library filter

- Pin a plain search field above the sidebar list. Filter only local library entries and keep the selected cover visible. Use Command-F to focus, Escape to clear and Return to select a single match.
- Remove the modal overlay. Keep online Steam lookup inside Add Game.

# 3.0 · Build 74 R5 · Centered game search

- Center the search button below the sidebar list. Show a focused search panel over the middle of the window. Leave the library unchanged until a game is selected. Dismiss with Escape or a click outside the panel.

# 3.0 · Build 74 R4 · Sidebar search

- Remove the footer bar, rounded fill and focus border. Keep the plain search field docked at the bottom. Tint the magnifying glass on focus.

# 3.0 · Build 74 R3 · 2026-12-25 · Steam and game controls

- Use the Steam process state to switch the library button between Open Steam and Quit Steam. Keep the confirmation and active-game checks.
- Use black text and icons for both play and stop. Retain R2 sidebar search and the single toolbar add action.

# 3.0 · Build 74 R2 · 2026-12-25 · Sidebar search

- Pin library search below the sidebar list. Keep Command-F and Escape.
- Keep the toolbar plus button and Command-O as the single add action. The empty library points to the toolbar and still supports drop and import.

# 3.0 · Build 74 R1 · 2026-12-25 · Setup view compilation fix

- Keep the Rosetta Terminal state private to Prism.swift and expose only the display condition.
- Split the setup progress UI into a smaller view and format each localized step label before building the SwiftUI text. Add regression checks for both languages and Terminal visibility.
- Keep the app at Build 74 with the same compatibility engine and runtime components. Native macOS compilation still needs verification.

# 3.0 · Build 74 · 2026-12-25 · Source candidate

- Restore the classic sidebar and cover. Unify the game action and retain one Steam entry below the cover. Move submissions into settings and re-enable favorite sorting.
- Add a portable graphics policy, guarded single retries, cache and context checks, optional cloud priorities and explicit local confirmation. Keep special game launch paths.
- Resume interrupted, hash-pinned runtime downloads and import local GOG or Epic library folders.
- Compile the optional account panel, support verified registration and developer report receipts, and supply isolated tests. Operator setup is separate.
- Preserve the original runtime binaries. Limit alternate x64 recovery tests to CPU and D3D11. Update the probe script integrity pin.

# 3.0 · Build 73 · 2026-12-25 · Source candidate

- Simplify the native sidebar. Restore the last selected game, move advanced controls to the toolbar and preserve earlier favorites in storage.
- Use cached landscape artwork, a single launch action and three status cards. Show the build for past verdicts.
- Show individual environment checks and four setup stages. Recheck an external Rosetta installation and skip installation for a healthy system.
- Prevent the probe watchdog from removing its parent's temporary results. Keep the Wine and DXMT binaries unchanged.
- Include a Mac launcher rebuild path. The existing reporting endpoint is unchanged. See RELEASE.md for pending verification.

# 3.0 · Build 72 · Apple silicon test release

- Welcome new users without adding demo games. Choose covers or rows, see installed games and Steam downloads, and find sorting under the library ellipsis.
- Read connected Steam libraries registered on external volumes. Keep entries when a drive is missing.
- Keep a dated, per-game play verdict and an optional HUD preference. Game launch alone does not establish playability.
- Provide optional reporting to the test Worker. Omit Prism registration, email sign-in and billing from the application.
- Recheck the bundle and signature before offering a saved app copy. Switching copies remains manual.
- Retain Build 71 runtime components. See matrix72.csv for game tests still required.

# 3.0 · Build 71 · Internal Mac test

- Place Steam next to Add. Switch the selected game's action when it starts. Confirm a request to close, match the executable in its Wine environment, and ask separately before forcing a still-matching process to exit.
- Group window owners locally, reuse one floating monitor, and allow selection of a corner. Add 60-second system history and additional controller inputs. Enforce one pointer helper per Wine session.
- Distinguish a blocked graphics probe from a passing test. Keep the Build 70 runtime, library, saves, selected language, search, repair and per-game preferences.
- Compare related reports without automatically marking duplicates. Add a loopback-only Cloud test and optional email verification. First verification creates an account. Future sign-ins use another one-time code. No endpoints are configured in this archive.

# 3.0 · Build 70 · Test build

- Restore removed entries with their UUID, settings and play history. Ignore stale Backrooms placeholders and invalid Steam manifests. Move sorting to the library header and combine tools under More.
- Add live system counters, an optional floating panel, controller testing, per-game performance recovery and hardware-aware presets. Limit overrides to supported direct launches.
- Offer a separate Steam environment per game and keep shared data by default. Add offline Windows folder discovery, local GOG and Epic metadata, dedicated standalone mod toggles and Steam screenshot export.
- Add a Rosetta fallback prompt, global settings, version-aware downloads and verified app copies for manual rollback.
- Minimize log attachments, mask screenshot text and require review. Add optional private object storage and profile validation to the local Cloud prototype. The supplied app has no upload destination.

# 3.0 · Build 69 · Internal alpha

Added optional online Steam search, typo tolerance in local results, favorites, recent play and approximate process time. Added system checks, setup history and explicit consent. Added redacted local reports, screenshot export, matching-save restoration, library shortcuts, controller count, and targeted DXMT performance profiles. Added a local Worker API and console prototype. No remote service enabled. Gameplay remains unverified.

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
