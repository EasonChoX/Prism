# Third-party components
Original launcher code is MIT. The private test archive also includes four modified upstream binaries in RuntimePatch and upstream patches/licenses/build notes in RuntimePatch/source. Wine/DXMT are LGPL components; Neutron patch attribution is included. These are not covered by the launcher MIT license.
- Wine 11.18 source: https://dl.winehq.org/wine/source/11.x/wine-11.18.tar.xz
- Gcenx Wine Devel 11.18: https://github.com/Gcenx/macOS_Wine_builds/releases/tag/11.18
- DXMT v0.81: https://github.com/3Shain/dxmt/releases/tag/v0.81
- Neutron: https://github.com/codeWonderland/neutron (pinned commit and licenses in source/BUILD.md)
- Steam: obtained separately from Valve; no games, accounts, saves or Steam installer included.
No Apple GPTK/D3DMetal or Sake runtime included. Before publishing, finish corresponding source distribution, review all upstream terms, naming, icon rights, signing and notarization. This test archive is not a public release.

1.4.1 also includes the unmodified x86_64 Wine dxgi.dll, d3d11.dll and d3d10core.dll from the same SHA-256-pinned Gcenx Wine Devel 11.18 archive, in RuntimePatch/PlainGraphics. These are LGPL Wine components, not launcher MIT code. The corresponding Wine source and upstream attribution are listed above; verify full distribution obligations before any public release.
