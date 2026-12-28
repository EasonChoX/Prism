import assert from 'node:assert/strict'
import {DatabaseSync} from 'node:sqlite'
import {readFileSync} from 'node:fs'
import {Script} from 'node:vm'
import worker from './worker.mjs'
const sqlite=new DatabaseSync(':memory:')
sqlite.exec('PRAGMA foreign_keys=ON;'+readFileSync(new URL('./schema.sql',import.meta.url),'utf8'))
let localFixture=false
const env={ADMIN_TOKEN:crypto.randomUUID(),LIMIT:{limit:()=>({success:true})},DB:{prepare(sql){
 const st=sqlite.prepare(sql)
 let values=[]
 return {bind(...v){values=v.map(x=>x instanceof ArrayBuffer ? new Uint8Array(x) : x);return this},all:()=>({results:st.all(...values)}),first:()=>st.get(...values),run:()=>({meta:st.run(...values)})}
}}}
let n=0
async function call(path,code=200,method='GET',data,admin=false){
 const r=await worker.fetch(new Request((localFixture?'http://127.0.0.1':'https://cloud.invalid')+path,{method,headers:{'Content-Type':'application/json',Authorization:admin?'Bearer '+env.ADMIN_TOKEN:''},body:JSON.stringify(data)}),env)
 assert.equal(r.status,code,path);n++
 return path==='/console'?r.text():r.json()
}
const html=await call('/console')
new Script(html.match(/<script [^>]*>([\s\S]*)<\/script>/)[1])
assert(!html.includes(env.ADMIN_TOKEN))
const root='/admin/reports'
await call(root,401)
const report={kind:'crash',game:'DYO',detail:'Level one',diagnostics:['macOS 27.2.1']}
for(const part of [{cookie:'a'},{game:'a@example.com'},{detail:'authorization: value'},{diagnostics:['token abc']},{kind:'bad'}])await call('/reports',400,'POST',{...report,...part})
const a=await call('/reports',201,'POST',report)
const b=await call('/reports',201,'POST',{...report,kind:'success',game:'Helltaker'})
assert.equal((await call(root+'?q=hell&kind=success',200,'GET',undefined,true))[0].game,'Helltaker')
await call(root+'/'+a.id,401,'PATCH',{state:'closed'})
await call(root+'/'+a.id,400,'PATCH',{state:'fixed'},true)
await call(root+'/'+a.id,400,'PATCH',{state:'duplicate',duplicate:a.id},true)
await call(root+'/'+a.id,200,'PATCH',{state:'duplicate',duplicate:b.id},true)
await call(root+'/'+b.id,400,'PATCH',{state:'duplicate',duplicate:a.id},true)
await call(root+'/'+b.id,200,'PATCH',{state:'fixed',fixed:'3.0'},true)
const compat='/compatibility/1289310'
const profile={build:69,profile:'balanced',result:'playable'}
await call(compat,401,'PUT',profile)
await call(compat,400,'PUT',{...profile,command:'untrusted'},true)
await call(compat,200,'PUT',profile,true)
assert.equal((await call(compat)).profile,'balanced')
await call('/stats',400,'POST',{event:'launch_ok'})
await call('/stats',201,'POST',{event:'launch_ok',consent:true})
assert.equal((await call('/admin/stats',200,'GET',undefined,true))[0].count,1)
await call('/version',404)
env.LATEST_PUBLIC_VERSION='2.5'
await call('/version')
await call(root+'/'+a.id,200,'DELETE',undefined,true)
await call(compat,409,'PUT',{...profile,build:68},true)
await call('/reports',400,'POST',{...report,screenshot:'abcd'})
await call('/reports',503,'POST',{...report,imageConsent:true,screenshot:'abcd'})
env.DB.batch=stmts=>{
 sqlite.exec('BEGIN')
 try{const res=stmts.map(s=>s.run());sqlite.exec('COMMIT');return res}
 catch(e){sqlite.exec('ROLLBACK');throw e}
}
const files=new Map()
env.FILES={get:k=>({body:files.get(k)}),put:(k,b)=>files.set(k,b),delete:k=>files.delete(k)}
const withImage={...report,imageConsent:true,screenshot:'/9j/wAARCAAIAAgDASIAAhEBAxEB/8QAHwAAAQUBAQEBAQEAAAAAAAAAAAECAwQFBgcICQoL/8QAtRAAAgEDAwIEAwUFBAQAAAF9AQIDAAQRBRIhMUEGE1FhByJxFDKBkaEII0KxwRVS0fAkM2JyggkKFhcYGRolJicoKSo0NTY3ODk6Q0RFRkdISUpTVFVWV1hZWmNkZWZnaGlqc3R1dnd4eXqDhIWGh4iJipKTlJWWl5iZmqKjpKWmp6ipqrKztLW2t7i5usLDxMXGx8jJytLT1NXW19jZ2uHi4+Tl5ufo6erx8vP09fb3+Pn6/8QAHwEAAwEBAQEBAQEBAQAAAAAAAAECAwQFBgcICQoL/8QAtREAAgECBAQDBAcFBAQAAQJ3AAECAxEEBSExBhJBUQdhcRMiMoEIFEKRobHBCSMzUvAVYnLRChYkNOEl8RcYGRomJygpKjU2Nzg5OkNERUZHSElKU1RVVldYWVpjZGVmZ2hpanN0dXZ3eHl6goOEhYaHiImKkpOUlZaXmJmaoqOkpaanqKmqsrO0tba3uLm6wsPExcbHyMnK0tPU1dbX2Nna4uPk5ebn6Onq8vP09fb3+Pn6/9sAQwACAgICAgIEAgIEBQQEBAUHBQUFBQcJBwcHBwcJCwkJCQkJCQsLCwsLCwsLDQ0NDQ0NDw8PDw8RERERERERERER/9sAQwEDAwMEBAQHBAQHEgwKDBISEhISEhISEhISEhISEhISEhISEhISEhISEhISEhISEhISEhISEhISEhISEhISEhIS/90ABAAB/9oADAMBAAIRAxEAPwD+f+iiigD/2Q=='}
await call('/reports',400,'POST',{...withImage,screenshot:'abc='})
await call('/reports',400,'POST',{...withImage,screenshot:Buffer.from([255,216,255,225,0,3,1,255,217]).toString('base64')})
await call('/reports',413,'POST',{...withImage,screenshot:'a'.repeat(726000)})
const x=await call('/reports',201,'POST',withImage)
const file=root+'/'+x.id+'/screenshot'
await call(file,401)
await call(file,401,'DELETE')
const download=await worker.fetch(new Request('https://cloud.invalid'+file,{headers:{Authorization:'Bearer '+env.ADMIN_TOKEN}}),env)
assert.equal(download.status,200)
assert.equal(download.headers.get('content-type'),'application/octet-stream')
assert.equal(Buffer.from(await download.arrayBuffer()).toString('base64'),withImage.screenshot)
assert((await call(root,200,'GET',undefined,true)).find(r=>r.id===x.id).attachment>0)
await call(file,200,'DELETE',undefined,true)
assert.equal(files.size,0)
await call(file,404,'GET',undefined,true)
const y=await call('/reports',201,'POST',withImage)
await call(root+'/'+y.id,200,'DELETE',undefined,true)
assert.equal(files.size,0)
const savedFiles=env.FILES
delete env.FILES
env.PILOT_D1='1'
const inline=await call('/reports',201,'POST',withImage)
const photo=root+'/'+inline.id+'/screenshot'
await call(photo,401)
const download72=await worker.fetch(new Request('https://cloud.invalid'+photo,{headers:{Authorization:'Bearer '+env.ADMIN_TOKEN}}),env)
assert.equal(Buffer.from(await download72.arrayBuffer()).toString('base64'),withImage.screenshot)
await call(root+'/'+inline.id,200,'DELETE',undefined,true)
assert.equal(sqlite.prepare('SELECT COUNT(*) AS n FROM pilot_images').get().n,0)
env.FILES=savedFiles
delete env.PILOT_D1
const related=root+'/'+x.id+'/related'
await call(related,401)
const other=await call('/reports',201,'POST',{...report,detail:'Level two'})
const exact=await call('/reports',201,'POST',{...report,game:'dyo'})
const candidates=await call(related,200,'GET',undefined,true)
assert.deepEqual(candidates.map(o=>o.id),[exact.id,other.id])
assert.equal(candidates[0].exact,1)
assert.equal((await call(root+'/'+b.id+'/related',200,'GET',undefined,true)).length,0)
await call(root+'/invalid/related',400,'GET',undefined,true)
for(const detail of ['a@b-c.test','[U:1:42]','STEAM_0:1:23','refresh_token=bad','密碼abc','private_key=bad','passcode:3456'])await call('/reports',400,'POST',{...report,detail})
env.LOCAL_ONLY='1'
await call('/console',403)
delete env.LOCAL_ONLY
const batch=env.DB.batch
env.DB.batch=()=>{throw Error('test failure')}
await call('/reports',500,'POST',withImage)
assert.equal(files.size,0)
env.DB.batch=batch
env.LIMIT.limit=()=>({success:false})
await call('/reports',429,'POST',report)
delete env.LIMIT
await call('/reports',503,'POST',report)
console.log('PASS',n,'local HTTP assertions with SQLite, console JS parse')
// Disposable, memory-only mailbox. No external addresses, network or credentials.
const req='/auth/request',verify='/auth/verify',session='/auth/session'
const mailbox='prism.qa@example.invalid',request={email:mailbox,language:'zh-Hant'}
await call(req,404,'POST',request)
await call(session,404)
await call(verify,404,'POST',{})
localFixture=true
env.LOCAL_ONLY='1'
await call(req,503,'POST',request)
const outbox=[]
Object.assign(env,{LOGIN_MAIL:{send:msg=>{outbox.push(msg)}},LOGIN_SECRET:crypto.randomUUID(),LOGIN_ALLOWED:mailbox,LOGIN_FROM:'prism@example.invalid',LOGIN_LIMIT:{limit:()=>({success:true})}})
const accounts=()=>sqlite.prepare('SELECT count(*) AS n FROM prism_accounts').get().n
const challenge=async(email=mailbox)=>{
 const res=await call(req,201,'POST',{...request,email})
 assert.equal(Object.keys(res).sort().join(','),'challenge,expires')
 const msg=outbox.at(-1)
 assert.equal(msg.to,mailbox)
 const code=msg.text.match(/\b\d{8}\b/)[0]
 const saved=sqlite.prepare('SELECT * FROM login_challenges').get()
 assert(!JSON.stringify(saved).includes(mailbox)&&saved.proof!==code)
 return {challenge:res.challenge,code}
}
async function checkSession(token,method,code){
 const r=await worker.fetch(new Request('http://127.0.0.1'+session,{method,headers:{authorization:'Bearer '+token}}),env)
 assert.equal(r.status,code);n++
 return r.json()
}
await call(req,400,'POST',{...request,email:'bad'})
await call(req,403,'POST',{...request,email:'other@example.invalid'})
const first=await challenge()
assert.equal(accounts(),0)
await call(req,429,'POST',request)
await call(verify,400,'POST',{...first,code:'abc'})
const wrong=o=>({...o,code:o.code==='00000000'?'11111111':'00000000'})
for(let i=0;i<5;i++)await call(verify,401,'POST',wrong(first))
await call(verify,401,'POST',first)
assert.equal(accounts(),0)
const clockBack=()=>sqlite.exec('UPDATE login_challenges SET created=created-61000')
clockBack()
const next=await challenge()
sqlite.exec('UPDATE login_challenges SET expires=0')
await call(verify,401,'POST',next)
assert.equal(accounts(),0)
const active=await challenge()
clockBack()
const replacement=await challenge()
await call(verify,401,'POST',active)
const ok=await call(verify,201,'POST',replacement)
assert(ok.created && ok.uid && ok.token.length===64 && accounts()===1)
assert(!JSON.stringify(sqlite.prepare('SELECT * FROM login_sessions').get()).includes(ok.token))
await call(verify,401,'POST',replacement)
assert.equal((await checkSession(ok.token,'GET',200)).uid,ok.uid)
await call(session,401)
await call(session,401,'GET',undefined,true)
const repeat=await challenge(mailbox.toUpperCase())
const again=await call(verify,201,'POST',repeat)
assert(!again.created && again.uid===ok.uid && again.token!==ok.token && accounts()===1)
async function manage72(t,path,status,method='GET',data){
 const r=await worker.fetch(new Request('http://127.0.0.1/auth/'+path,{method,headers:{Authorization:'Bearer '+t,'Content-Type':'application/json'},body:JSON.stringify(data)}),env)
 assert.equal(r.status,status);n++
 return r.json()
}
await call('/health',503)
env.LIMIT={limit:()=>({success:true})}
assert.equal((await call('/health',200)).build,74)
await manage72('bad','sessions',401)
assert.equal((await manage72(again.token,'sessions',200)).others,1)
assert.equal((await manage72(ok.token,'sessions',200,'DELETE')).others,0)
await checkSession(again.token,'GET',401)
await checkSession(again.token,'DELETE',200)
await checkSession(again.token,'GET',401)
await checkSession(ok.token,'GET',200)
await manage72(ok.token,'account',400,'DELETE',{})
const confirm72={confirmation:'delete-account'}
sqlite.exec('UPDATE login_sessions SET expires=expires-610000')
await manage72(ok.token,'account',403,'DELETE',confirm72)
const signed72=await call(verify,201,'POST',await challenge())
await manage72(signed72.token,'account',200,'DELETE',confirm72)
assert.equal(accounts(),0)
await checkSession(signed72.token,'GET',401)
await checkSession(ok.token,'GET',401)
const test72=await call(verify,201,'POST',await challenge())
sqlite.exec('UPDATE login_sessions SET expires=0')
await checkSession(test72.token,'GET',401)
await checkSession(ok.token,'GET',401)
env.LOGIN_MAIL.send=()=>{throw new Error('delivery failed')}
await call(req,502,'POST',request)
assert.equal(sqlite.prepare('SELECT count(*) AS n FROM login_challenges').get().n,0)
sqlite.exec('UPDATE mail_quota SET sent=8')
await call(req,429,'POST',request)
env.LOGIN_LIMIT.limit=()=>({success:false})
await call(req,429,'POST',request)
console.log('PASS',n,'total local HTTP checks, including verified registration, subsequent login, expiry, resend, lockout and logout')

