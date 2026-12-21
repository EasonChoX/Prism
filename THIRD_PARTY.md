# Third-party components
Original launcher code is MIT. The private test archive also includes four modified upstream binaries in RuntimePatch and upstream patches/licenses/build notes in RuntimePatch/source. Wine/DXMT are LGPL components; Neutron patch attribution is included. These are not covered by the launcher MIT license.
- Wine 11.18 source: https://dl.winehq.org/wine/source/11.x/wine-11.18.tar.xz
- Gcenx Wine Devel 11.18: https://github.com/Gcenx/macOS_Wine_builds/releases/tag/11.18
- DXMT v0.81: https://github.com/3Shain/dxmt/releases/tag/v0.81
- Neutron: https://github.com/codeWonderland/neutron (pinned commit and licenses in source/BUILD.md)
- Steam: obtained separately from Valve; no games, accounts, saves or Steam installer included.
No Apple GPTK/D3DMetal or Sake runtime included. Before publishing, finish corresponding source distribution, review all upstream terms, naming, icon rights, signing and notarization. This test archive is not a public release.

1.4.1 also includes the unmodified x86_64 Wine dxgi.dll, d3d11.dll and d3d10core.dll from the same SHA-256-pinned Gcenx Wine Devel 11.18 archive, in RuntimePatch/PlainGraphics. These are LGPL Wine components, not launcher MIT code. The corresponding Wine source and upstream attribution are listed above; verify full distribution obligations before any public release.

## 2.4 local builds, 2026-12-21

Icon63.swift and its rendered icon are original MIT assets. No previous icon is used. Wine Mac driver modifications include DXMT integration, flush handling, GL attributes and remote Metal. DXMT includes the swapchain patch and a shader build substitution. See RuntimePatch/source for patch notices, licenses and exact build instructions. DirectX headers and NVAPI source revisions are pinned in runtime63.sh. LLVM-MinGW is a build tool. Review separately the bundled runtime portions and Gcenx build provenance before redistribution.

For a binary release provide the matching library sources, build scripts, changes and notices alongside the binaries. Links to upstream projects alone are not the release package. Verify the Gcenx fallback DLL source match, shader provenance and toolchain notices before release.

The eleven LLVM-MinGW 20260908 notices for LLVM, i686 and x86_64 are retained in RuntimePatch/source/Toolchain-Licenses. The build compares them with the pinned toolchain and verifies their inclusion in both release archives. This does not establish complete corresponding-source or redistribution compliance.
