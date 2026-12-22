#!/bin/bash
set -eu
cd "$(dirname "$0")"
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
version=$(plutil -extract CFBundleShortVersionString raw Info.plist)
target="Prism.app"
app="$stage/$target/Contents"
mkdir -p "$app/MacOS" "$app/Resources"
cp Info.plist "$app/"
test ! -e RuntimePatch/PlainGraphics
cp LICENSE THIRD_PARTY.md "$app/Resources/"
bash helper.sh "$app/Helpers"
ditto --norsrc --noextattr RuntimePatch "$app/Resources/RuntimePatch"
for key in CFBundleName CFBundleDisplayName; do plutil -replace "$key" -string "Prism" "$app/Info.plist"; done
mkdir -p "$app/Resources/DiagnosticsLab"
cp DiagnosticsLab/cpu-i686.exe DiagnosticsLab/cpu-x86_64.exe DiagnosticsLab/run-probes.sh DiagnosticsLab/d3d11-i686.exe DiagnosticsLab/d3d11-x86_64.exe "$app/Resources/DiagnosticsLab/"
python3 pointer.py "$app/Resources/Pointer.exe"
icon=$(plutil -extract CFBundleIconFile raw "$app/Info.plist")
bash icons.sh "$app/Resources/$icon"
test -s "$app/Resources/$icon"
swiftc -sdk "$(xcrun --sdk macosx26.5 --show-sdk-path 2>/dev/null || xcrun --sdk macosx --show-sdk-path)" -target arm64-apple-macosx14.0 -parse-as-library -module-cache-path "${TMPDIR:-/tmp}/lumenmodules" "$PWD/Setup56.swift" "$PWD/Language.swift" "$PWD/Prism.swift" "$PWD/Profiles.swift" "$PWD/Bootstrap.swift" "$PWD/Compatibility.swift" "$PWD/CompatibilityLab.swift" "$PWD/PEGraphics.swift" "$PWD/Environment.swift" -o "$app/MacOS/Prism"
codesign --force --sign - "$stage/$target"
codesign --verify --strict "$stage/$target"
if [ -e "$target" ]; then mv "$target" "$stage/previous.app"; fi
ditto --norsrc --noextattr "$stage/$target" "$target"
touch "$target"
codesign --verify "$target"
cmp "$app/Resources/$icon" "$target/Contents/Resources/$icon"