// Exercise deployed-mode semantics with disposable addresses and in-memory mail only.
localFixture=false
delete env.LOCAL_ONLY
delete env.LOGIN_ALLOWED
env.LOGIN_LIMIT.limit=()=>({success:true})
env.LOGIN_MAIL.send=message=>outbox.push(message)
await call('/auth/status',404)
env.LOGIN_MODE='invite'
await call('/auth/status',503)
env.LOGIN_ALLOWED=mailbox
assert.equal((await call('/auth/status')).mode,'invite')
const outside={email:'another+tester@example.invalid',language:'en'}
await call(req,403,'POST',outside)
delete env.LOGIN_ALLOWED
env.LOGIN_MODE='public'
env.LOGIN_DAILY_LIMIT='2'
assert.equal((await call('/auth/status')).mode,'public')
const liveChallenge=await call(req,201,'POST',outside)
assert.equal(outbox.at(-1).to,outside.email)
assert.equal(accounts(),1)
const reply={challenge:liveChallenge.challenge,code:outbox.at(-1).text.match(/[0-9]{8}/)[0]}
const created=await call(verify,201,'POST',reply)
assert(created.created && created.uid && created.token)
await call(verify,401,'POST',reply)
const authenticated=await worker.fetch(new Request('https://cloud.invalid/auth/session',{headers:{Authorization:'Bearer '+created.token}}),env)
assert.equal((await authenticated.json()).uid,created.uid)
await call(req,201,'POST',{...outside,email:'third@example.invalid'})
const count74=outbox.length
await call(req,429,'POST',{...outside,email:'fourth@example.invalid'})
assert.equal(count74,outbox.length)
const http74=await worker.fetch(new Request('http://cloud.invalid/auth/status'),env)
assert.equal(http74.status,404)
const notices=[]
Object.assign(env,{REPORT_MAIL:{send:msg=>notices.push(msg)},REPORT_TO:'dev@example.invalid',REPORT_FROM:'reports@example.invalid'})
const r74=await call('/reports',201,'POST',withImage)
assert.equal(notices.length,1)
assert.equal(notices[0].to,env.REPORT_TO)
assert(notices[0].text.includes(r74.id))
for(const secret of [report.game,report.detail,report.diagnostics[0],withImage.screenshot,created.token])assert(!JSON.stringify(notices).includes(secret))
sqlite.exec("UPDATE mail_quota SET sent=12 WHERE account='global:notice'")
await call('/reports',201,'POST',report)
assert.equal(notices.length,1)
sqlite.exec("UPDATE mail_quota SET window_start=0 WHERE account='global:notice'")
env.REPORT_MAIL.send=async()=>{throw Error('simulated outage')}
const lostNotice=await call('/reports',201,'POST',report)
assert.equal((await call(root+'?q='+lostNotice.id,200,'GET',undefined,true)).length,1)
const route74={build:74,profile:'prefer-gl32',result:'playable'}
await call(compat,401,'PUT',route74)
await call(compat,400,'PUT',{...route74,build:73},true)
await call(compat,400,'PUT',{...route74,result:'unknown'},true)
await call(compat,400,'PUT',{...route74,profile:'launch-arguments'},true)
await call(compat,400,'PUT',{...route74,path:'not-allowed'},true)
await call(compat,200,'PUT',route74,true)
assert.equal((await call(compat)).profile,'prefer-gl32')
await call(compat,200,'PUT',{...route74,profile:'prefer-vk32'},true)
assert.equal((await call(compat)).profile,'prefer-vk32')
console.log('PASS',n,'HTTP checks including public signup, daily limit and private notification failure handling')
