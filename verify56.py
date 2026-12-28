"""Test the probe dispatch and cleanup without touching a real prefix."""
from pathlib import Path
import os, subprocess as sp, tempfile, hashlib, plistlib, re
os.chdir(Path(__file__).resolve().parent)
info=plistlib.loads(Path('Info.plist').read_bytes())
assert (info['CFBundleShortVersionString'],info['CFBundleVersion'])==('3.0','74')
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
    probe64=root/'probe64'
    probe64.write_text("""#!/bin/bash
set -eu
test -z "${WINE_D3D_CONFIG:-}"
test -z "${VK_DRIVER_FILES:-}"
case "$1" in
    *cpu-x86_64.exe) echo arch=64 ;;
    *d3d11-x86_64.exe) test "$2" = 11; echo stage=resize11 HRESULT=0x00000000 ;;
    *) exit 22 ;;
esac
""")
    probe64.chmod(0o700)
    proof=sp.run(['bash','DiagnosticsLab/run-probes.sh',str(probe64),'default','retry64'],
                 env=dict(os.environ,TMPDIR=tmp,VK_DRIVER_FILES='stale',WINE_D3D_CONFIG='old'),
                 stdout=sp.PIPE,text=True,timeout=8,check=True).stdout
    assert proof.splitlines()==['=== default x86_64 cpu ===','arch=64','exit=0',
                                '=== default x86_64 11 ===','stage=resize11 HRESULT=0x00000000','exit=0'],proof
    assert not list(root.glob('prism-lab.*'))
    assert Path('Prism.swift').read_text().count('ArchitectureProbe.run(')==3
    assert 'ArchitectureProbe.run(retry64:true)' in Path('Prism.swift').read_text().split('func prepareLaunch59')[1].split('func dispatchLaunch59')[0]
    assert 'ArchitectureProbe.run(target:api)' in Path('Prism.swift').read_text().split('func prepareLaunch59')[1].split('func dispatchLaunch59')[0]
    print('PASS single prefix per mode, CPU failure isolation and targeted and manual probe')

assert info['CFBundleIdentifier']=='space.thecgilab.Prism12'
for path in [*Path('.').glob('*.swift'),*Path('.').glob('*.sh'),Path('.github/workflows/build.yml')]:
    assert not any(token in path.read_text() for token in ['#if COMMUNITY','-D COMMUNITY','PrismCommunity','SteamIsolation.community']),path
print('PASS single app identity and build checks')

# Keep native launch, update, recommendation and diagnostic versions aligned.
from csv import DictReader
build=info['CFBundleVersion']
for filename,required in {
    "Prism.swift":["PRISM-30-"+build, "3.0 ("+build+")", "build:"+build+","],
    "Next.swift":["build="+build+";date=now", "3.0 ("+build+")"],
    "Core70.swift":["r.build=="+build+","],
    "Panels70.swift":["3.0 ("+build+")"],
    "export.py":["Prism-3.0-B"+build],
    "package.sh":["-B"+build+"$suffix","matrix"+build+".csv","build-kit.sh"],
    "Cloud/worker.mjs":["build:"+build+"}"]
}.items():
    source=Path(filename).read_text()
    for fragment in required: assert fragment in source,(filename,fragment)
with open("matrix"+build+".csv") as matrix:
    rows=list(DictReader(matrix))
    assert len({row['game'] for row in rows})==15 and all('build'+build+'_playtest' in row for row in rows)
print('PASS launcher, diagnostics, update, test matrix, cloud source and archive version')

# Build 74 policy and package checks. This is independent of the macOS UI tests.
import json, sys
with tempfile.TemporaryDirectory() as tmp:
    binary=Path(tmp)/"engine74"
    sp.run(["cc","-std=c11","-pedantic","-Wall","-Wextra","-Werror","EngineTest74.c","-o",binary],check=True)
    sp.run([binary],check=True)
    plist=Path(tmp)/"Info.plist"
    plist.write_bytes(Path("Info.plist").read_bytes())
    for origin in ["http://test.invalid","https://user@stage.invalid","https://stage.invalid/login","https://stage.invalid?test=1"]:
        r=sp.run([sys.executable,'Cloud/configure74.py',plist,origin],stderr=sp.PIPE)
        assert r.returncode!=0 and plist.read_bytes()==Path('Info.plist').read_bytes()
    sp.run([sys.executable,'Cloud/configure74.py',plist,'https://stage.invalid/'],check=True)
    configured=plistlib.loads(plist.read_bytes())
    assert configured['PrismCloudURL']==configured['PrismLoginURL']=='https://stage.invalid'
