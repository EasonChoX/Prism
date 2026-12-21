#!/bin/bash
set -eu
dest="$1/IntelCheck.app"
mkdir -p "$dest/Contents/MacOS"
cat > "$dest/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>space.thecgilab.Prism12.IntelCheck</string>
<key>CFBundleExecutable</key><string>IntelCheck</string>
<key>CFBundleName</key><string>Prism Intel Check</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>63</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
xcrun clang -arch x86_64 -mmacosx-version-min=14.0 IntelCheck.c -o "$dest/Contents/MacOS/IntelCheck"
test "$(lipo -archs "$dest/Contents/MacOS/IntelCheck")" = x86_64
codesign --force --sign - "$dest"
codesign --verify --strict "$dest"
