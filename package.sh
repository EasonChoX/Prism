#!/bin/bash
set -eu
cd "$(dirname "$0")"
version=$(plutil -extract CFBundleShortVersionString raw Info.plist)
app="Prism.app"
suffix="${PRISM_PACKAGE_SUFFIX:-}"
archive="Prism-$version-B74$suffix"
shasum -a 256 -c COMPONENTS.sha256
test -z "$(find RuntimePatch DiagnosticsLab .github -type l -print)"
python3 verify56.py
bash test.sh
PRISM_CLEAN_TEST=1 bash test.sh
bash build.sh
dir="$PWD"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ditto --norsrc --noextattr -c -k --keepParent "$app" "$tmp/$archive-Finder.zip"
zip -Xq "$tmp/$archive-Finder.zip" First-Launch.txt
unzip -tq "$tmp/$archive-Finder.zip"
mkdir "$tmp/verify"
ditto -x -k "$tmp/$archive-Finder.zip" "$tmp/verify"
codesign --verify --deep --strict "$tmp/verify/$app"
"$tmp/verify/$app/Contents/Helpers/IntelCheck.app/Contents/MacOS/IntelCheck"
cmp "$app/Contents/MacOS/Prism" "$tmp/verify/$app/Contents/MacOS/Prism"
zip -Xqr "$tmp/$archive-source.zip" COMPONENTS.sha256 Cloud/worker.mjs Cloud/bundle72.py Cloud/bundle74.py Cloud/configure74.py Cloud/wrangler.74.example.jsonc Cloud/login.mjs Cloud/console.mjs Cloud/test.mjs Cloud/schema.sql Cloud/wrangler.local.jsonc Cloud/local-test.py Cloud/LoginTest71.swift Cloud/README.md smoke69.sh library-test70.sh matrix69.csv matrix70.csv matrix71.csv matrix72.csv matrix73.csv matrix74.csv Icon63.swift runtime63.sh finish63.sh First-Launch.txt Setup56.swift SetupTests56.swift verify56.py README.zh-TW.md matrix56.csv matrix57.csv matrix58.csv matrix59.csv matrix60.csv matrix61.csv matrix62.csv matrix63.csv INSTALL.md CHANGELOG.md CODE_OF_CONDUCT.md export.py build-local.sh make-dmg.sh RELEASE-NOTES.md build-kit.sh IntelCheck.c helper.sh matrix54.csv matrix55.csv check-source.sh Pointer.c PointerTest.c pointer.py Language.swift Prism.swift Compatibility.swift PCE.swift CompatibilityLab.swift PEGraphics.swift Environment.swift Next.swift Core70.swift Lifecycle71.swift Controls71.swift Library72.swift Login71.swift Control71.c ControlTest71.c Engine74.h EngineTest74.c Studio.swift Panels70.swift Bootstrap.swift BootstrapTest.swift Profiles.swift Info.plist Prism.png LICENSE README.md SECURITY.md CONTRIBUTING.md COMPATIBILITY.md RELEASE.md ACCEPTANCE-1.4.1.md RELEASE-GATE-1.5.0.md THIRD_PARTY.md DiagnosticsLab/cpu.c DiagnosticsLab/cpu-i686.exe DiagnosticsLab/cpu-x86_64.exe DiagnosticsLab/d3d11-probe.c DiagnosticsLab/d3d11-i686.exe DiagnosticsLab/d3d11-x86_64.exe DiagnosticsLab/build-probes.sh DiagnosticsLab/run-probes.sh icons.sh build.sh test.sh offline-test.sh package.sh .gitignore .github RuntimePatch -x '*.DS_Store'
unzip -tq "$tmp/$archive-source.zip"
cp "$tmp/$archive-Finder.zip" "$tmp/$archive-source.zip" "$dir/"

python3 export.py
unzip -tq Prism-3.0-B74-GitHub.zip