for f in ['build.sh','check-source.sh','test.sh','smoke69.sh','library-test70.sh']:
    txt=Path(f).read_text()
    assert 'Engine74.h' in txt and ('Login71.swift' in txt or f in ['test.sh','smoke69.sh']),f
assert 'Engine74.h EngineTest74.c' in Path('package.sh').read_text()
app=Path("Prism.swift").read_text()
toolbar=app.split('.toolbar {')[-1].split('var body:some View')[0]
assert 'steamButton74' not in toolbar and 'openSteam71()' not in toolbar and 'showIssue' not in toolbar
detail=Path('Library72.swift').read_text().split('func detail72(')[1].split('func detailNote74')[0]
assert detail.count("steamButton74")==1 and "store.steampowered" not in detail
assert app.count('showIssue=true')==1 and 'prism.settings.report' in app
library=Path('Library72.swift').read_text()
assert 'rosettaTerminal65' not in library and 'if shouldOfferRosettaTerminal74' in library
assert 'var shouldOfferRosettaTerminal74:Bool' in app and 'private var rosettaTerminal65' in app
assert 'phase.stepText74(en)' in library and 'Text(verbatim:stepText)' in library
print('PASS B74 R1 setup view source checks')
assert '.accessibilityIdentifier("prism.game.action")' in Path('Controls71.swift').read_text()
assert hashlib.sha256(Path('DiagnosticsLab/run-probes.sh').read_bytes()).hexdigest() in Path('Environment.swift').read_text()
assert json.loads(Path('Cloud/wrangler.74.example.jsonc').read_text())['vars']['LOGIN_MODE']=='invite'
print('PASS 74 build inputs, service origin validation and launcher control placement')

sidebar=library.split('var sidebar72:some View')[1].split('func canvas72')[0]
assert 'searchField72' in sidebar.split('.safeAreaInset(edge:.top')[1]
assert 'searchField72' not in toolbar and sidebar.count('searchField72')==1
assert 'adding=true' not in library and app.count('adding=true')==toolbar.count('adding=true')==1
assert 'prism.library.add' in toolbar and '.keyboardShortcut("o")' in toolbar
assert 'focusSearch72()}.keyboardShortcut("f")' in app and '.focused($focus72)' in library
assert '.onExitCommand{closeSearch74()}' in library
print('PASS B74 R2 sidebar search, single add action and shortcut wiring')

controls=Path('Controls71.swift').read_text()
steam=controls.split('var steamButton74:some View')[1].split('var steamTools74')[0]
assert 'steamVisible71 == true' in steam and 'confirmStopSteam=true' in steam and 'openSteam71()' in steam
assert '結束 Steam' in steam and '開啟 Steam' in steam and 'running && blocked' in steam
assert 'confirmForce' not in steam and 'if !setup {steamButton74}' in library
action=controls.split('func mainAction71')[1].split('private var steamReady71')[0]
assert '.foregroundStyle(Color.black)' in action and 'Color(red:' not in action
print('PASS B74 R3 Steam button actions, confirmation routing and black game control source checks')

field=library.split('var searchField72:some View')[1].split('var sidebar72:some View')[0]
assert 'searchOverlay74' not in app and 'searchOpen74' not in app+library
assert 'ForEach(matches)' in sidebar and 'let matches=shelf69' in sidebar and 'matches.isEmpty' in sidebar
assert 'Catalog69(query:entry' in app and 'Catalog69(query:query' not in app
assert '.textFieldStyle(.plain)' in field and '.background(' not in field+sidebar
assert 'scope72.filter(unfiltered74' in library and 'else if searching' not in library
print('PASS R6 top sidebar filter, separate Steam lookup and stable detail wiring')
