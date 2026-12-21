#!/bin/bash
set -euo pipefail
root=$1
cache=$2
stage=$PWD
mkdir -p kit/RuntimePatch/{PlainGraphics,x86_64-unix,x86_64-windows} kit/DiagnosticsLab
cp "$root"/*.{swift,py,sh,c,md,csv} "$root"/{Info.plist,LICENSE,First-Launch.txt,COMPONENTS.sha256,.gitignore} kit/
cp -R "$root/.github" kit/
cp -R "$root/RuntimePatch/source" kit/RuntimePatch/
# Verify checked-in notices against the exact, hash-verified toolchain.
for arch in i686 x86_64; do
 for notice in COPYING COPYING.MinGW-w64-runtime.txt COPYING.MinGW-w64.txt COPYING.winpthreads.txt COPYING.winstorecompat.txt; do
  cmp "kit/RuntimePatch/source/Toolchain-Licenses/$arch-$notice" llvm-mingw-*/"$arch-w64-mingw32/share/mingw32/$notice"
 done
done
cmp kit/RuntimePatch/source/Toolchain-Licenses/LLVM-LICENSE.txt llvm-mingw-*/LICENSE.TXT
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
python3 - <<'PYNOTICES'
from pathlib import Path
from zipfile import ZipFile
base = Path('RuntimePatch/source/Toolchain-Licenses')
files = sorted(base.iterdir())
assert len(files) == 11 and all(p.is_file() and p.stat().st_size for p in files)
for archive, prefix in [('Prism-2.4-Finder.zip', 'Prism.app/Contents/Resources/'), ('Prism-2.4-GitHub.zip', '')]:
    with ZipFile(archive) as z:
        for p in files:
            assert z.read(prefix + p.as_posix()) == p.read_bytes(), (archive, p)
print('PASS: 11 toolchain notices in both archives')
PYNOTICES
python3 - <<'PYSCAN'
import os, zipfile, re

home = os.fsencode(os.path.expanduser("~"))
upstream = b"/Users/runner/work/llvm-mingw/llvm-mingw"

allowed = {
    upstream,
    upstream + b"/mingw-w64/mingw-w64-crt/build-i686",
    upstream + b"/mingw-w64/mingw-w64-crt/build-x86_64",
}

for filename in (
    "private_typeinfo.cpp",
    "cxa_personality.cpp",
    "fallback_malloc.cpp",
    "cxa_demangle.cpp",
    "demangle/ItaniumDemangle.h",
    "demangle/Utility.h",
):
    allowed.add(
        upstream + b"/llvm-project/libcxxabi/src/"
        + filename.encode()
    )

failed = False
accepted = 0

with zipfile.ZipFile("Prism-2.4-Finder.zip") as archive:
    for name in archive.namelist():
        data = archive.read(name)
        is_runtime = name.startswith((
            "Prism.app/Contents/Resources/RuntimePatch/",
            "Prism.app/Contents/Resources/DiagnosticsLab/",
        )) and name.endswith((".dll", ".exe"))

        if is_runtime:
            for path in sorted(allowed, key=len, reverse=True):
                pattern = re.escape(path) + rb'(?=[\x00\r\n]|$)'
                data, count = re.subn(pattern, b"<UPSTREAM>", data)
                accepted += count

        if name == "Prism.app/Contents/MacOS/Prism":
            data = data.replace(
                rb"(?i)/Users/[^/\s]+",
                b"<PRIVACY_REGEX>"
            )

        if home in data or b"/Users/" in data:
            print("Unexpected home path in:", name)
            failed = True

print("Recognized upstream paths:", accepted)

if failed:
    raise SystemExit("Privacy verification failed")

print("PASS: privacy verification")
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
