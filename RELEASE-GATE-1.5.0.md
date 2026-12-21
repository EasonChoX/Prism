# Prism 1.5.0 · Build 50 release gate

**Release candidate only; not approved for public distribution.** Do not advertise all Windows games as supported.

| Area | Evidence / status |
|---|---|
| Existing library, Steam prefix, settings | Same bundle ID and paths; no migration deletes game content. |
| Steam download and update status | New bitmask parser, phase-specific counters and regular polling; fixture tests. Steam can write manifests in batches; UI is not an exact real-time speed meter. Live install regression pending. |
| Steam multiple processes | Track PIDs independently; fixture tests. Live external launch/stop regression pending. |
| DYO | WineHQ #60494/#60034 matching WoW64/Rosetta fault (32-bit, read 0x2DC1); confirmed in previous diagnostic session. No validated runtime fix is available in this build. Do not mark compatible. |
| Island Saver | Unity 2018.4.14f1 D3D11CreateDevice E_FAIL (0x80004005), followed by null dereference. No validated fix. |
| Minimal D3D11 probe | Original C source and build/run scripts included; PE32 and PE32+ compiled on this Mac. Attempt to run in temporary prefix blocked by OS sandbox (wineserver bind: Operation not permitted). No device result obtained. |
| POOLS, The Looker, Escape the Backrooms, Gravitas | Previously reported playable; 1.5.0 regression pending. Multiplayer, mouse confinement and white-screen issues not certified fixed. |
| Backends | Wine 11.18 + DXMT 0.81, original WineD3D; no unvalidated DXVK/D3DMetal claims. |
| Cross-device install | Fresh M1/M2/M4 and fresh user account tests pending. |
| Distribution | Existing third-party LGPL binaries and patch/source notes retained for private testing; verify complete corresponding source obligations, license notices and artwork rights before public distribution. Developer ID signing and Apple notarization not performed. |

## Required before publishing as stable
- [ ] Reproduce and validate the upstream WoW64 fix in an isolated runtime, then test DYO.
- [ ] Run both D3D11 probes on the target Mac; compare exact HRESULT across the known runtime configurations and verify Island Saver gameplay.
- [ ] Confirm download/install/update/verify/uninstall state transitions and external start/stop against Steam.
- [ ] Confirm normal gameplay, save reload, fullscreen/window switching, microphone, multiplayer, graphics transitions and regression on previously supported titles.
- [ ] Clean first-run tests on M1/M2/M4 and multiple macOS versions.
- [ ] Complete third-party licensing review and source distribution; establish security contact; sign and notarize the release.
- [ ] Publish source and binary only after the above gates pass. Do not include local logs, credentials or proprietary game files.

## Lab
Build synthetic probes with llvm-mingw using `MINGW_BIN=/path/to/bin bash DiagnosticsLab/build-probes.sh`.
Run on a Mac with normal Wine execution permissions using `bash DiagnosticsLab/run-probes.sh /absolute/path/to/wine/bin/wine gl` or `default`.
This isolates Wine in a temporary prefix; no Steam account or game is required. A passing probe only verifies device creation, not gameplay.

## Build 52 follow-up
- [x] Pointer helper mocked visible-cursor focus capture, F8/Esc release, refocus and termination. Real gameplay unverified.
- [x] Steam connection-manager event summary tested; not a gameplay network profiler.
- [x] Integrated separate 32/64-bit D3D11 test and WoW64 file comparison.
- [ ] Actual test on this execution host returned wineserver bind: Operation not permitted for both architectures; no device result. Run from Prism on target Mac.
- [ ] Upstream WoW64 patch attachment inaccessible; no runtime binary patched or substituted.
- [ ] Verify Backrooms spectator, rollback, pointer behavior and both x86 games before public release.
