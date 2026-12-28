#!/bin/bash
# Offline launcher build using the verified, unchanged runtime components.
set -euo pipefail
cd "$(dirname "$0")"
root=$(pwd -P)
if [[ "$(uname -s)" != Darwin || "$(uname -m)" != arm64 ]]; then
  echo '請在 Apple Silicon Mac 的原生終端機執行。Use a native Apple silicon terminal.'
  exit 1
fi
if ! xcrun --find swiftc >/dev/null 2>&1 || ! python3 -V; then
  echo '需要 Xcode Command Line Tools 與 Python 3。安裝指令為 xcode-select --install'
  exit 1
fi
xcrun swiftc --version
xcrun --sdk macosx --show-sdk-version
if [[ ! -f ../Assets/Prism.icns ]]; then
  echo '需要 MacBuild 壓縮檔的 Assets 資料夾。完整原始碼建置請使用 bash build-local.sh。'
  exit 1
fi
tmp=$(mktemp -d "${TMPDIR:-/tmp}/Prism74.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
work="$tmp/source"
mkdir -p "$work"
ditto --norsrc --noextattr "$root" "$work"
ditto --norsrc --noextattr "$root/../Assets" "$work"
cd "$work"
test ! -e Prism.app
test -z "$(find RuntimePatch DiagnosticsLab -type l -print)"
echo "1/3  核對執行元件與來源 · Verify inputs"
shasum -a 256 -c COMPONENTS.sha256
echo "851fc12658ba7c0eb30a10cd668cdf0bfcf60dd30bfb161d961eb9e7055d44f1  Prism.icns" | shasum -a 256 -c -
python3 verify56.py
echo "2/3  編譯 Prism 3.0 (74) · Public · Compile launcher"
PRISM_KIT_ICON=1 bash build.sh
test "$(plutil -extract CFBundleVersion raw Prism.app/Contents/Info.plist)" = 74
test "$(lipo -archs Prism.app/Contents/MacOS/Prism)" = arm64
codesign --verify --deep --strict Prism.app
echo "3/3  打包並驗證 · Package and verify"
archive=Prism-3.0-B74-Finder.zip
ditto --norsrc --noextattr -c -k --keepParent Prism.app "$tmp/$archive"
zip -Xq "$tmp/$archive" First-Launch.txt
unzip -tq "$tmp/$archive"
ditto -x -k "$tmp/$archive" "$tmp/verify"
codesign --verify --deep --strict "$tmp/verify/Prism.app"
cmp Prism.app/Contents/MacOS/Prism "$tmp/verify/Prism.app/Contents/MacOS/Prism"
output=$(mktemp -d "$root/../Output-B74.XXXXXX")
if [[ -n "${PRISM_OUTPUT_RECORD:-}" ]]; then printf '%s\n' "$output" > "$PRISM_OUTPUT_RECORD"; fi
ditto --norsrc --noextattr Prism.app "$output/Prism.app"
codesign --verify --deep --strict "$output/Prism.app"
cp "$tmp/$archive" "$output/"
cd "$output"
shasum -a 256 "$archive" > Prism-3.0-B74-Finder.sha256
echo "Prism 3.0 (74) 已建置，請先退出舊版再開啟。"
echo "$output"
if [[ -z "${PRISM_OUTPUT_RECORD:-}" ]]; then open -R "$output/Prism.app" || true; fi
