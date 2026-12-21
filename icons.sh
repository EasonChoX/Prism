#!/bin/bash
set -eu
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
dir="$tmp/Prism.iconset"
mkdir "$dir"
for n in 16 32 128 256 512; do
 sips -z "$n" "$n" "${2:-Prism.png}" --out "$dir/icon_${n}x${n}.png" >/dev/null
 sips -z "$((2*n))" "$((2*n))" "${2:-Prism.png}" --out "$dir/icon_${n}x${n}@2x.png" >/dev/null
done
python3 - "$dir" "$1" <<'PY'
import sys,struct,pathlib
def block(k,b):return k.encode()+struct.pack(">I",len(b)+8)+b
data=b''
for n,a,b in [(16,'icp4','ic11'),(32,'icp5','ic12'),(128,'ic07','ic13'),(256,'ic08','ic14'),(512,'ic09','ic10')]:
 for tag,s in [(a,''),(b,'@2x')]:
  blob=(pathlib.Path(sys.argv[1])/f'icon_{n}x{n}{s}.png').read_bytes()
  assert struct.unpack('>II',blob[16:24])==(n*(2 if s else 1),)*2
  data+=block(tag,blob)
pathlib.Path(sys.argv[2]).write_bytes(block('icns',data))
PY
