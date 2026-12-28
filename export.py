"""Export text sources only, from the package.sh source archive."""
from pathlib import Path
import re,zipfile
root=Path(__file__).resolve().parent
prefix='Prism-3.0-B74'
dest=root/(prefix+'-GitHub.zip')
with zipfile.ZipFile(root/(prefix+'-source.zip')) as z:
    files={}
    for n in z.namelist():
        p=Path(n)
        if n.endswith('/') or p.suffix in {'.dll','.exe','.png','.so'}:continue
        toolchain_notice = p.parent == Path('RuntimePatch/source/Toolchain-Licenses') and p.name in {
            'LLVM-LICENSE.txt',
            *(f'{arch}-{name}' for arch in ('i686', 'x86_64') for name in (
                'COPYING', 'COPYING.MinGW-w64-runtime.txt', 'COPYING.MinGW-w64.txt',
                'COPYING.winpthreads.txt', 'COPYING.winstorecompat.txt')),
        }
        if p.is_absolute() or '..' in p.parts or p.suffix not in {'.jsonc','.mjs','.sql','.sh','.swift','.py','.patch','.yml','.md','.csv','.plist','.h','.c','.sha256'} and not toolchain_notice and p.name not in {'First-Launch.txt','LICENSE','.gitignore','DXMT-LGPL','WINE-LGPL','DXMT-LICENSE','NEUTRON-LICENSE'}:raise ValueError(n)
        data=z.read(n)
        text=data.decode()
        if re.search(r'(?i)BEGIN [A-Z ]*PRIVATE KEY|gh[pousr]_[A-Za-z0-9]{24,}|@icloud\.com|7656119[0-9]{10}',text.replace('76561198012345678','')):raise ValueError(n)
        files[n]=data
    with zipfile.ZipFile(dest,'w',zipfile.ZIP_DEFLATED) as out:
        for n,d in sorted(files.items()):out.writestr(n,d)
print(len(files),'source files')
