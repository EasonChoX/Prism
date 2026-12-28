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
if [[ -n "${PRISM_SERVICE_URL:-}" ]]; then
  python3 Cloud/configure74.py "$app/Info.plist" "$PRISM_SERVICE_URL"
fi
cat > "$app/Resources/InstallRosetta.command" <<'COMMAND'
#!/bin/bash
exec /usr/sbin/softwareupdate --install-rosetta
COMMAND
chmod 755 "$app/Resources/InstallRosetta.command"
test ! -e RuntimePatch/PlainGraphics
cp LICENSE THIRD_PARTY.md "$app/Resources/"
bash helper.sh "$app/Helpers"
ditto --norsrc --noextattr RuntimePatch "$app/Resources/RuntimePatch"
for key in CFBundleName CFBundleDisplayName; do plutil -replace "$key" -string "Prism" "$app/Info.plist"; done
mkdir -p "$app/Resources/DiagnosticsLab"
cp DiagnosticsLab/cpu-i686.exe DiagnosticsLab/cpu-x86_64.exe DiagnosticsLab/run-probes.sh DiagnosticsLab/d3d11-i686.exe DiagnosticsLab/d3d11-x86_64.exe "$app/Resources/DiagnosticsLab/"
python3 pointer.py "$app/Resources/Pointer.exe"
python3 pointer.py "$app/Resources/Control71.exe" control71
icon=$(plutil -extract CFBundleIconFile raw "$app/Info.plist")
if [ "${PRISM_KIT_ICON:-0}" = 1 ]; then
  cp Prism.icns "$app/Resources/$icon"
else
  bash icons.sh "$app/Resources/$icon"
fi
test -s "$app/Resources/$icon"
swiftc -import-objc-header "$PWD/Engine74.h" -sdk "$(xcrun --sdk macosx26.5 --show-sdk-path 2>/dev/null || xcrun --sdk macosx --show-sdk-path)" -target arm64-apple-macosx14.0 -parse-as-library -module-cache-path "${TMPDIR:-/tmp}/lumenmodules" "$PWD/Setup56.swift" "$PWD/Language.swift" "$PWD/Prism.swift" "$PWD/Profiles.swift" "$PWD/Bootstrap.swift" "$PWD/Compatibility.swift" "$PWD/PCE.swift" "$PWD/CompatibilityLab.swift" "$PWD/PEGraphics.swift" "$PWD/Environment.swift" "$PWD/Next.swift" "$PWD/Core70.swift" "$PWD/Lifecycle71.swift" "$PWD/Controls71.swift" "$PWD/Login71.swift" "$PWD/Library72.swift" "$PWD/Panels70.swift" "$PWD/Studio.swift" -o "$app/MacOS/Prism"
codesign --force --sign - "$stage/$target"
codesign --verify --strict "$stage/$target"
if [ -e "$target" ]; then mv "$target" "$stage/previous.app"; fi
ditto --norsrc --noextattr "$stage/$target" "$target"
touch "$target"
codesign --verify "$target"
cmp "$app/Resources/$icon" "$target/Contents/Resources/$icon"
