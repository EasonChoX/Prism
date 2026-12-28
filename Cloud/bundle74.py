"""Build one Worker ES module for the dashboard. Use schema.sql to initialize D1."""
from pathlib import Path
base = Path(__file__).resolve().parent
for name in ('console.mjs','login.mjs','worker.mjs'):
    source=(base/name).read_text()
    if name=='worker.mjs':
        source='\n'.join(line for line in source.splitlines() if not line.startswith('import '))
    source=source.replace("export function consolePage","function consolePage").replace("export async function login","async function login")
    print(source)
