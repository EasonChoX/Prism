#!/bin/bash
set -euo pipefail
root=$1
cache=$2
stage=$PWD
mkdir -p kit/RuntimePatch/{PlainGraphics,x86_64-unix,x86_64-windows} kit/DiagnosticsLab
cp "$root"/*.{swift,py,sh,c,md,csv} "$root"/{Info.plist,LICENSE,First-Launch.txt,COMPONENTS.sha256,.gitignore} kit/
cp -R "$root/.github" kit/
cp -R "$root/RuntimePatch/source" kit/RuntimePatch/
cp llvm-mingw-*/LICENSE.TXT kit/RuntimePatch/source/LLVM-NOTICE.md
cp wine-11.18/LICENSE kit/RuntimePatch/source/WINE-NOTICE.md
cp dxmt/include/native/directx/COPYING.MinGW-w64.txt kit/RuntimePatch/source/MINGW-NOTICE.md
cp dxmt/external/nvapi/License.txt kit/RuntimePatch/source/NVAPI-NOTICE.md
cp "$root"/DiagnosticsLab/*.{c,sh} kit/DiagnosticsLab/
cp wine-build/dlls/winemac.drv/winemac.so kit/RuntimePatch/x86_64-unix/
driver=kit/RuntimePatch/x86_64-unix/winemac.so
if codesign -d "$driver" 2>/dev/null; then codesign --remove-signature "$driver"; fi
/usr/bin/strip -S "$driver"
codesign --force --sign - kit/RuntimePatch/x86_64-unix/winemac.so
for dll in d3d11/d3d11 dxgi/dxgi d3d10/d3d10core; do
 x86_64-w64-mingw32-strip -o "kit/RuntimePatch/x86_64-windows/${dll#*/}.dll" "out/src/$dll.dll"
done
tar xf "$cache/wine-devel-11.18-macos-x64.tar.xz" --include '*/lib/wine/x86_64-windows/d3d11.dll' --include '*/lib/wine/x86_64-windows/dxgi.dll' --include '*/lib/wine/x86_64-windows/d3d10core.dll'
cp "Wine Devel.app/Contents/Resources/wine/lib/wine/x86_64-windows/"*.dll kit/RuntimePatch/PlainGraphics/
cd kit
bash DiagnosticsLab/build-probes.sh
python3 - <<'PY'
from pathlib import Path
import hashlib,struct
p=Path('Bootstrap.swift')
s=p.read_text()
rows=[]
for row in Path('COMPONENTS.sha256').read_text().splitlines():
    expected,name=row.split(maxsplit=1)
    f=Path(name)
    compiled=name.startswith('RuntimePatch/x86_64-')
    if compiled and f.suffix=='.dll':
        b=bytearray(f.read_bytes())
        if b[:2]!=b'MZ' or struct.unpack_from('<H',b,struct.unpack_from('<I',b,60)[0]+4)[0]!=0x8664:raise ValueError(name)
        b[64:81]=b'Wine builtin DLL\0'
        f.write_bytes(b)
    actual=hashlib.sha256(f.read_bytes()).hexdigest()
    if compiled:
        if s.count(expected)!=1:raise ValueError(name)
        s=s.replace(expected,actual)
    elif actual!=expected:raise ValueError((name,actual,expected))
    rows.append(actual+'  '+name)
p.write_text(s)
Path('COMPONENTS.sha256').write_text('\n'.join(rows)+'\n')
PY
export PATH="/usr/bin:/bin:/usr/sbin:/sbin:$PATH"
swift -module-cache-path "$PWD/../icon-cache" Icon63.swift
bash package.sh
python3 - <<'PYSCAN'
import os, zipfile, re

home = os.fsencode(os.path.expanduser("~"))
failed = False

with zipfile.ZipFile("Prism-2.4-Finder.zip") as archive:
    for name in archive.namelist():
        data = archive.read(name)
        if home not in data:
            continue
        failed = True
        print("Local home path found in " + name)
        print("Occurrences:", data.count(home))
        for match in re.finditer(rb'[ -~]{4,}', data):
            value = match.group()
            if home in value:
                value = value.replace(home, b"<BUILD_HOME>")
                print("Embedded string:", value[:500].decode("ascii", errors="replace"))

if failed:
    raise SystemExit("Privacy verification failed")
PYSCAN
shasum -a256 Prism-2.4-Finder.zip > Prism-2.4-Finder.sha256
mkdir -p "$root/dist"
cp Prism-2.4-Finder.{zip,sha256} COMPONENTS.sha256 "$root/dist/"
cd "$stage"
mkdir -p sources
cp -L "$cache/wine-11.18.tar.xz" sources/
for dir in dxmt dxmt/include/native/directx dxmt/external/nvapi; do
  git -C "$dir" archive --prefix="$dir/" --format=tar.gz HEAD > "sources/${dir##*/}.tar.gz"
done
cp kit/Prism-2.4-GitHub.zip sources/launcher-and-patches.zip
cp kit/COMPONENTS.sha256 sources/
cp "$root/THIRD_PARTY.md" sources/
(cd sources && shasum -a256 *.gz *.xz *.zip > SHA256SUMS)
zip -0qr Prism-2.4-Inputs.zip sources
cp Prism-2.4-Inputs.zip "$root/dist/"
(cd "$root/dist" && shasum -a256 Prism-2.4-Inputs.zip > Prism-2.4-Inputs.sha256)
