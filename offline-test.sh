#!/bin/bash
set -eu
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
flags=()
if [ "${COMMUNITY:-0}" = 1 ]; then flags=(-D COMMUNITY); fi
swiftc ${flags[@]+"${flags[@]}"} -sdk "$(xcrun --sdk macosx26.5 --show-sdk-path 2>/dev/null || xcrun --sdk macosx --show-sdk-path)" -module-cache-path "$tmp/cache" Setup56.swift Bootstrap.swift Profiles.swift BootstrapTest.swift -o "$tmp/test"
"$tmp/test" "$1" "$tmp/runtime" "$PWD/RuntimePatch"
codesign --verify "$tmp/runtime/wine/bin/wine"
if [ "${PRISM_RUN_WINE:-0}" = 1 ]; then
 "$tmp/runtime/wine/bin/wine" --version
fi
