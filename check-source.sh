#!/bin/bash
set -eu
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
bash test.sh
swiftc -import-objc-header "$PWD/Engine74.h" -sdk "$(xcrun --sdk macosx26.5 --show-sdk-path 2>/dev/null || xcrun --sdk macosx --show-sdk-path)" -target arm64-apple-macosx14.0 -parse-as-library -module-cache-path "${TMPDIR:-/tmp}/lumenmodules" Setup56.swift Language.swift Prism.swift Profiles.swift Bootstrap.swift Compatibility.swift PCE.swift CompatibilityLab.swift PEGraphics.swift Environment.swift Next.swift Core70.swift Lifecycle71.swift Controls71.swift Login71.swift Library72.swift Studio.swift Panels70.swift -o "$tmp/Prism"
echo "Swift launcher compiled. Runtime assets are not included in this check."
