#!/bin/bash
set -euo pipefail
root=$1
cache=$2
stage=$PWD
checkout(){
 local src="$1" dest="$2" commit="$3"
 if [ -n "${DXMT_CACHE:-}" ]; then
    src="$DXMT_CACHE${dest#dxmt}"
 fi
 git clone --no-local --no-checkout "$src" "$dest"
 git -C "$dest" checkout --detach "$commit"
 test "$(git -C "$dest" rev-parse HEAD)" = "$commit"
}
checkout https://github.com/3Shain/dxmt.git dxmt ca4f7fb1865e8b5bf4e09026ed1763898b2e6709
test "$(git -C dxmt rev-parse v0.81)" = 70e9c188ab5f8b671ce3e3e73a45d3735ba90270
checkout https://github.com/NVIDIA/nvapi.git dxmt/external/nvapi d08488fcc82eef313b0464db37d2955709691e94
checkout https://github.com/misyltoad/mingw-directx-headers.git dxmt/include/native/directx 9df86f2341616ef1888ae59919feaa6d4fad693d
git -C dxmt apply "$root/RuntimePatch/source/dxmt/cross-process-swapchain.patch"
tar xf "$cache/dxmt-v0.81.tar.gz" v0.81/x86_64-windows/d3d11.dll
python3 - <<'PY'
from pathlib import Path
import hashlib,struct
b=Path('v0.81/x86_64-windows/d3d11.dll').read_bytes()
i=b.find(b'MTLB')
while 0<=i<=len(b)-24:
    blob=b[i:i+struct.unpack_from('<Q',b,i+16)[0]]
    if hashlib.sha256(blob).hexdigest()=='dc61ed7be50531806b8cc53cdbe537237328008ee5c377b4ceeded84a15ba7a6':break
    i=b.find(b'MTLB',i+1)
else:raise ValueError('shader mismatch')
p=Path('dxmt/src/dxmt/meson.build')
p.with_name('dxmt_command.metallib').write_bytes(blob)
s=p.read_text()
p.write_text(s[:s.index('dxmt_shaders_ir =')]+"dxmt_shaders_header = hexdump_generator.process('dxmt_command.metallib')\n\n"+s[s.index('dxmt_lib ='):])
PY
sed 's/-gcc/-clang/g;s/-g++/-clang++/g' dxmt/build-win64.txt >cross.txt
mkdir -p stub/include stub/lib
export CFLAGS="${CFLAGS:-} -ffile-prefix-map=$stage=/prism-build -ffile-prefix-map=$HOME=/build-home"
export CXXFLAGS="${CXXFLAGS:-} -ffile-prefix-map=$stage=/prism-build -ffile-prefix-map=$HOME=/build-home"

meson setup out dxmt --cross-file "$stage/cross.txt" --buildtype release \
  "-Dc_args=['-ffile-prefix-map=$stage=/prism-build','-ffile-prefix-map=$HOME=/build-home']" \
  "-Dcpp_args=['-ffile-prefix-map=$stage=/prism-build','-ffile-prefix-map=$HOME=/build-home']" \
  -Dwine_build_path="$stage/wine-build" -Dnative_llvm_path="$stage/stub"
ninja -j4 -C out src/d3d11/d3d11.dll src/dxgi/dxgi.dll src/d3d10/d3d10core.dll
bash "$root/finish63.sh" "$root" "$cache"
