#!/bin/bash
# Build using only manifest-checked resources from an existing private kit.
set -eu
root=$(cd "$(dirname "$0")" && pwd)
resources=$(cd "${1:?Pass the path to an existing Prism 1.6.1, 2.0 or 2.1 app}/Contents/Resources" && pwd)
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
cd "$root"
test ! -e "Prism 2.1.app" || { echo 'Move the existing output app first'; exit 1; }
cp *.swift *.sh *.py *.c Info.plist COMPONENTS.sha256 "$stage"
mkdir -p "$stage/RuntimePatch" "$stage/DiagnosticsLab"
cp -R RuntimePatch/source "$stage/RuntimePatch/"
cp DiagnosticsLab/run-probes.sh "$stage/DiagnosticsLab/"
cd "$stage"
python3 - "$resources" <<'PY'
import hashlib,sys,pathlib
root=pathlib.Path(sys.argv[1])
for row in pathlib.Path("COMPONENTS.sha256").read_text().splitlines()+["6d5e6af2295bd340bd58847de4c743b27d6acc4445ba2110db9cb1551321dfce  Prism.icns"]:
    digest,name=row.split(maxsplit=1)
    dest=pathlib.Path(name)
    if dest.suffix not in ('.dll','.so','.exe','.icns'):continue
    if dest.is_absolute() or '..' in dest.parts:raise ValueError(name)
    content=(root/name).read_bytes()
    if hashlib.sha256(content).hexdigest()!=digest:raise ValueError(name)
    dest.parent.mkdir(parents=True,exist_ok=True)
    dest.write_bytes(content)
PY
shasum -a 256 -c COMPONENTS.sha256
printf '%s\n' 'cp Prism.icns "$1"' > icons.sh
bash build.sh
ditto --norsrc --noextattr "Prism 2.1.app" "$root/Prism 2.1.app"
