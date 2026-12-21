"""Test the probe dispatch and cleanup without touching a real prefix."""
from pathlib import Path
import os, subprocess as sp, tempfile, hashlib, plistlib, re
os.chdir(Path(__file__).resolve().parent)
info=plistlib.loads(Path('Info.plist').read_bytes())
assert (info['CFBundleShortVersionString'],info['CFBundleVersion'])==('2.4','63')
for path in Path('.').rglob('*.sh'):
    if '.build' in path.parts: continue
    sp.run(['bash','-n',str(path)],check=True)
if Path('RuntimePatch/x86_64-windows/d3d11.dll').exists():
    for line in Path('COMPONENTS.sha256').read_text().splitlines():
        digest,file=line.split(maxsplit=1)
        assert hashlib.sha256(Path(file).read_bytes()).hexdigest()==digest,file
    print('PASS component checksums')
with tempfile.TemporaryDirectory() as tmp:
    root=Path(tmp)
    for binary,body in [('wineserver','exit 0'),('wine','''set -eu
test -d "$WINEPREFIX"
if [ "$2" = cpu ]; then
    touch "$WINEPREFIX/cpu-ok"
    if [ "$RC" = 42 ]; then exit 42; fi
else
    test -f "$WINEPREFIX/cpu-ok"
fi
test "$WINE_SIMULATE_WRITECOPY" = 1
test "$WINE_D3D_CONFIG" = "renderer=$EXPECTED"
echo arch=32
case "$2" in 9|11) echo "stage=present$2 HRESULT=0x00000000"; exit "$RC";; esac
''')]:
        script=root/binary
        script.write_text('#!/bin/bash\n'+body+'\n')
        script.chmod(0o700)
    for mode,renderer in [('vk32','vulkan'),('gl32','gl')]:
        for api in ['9','11']:
            for rc in ['0','5']:
                result=sp.run(['bash','DiagnosticsLab/run-probes.sh',str(root/'wine'),mode,api],
                    env=dict(os.environ,TMPDIR=tmp,EXPECTED=renderer,RC=rc),
                    stdout=sp.PIPE,text=True,timeout=8,check=True).stdout
                assert result.splitlines()==[f'=== {mode} i686 cpu ===','arch=32','exit=0',
                    f'=== {mode} i686 {api} ===','arch=32',f'stage=present{api} HRESULT=0x00000000','exit='+rc],result
                assert not list(root.glob('prism-lab.*'))
    print('PASS 8 simulated probe dispatch, status and cleanup cases')

    failed=sp.run(['bash','DiagnosticsLab/run-probes.sh',str(root/'wine'),'vk32'],
        env=dict(os.environ,TMPDIR=tmp,EXPECTED='vulkan',RC='42'),
        stdout=sp.PIPE,text=True,timeout=8,check=True).stdout
    assert failed.splitlines()==['=== vk32 i686 cpu ===','exit=42'],failed
    assert not list(root.glob('prism-lab.*'))
    assert Path('Prism.swift').read_text().count('ArchitectureProbe.run(')==1
    assert 'ArchitectureProbe.run(' not in Path('Prism.swift').read_text().split('func runArchitectureProbe')[0]
    print('PASS single prefix per mode, CPU failure isolation and manual-only probe')

assert info['CFBundleIdentifier']=='space.thecgilab.Prism12'
for path in [*Path('.').glob('*.swift'),*Path('.').glob('*.sh'),Path('.github/workflows/build.yml')]:
    assert not any(token in path.read_text() for token in ['#if COMMUNITY','-D COMMUNITY','PrismCommunity','SteamIsolation.community']),path
print('PASS single app identity and build checks')
