#!/bin/bash
set -eu
cd "$(dirname "$0")"
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
bundle="Prism Community 2.1.app"
app="$stage/$bundle/Contents"
mkdir -p "$app/MacOS" "$app/Resources"
cp Info.plist "$app/"
plutil -remove CFBundleIconFile "$app/Info.plist"
plutil -replace CFBundleIdentifier -string space.thecgilab.PrismCommunity "$app/Info.plist"
for k in CFBundleName CFBundleDisplayName; do plutil -replace "$k" -string "Prism Community 2.1" "$app/Info.plist"; done
bash helper.sh "$app/Helpers"
python3 pointer.py "$app/Resources/Pointer.exe"
swiftc -D COMMUNITY -sdk "$(xcrun --sdk macosx26.5 --show-sdk-path 2>/dev/null || xcrun --sdk macosx --show-sdk-path)" -target arm64-apple-macosx14.0 -parse-as-library -module-cache-path "${TMPDIR:-/tmp}/lumenmodules" Setup56.swift Language.swift Prism.swift Profiles.swift Bootstrap.swift Compatibility.swift CompatibilityLab.swift PEGraphics.swift Environment.swift -o "$app/MacOS/Prism"
codesign --force --sign - "$stage/$bundle"
codesign --verify --deep --strict "$stage/$bundle"
ditto --norsrc --noextattr -c -k --keepParent "$stage/$bundle" "$stage/community.zip"
mkdir "$stage/check"
ditto -x -k "$stage/community.zip" "$stage/check"
codesign --verify --deep --strict "$stage/check/$bundle"
mv "$stage/community.zip" Prism-2.1-Community.zip
shasum -a 256 Prism-2.1-Community.zip > Prism-2.1-Community.sha256
