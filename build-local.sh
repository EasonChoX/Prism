#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
root=$PWD
cache=${PRISM_CACHE:-$root/.build/cache}
mkdir -p "$cache" .build
cache=$(cd "$cache" && pwd)
stage=$(mktemp -d "$root/.build/run.XXXXXXXX")
echo "$stage"
get(){
 local file="$cache/${1##*/}"
 if ! test -f "$file"; then
   curl -fSL --proto '=https' --proto-redir '=https' --retry 3 "$1" -o "$stage/download"
   echo "$2  $stage/download" | shasum -a256 -c -
   mv "$stage/download" "$file"
 fi
 echo "$2  $file" | shasum -a256 -c -
}
get https://dl.winehq.org/wine/source/11.x/wine-11.18.tar.xz c6282f6d4daecf11f3ab9f9a2b6c598f67be7e28c363ba2cae8a3c44b611e7a4
get https://github.com/mstorsjo/llvm-mingw/releases/download/20260908/llvm-mingw-20260908-ucrt-macos-universal.tar.xz d1dc5d1ecf3a3ced5ed5544c72f1acd0c8e84eb3024d520ecc6b143eec62a149
get https://github.com/3Shain/dxmt/releases/download/v0.81/dxmt-v0.81.tar.gz 476e59eccd974c3dc74510ea8a9d8d923684414ff1a67c3c76d919cc05eccbe3
get https://github.com/Gcenx/macOS_Wine_builds/releases/download/11.18/wine-devel-11.18-macos-x64.tar.xz aa0ea4c82e636ae7bca2076387cb0a5affa26509ad13f119ecd0d62bd7ba6f82
cd "$stage"
tar xf "$cache/wine-11.18.tar.xz"
tar xf "$cache/llvm-mingw-20260908-ucrt-macos-universal.tar.xz"
export PATH="$stage/llvm-mingw-20260908-ucrt-macos-universal/bin:$PATH"
command -v x86_64-w64-mingw32-clang
for patch in dxmt flush-deadlock gl-context-attribs remote-metal; do
 (cd wine-11.18 && patch -F0 -p1 < "$root/RuntimePatch/source/wine/winemac-$patch.patch")
done
mkdir wine-build
(
cd wine-build
export SDKROOT=$(xcrun --sdk macosx26.5 --show-sdk-path 2>/dev/null || xcrun --sdk macosx --show-sdk-path)
export MACOSX_DEPLOYMENT_TARGET=13.0
export CC="/usr/bin/clang -arch x86_64 -isysroot $SDKROOT" OBJC="/usr/bin/clang -arch x86_64 -isysroot $SDKROOT" CXX="/usr/bin/clang++ -arch x86_64 -isysroot $SDKROOT"
../wine-11.18/configure --with-mingw=llvm-mingw --host=x86_64-apple-darwin --enable-archs=i386,x86_64 --disable-tests --without-x --without-freetype --without-gstreamer --without-sdl --without-gnutls --without-cups --without-sane --without-gphoto --without-ffmpeg --without-krb5 --without-netapi --without-pcap --without-usb --without-inotify --without-capi --without-v4l2 --without-wayland
make -j6 dlls/winemac.drv/winemac.so dlls/ntdll/x86_64-windows/libntdll.a dlls/dbghelp/x86_64-windows/libdbghelp.a libs/winecrt0/x86_64-windows/libwinecrt0.a
)
bash "$root/runtime63.sh" "$root" "$cache"
