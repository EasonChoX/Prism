#!/bin/bash
set -eu
cd "$(dirname "$0")"
wine=$1
mode=${2:-default}
test -x "$wine"
case "$mode" in vk32|gl32|gl|default|primary) ;; *) exit 2;; esac
export WINELOADER="$wine" WINESERVER="$(dirname "$wine")/wineserver"
export WINEDLLOVERRIDES='mscoree,mshtml=d;d3d9,d3d11,dxgi,d3d10core,wined3d,winemetal=b'
export WINEDEBUG='-all,err+all,warn+d3d11,warn+dxgi,warn+wined3d,+loaddll'
unset WINEDLLPATH WINEPATH DYLD_LIBRARY_PATH DYLD_INSERT_LIBRARIES CX_APPLEGPTK_LIBD3DSHARED_PATH WINEARCH
if [ "$mode" = gl ]; then export WINE_D3D_CONFIG=renderer=gl; else unset WINE_D3D_CONFIG; fi
arches="i686 x86_64"
apis="cpu 9 11"
if [[ $mode == default && $# -ge 3 && $3 == retry64 ]]; then
    arches=x86_64
    apis="cpu 11"
    export WINEDLLPATH="$(dirname "$wine")/../lib/wine"
    export WINEDLLOVERRIDES="d3d8,d3d9,d3d10core,d3d11,dxgi,wined3d=b;winemetal,mscoree,mshtml,gameoverlayrenderer64,gameoverlayrenderer=d"
    unset VK_ICD_FILENAMES VK_DRIVER_FILES VK_LAYER_PATH VK_INSTANCE_LAYERS DXVK_CONFIG_FILE DXVK_CONFIG DXVK_HUD DXVK_LOG_PATH
fi
if [[ $mode == vk32 || $mode == gl32 ]]; then
    arches=i686
    case "${3:-}" in 9|11) apis="cpu $3";; "") ;; *) exit 2;; esac
    export WINE_SIMULATE_WRITECOPY=1
    export WINEDLLPATH="$(dirname "$wine")/../lib/wine"
    export WINEDLLOVERRIDES="d3d8,d3d9,d3d10core,d3d11,dxgi,wined3d=b;winemetal,mscoree,mshtml,gameoverlayrenderer64,gameoverlayrenderer=d"
    export WINE_D3D_CONFIG=renderer=vulkan
    if [[ $mode == gl32 ]]; then
        export WINE_D3D_CONFIG=renderer=gl
        export WINEDLLOVERRIDES="$WINEDLLOVERRIDES;vulkan-1,winevulkan=d"
    fi
    unset VK_ICD_FILENAMES VK_DRIVER_FILES VK_LAYER_PATH VK_INSTANCE_LAYERS
fi
prefix=$(mktemp -d "${TMPDIR:-/tmp}/prism-lab.XXXXXXXX")
export WINEPREFIX="$prefix"
pid=""
watchdog=""
cleanup() {
    # A fast probe can finish while the watchdog is still inheriting traps.
    # Only the parent shell owns the disposable prefix.
    if [ "$BASH_SUBSHELL" -ne 0 ]; then return 0; fi
    if [ -n "$watchdog" ]; then kill "$watchdog" 2>/dev/null || true; fi
    if [ -n "$pid" ]; then kill "$pid" 2>/dev/null || true; fi
    "$WINESERVER" -k >/dev/null 2>&1 || true
    rm -rf "$prefix"
}
trap cleanup EXIT
trap 'exit 130' INT TERM
for arch in $arches; do
 for api in $apis; do
    echo "=== $mode $arch $api ==="
    program=d3d11; if [ "$api" = cpu ]; then program=cpu; fi
    "$wine" "$PWD/$program-$arch.exe" "$api" >"$prefix/probe.txt" 2>&1 &
    pid=$!
    (
        trap - EXIT
        timer=""
        trap 'if [ -n "$timer" ]; then kill "$timer" 2>/dev/null || true; fi; exit 0' TERM INT
        sleep 45 >/dev/null 2>&1 & timer=$!
        wait "$timer"; timer=""
        kill -TERM "$pid" 2>/dev/null || exit 0
        echo timeout
        sleep 3 >/dev/null 2>&1 & timer=$!
        wait "$timer"; timer=""
        kill -KILL "$pid" 2>/dev/null || true
    ) & watchdog=$!
    rc=0; wait "$pid" || rc=$?
    kill "$watchdog" 2>/dev/null || true
    wait "$watchdog" 2>/dev/null || true
    pid=""; watchdog=""
    grep -Ei '^(pixel=|stage=|arch=|feature=)|wineserver:|Unhandled page fault|using the (opengl|vulkan) renderer|dxmt:|loaddll.*(d3d9|d3d11|dxgi|winemetal|wined3d)\.dll' "$prefix/probe.txt" | tail -200 || true
    echo "exit=$rc"
    if [ "$api" = cpu ] && [ "$rc" != 0 ]; then break; fi
 done
done
