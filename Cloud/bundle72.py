"""Produce the single-module, D1-only pilot entry point for the Cloudflare editor.
Writes JS to stdout. No deployment, secrets, local test mail or login bypass.
"""
from pathlib import Path
import json, sqlite3
base=Path(__file__).resolve().parent
def src(name):
    return (base/name).read_text()
statements=[]
chunk=''
for line in src('schema.sql').splitlines(True):
    chunk+=line
    if sqlite3.complete_statement(chunk):
        statements.append(chunk.strip())
        chunk=''
assert not chunk.strip() and all(s.startswith(('CREATE TABLE IF NOT EXISTS','CREATE INDEX IF NOT EXISTS','CREATE TRIGGER IF NOT EXISTS')) for s in statements)
print(src('console.mjs').replace('export function consolePage','function consolePage'))

worker='\n'.join(l for l in src('worker.mjs').splitlines() if not l.startswith('import '))
start=worker.index('  if(p.startsWith("/auth/"))')
end=worker.index("  if(p==='/console'",start)
worker=worker[:start]+'  if(p.startsWith("/auth/"))return fail(404)\n'+worker[end:]
assert worker.count('export default {')==1 and 'LOGIN_MAIL' not in worker
print(worker.replace('export default {','const handler={'))
print('const tables72='+json.dumps(statements,separators=(',',':'))+';')
print("""
let ready72
async function prepare72(db) {
  const row=await db.prepare("SELECT count(*) AS n FROM sqlite_master WHERE name='remove_prism_identity'").first()
  if(!row.n)await db.batch(tables72.map(sql=>db.prepare(sql)))
}
export default {
  async fetch(req,env,ctx) {
    if(!env.DB)return fail(503)
    try{
      if(!ready72)ready72=prepare72(env.DB)
      await ready72
    }catch{ready72=undefined;return fail(503)}
    return handler.fetch(req,{...env,PILOT_D1:'1'},ctx)
  }
}
""")
