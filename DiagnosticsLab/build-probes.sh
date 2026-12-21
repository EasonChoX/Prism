#!/bin/bash
set -eu
cd "$(dirname "$0")"
for arch in i686 x86_64; do
  "${MINGW_BIN:+$MINGW_BIN/}${arch}-w64-mingw32-clang" -O2 -Wall -Wextra d3d11-probe.c -o "d3d11-$arch.exe" -ld3d11 -ld3d9 -ldxguid -luser32 -Wl,--no-insert-timestamp
  "${MINGW_BIN:+$MINGW_BIN/}${arch}-w64-mingw32-clang" -O2 -Wall -Wextra cpu.c -o "cpu-$arch.exe" -Wl,--no-insert-timestamp
done
