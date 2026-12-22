# Prism 2.4 • Build 63 • public packaging revision 1 (2026-12-21)

The original launcher and icon are MIT licensed. See LICENSE. Other components retain their own licenses. The matching Prism-2.4-r1-Inputs.zip must accompany the Finder ZIP on the same download page. Extract sources/launcher-and-patches.zip for source, dated change record, patches, license texts and build scripts. See RuntimePatch/source/BUILD.md and runtime63.sh.

* Wine 11.18 winemac.so (LGPL, WINE-LGPL and WINE-NOTICE.md). The Wine tarball and four patches are supplied. Patches include Neutron contributions under their original terms, see NEUTRON-LICENSE.
* DXMT v0.81 (LGPL-2.1-or-later, DXMT-LICENSE and DXMT-LGPL). The three patched x64 DLLs are built from the included DXMT tree with the swapchain patch. The unmodified shader blob matches upstream v0.81 d3d11.dll. Source and original build rules are in dxmt/src/dxmt/dxmt_command.metal and meson.build. See runtime63.sh for extraction and verification. DirectX headers, NVAPI and LLVM-MinGW notices are included in RuntimePatch/source.
* The user obtains Gcenx Wine Devel 11.18 and DXMT v0.81 from upstream at setup. Bootstrap.swift pins download URLs and hashes. The three Wine fallback DLLs stay on the user's machine. Steam is obtained separately from Valve. No games, Apple GPTK, D3DMetal or Sake are bundled.

To modify or replace libraries, edit the source or patches and rebuild using build-local.sh. finish63.sh regenerates hashes for locally built modules. For custom upstream archives update pins and validation data in Bootstrap.swift and build-local.sh as appropriate. No restriction is imposed on modification or reverse engineering for debugging modifications.
