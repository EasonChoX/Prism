#!/bin/bash
set -euo pipefail
cd "${1:-dist}"
base=Prism-3.0-B74
test "$(uname -s)" = Darwin
test ! -e "$base.dmg"
test -s "$base-Inputs.zip"
unzip -tq "$base-Inputs.zip"
unzip -tq "$base-Finder.zip"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/PrismDisk.XXXXXXXX")
mounted=0
cleanup(){
  if [[ "$mounted" == 1 ]]; then hdiutil detach "$tmp/mount" || return 1; fi
  rmdir "$tmp/mount" && rm -rf "$tmp"
}
trap cleanup EXIT
mkdir "$tmp/mount" "$tmp/image"
ditto -x -k "$base-Finder.zip" "$tmp/image"
app="$tmp/image/Prism.app"
verify_app(){
  local plist="$1/Contents/Info.plist"
  test "$(plutil -extract CFBundleIdentifier raw "$plist")" = space.thecgilab.Prism12
  test "$(plutil -extract CFBundleShortVersionString raw "$plist")" = 3.0
  test "$(plutil -extract CFBundleVersion raw "$plist")" = 74
  test "$(lipo -archs "$1/Contents/MacOS/Prism")" = arm64
  codesign --verify --deep --strict "$1"
}
verify_app "$app"
ln -s /Applications "$tmp/image/Applications"
hdiutil create -fs HFS+ -format UDZO -volname "Prism 3.0" -srcfolder "$tmp/image" "$tmp/$base.dmg"
hdiutil verify "$tmp/$base.dmg"
hdiutil attach -readonly -nobrowse -mountpoint "$tmp/mount" "$tmp/$base.dmg"
mounted=1
verify_app "$tmp/mount/Prism.app"
test "$(readlink "$tmp/mount/Applications")" = /Applications
cmp "$app/Contents/MacOS/Prism" "$tmp/mount/Prism.app/Contents/MacOS/Prism"
hdiutil detach "$tmp/mount"
mounted=0
mv "$tmp/$base.dmg" .
unzip -p "$base-Inputs.zip" sources/launcher-and-patches.zip > "$tmp/source.zip"
unzip -tq "$tmp/source.zip"
mv "$tmp/source.zip" "$base-GitHub.zip"
shasum -a 256 "$base.dmg" "$base-Finder.zip" "$base-GitHub.zip" "$base-Inputs.zip" > "$base-SHA256SUMS.txt"
shasum -a 256 -c "$base-SHA256SUMS.txt"
