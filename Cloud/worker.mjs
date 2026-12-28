// D1 binding DB. ADMIN_TOKEN must be a separate high-entropy Worker secret.
// No cross-origin API, no cookies, no client-side storage of operator credentials.
import {consolePage} from './console.mjs'
import {login} from "./login.mjs"
const kinds=['success','launch','crash','display','input','audio','network','other']
const states=['new','investigating','fixed','duplicate','closed']
const uuid=/^[a-f0-9]{8}-[a-f0-9]{4}-4[a-f0-9]{3}-[89ab][a-f0-9]{3}-[a-f0-9]{12}$/
const version=/^\d{1,3}\.\d{1,3}(?:\.\d{1,3})?$/
const headers={'cache-control':'no-store','x-content-type-options':'nosniff','referrer-policy':'no-referrer','content-security-policy':"default-src 'none'; frame-ancestors 'none'"}
const json=(data,status=200)=>Response.json(data,{status,headers})
const fail=status=>json({error:status},status)
async function body(req,max=24576) {
  if(req.headers.get('content-type')?.split(';')[0]!=='application/json')throw 415
  if(Number(req.headers.get('content-length'))>max)throw 413
  let text='',size=0
  const decoder=new TextDecoder('utf-8',{fatal:true,ignoreBOM:false})
  if(!req.body)throw 400
  const reader=req.body.getReader()
  while(true){
    const {done,value}=await reader.read()
    if(done)break
    size+=value.length
    if(size>max){await reader.cancel();throw 413}
    text+=decoder.decode(value,{stream:true})
  }
  try {const b=JSON.parse(text+decoder.decode());if(b && typeof b==='object'&&!Array.isArray(b))return b}catch{}
  throw 400
}
const only=(b,keys)=>Object.keys(b).every(k=>keys.includes(k))
const safe=(s,n)=>typeof s==='string'&&s.trim().length>0&&s.length<=n&&
 !/(?:[\x00-\x08\x0b\x0c\x0e-\x1f]|@[a-z0-9.-]+\.|https?:\/\/|[\\/]users[\\/]|\b(?:authorization|bearer|cookie|password|token|secret|(?:access|refresh|auth)[_-]?token|api[ _-]?key|sessionid|passcode|passwd|pwd|private_key|steamloginsecure)\b|密碼|權杖|帳號|信箱|驗證碼|STEAM_[0-5]:[01]:\d+|\[U:1:\d+\]|7656119\d{10}|\b(?:\d{1,3}\.){3}\d{1,3}\b|[a-z0-9_+-]{32,})/i.test(s)
async function authorized(req,env){
  if(!env.ADMIN_TOKEN || env.ADMIN_TOKEN.length<32)return false
  const encoder=new TextEncoder()
  const hash=async s=>new Uint8Array(await crypto.subtle.digest('SHA-256',encoder.encode(s)))
  const a=await hash(req.headers.get('Authorization')||''),b=await hash('Bearer '+env.ADMIN_TOKEN)
  let diff=0
  for(let i=0;i<a.length;i++)diff|=a[i]^b[i]
  return diff===0
}
function decodeJPEG(data){
  if(typeof data!=='string'||data.length>699052||!/^[A-Za-z0-9+/]+={0,2}$/.test(data))throw 400
  let raw
  try{raw=atob(data)}catch{throw 400}
  if(raw.length>524288)throw 413
  const b=Uint8Array.from(raw,c=>c.charCodeAt(0))
  if(b[0]!==255||b[1]!==216||b.at(-2)!==255||b.at(-1)!==217)throw 400
  let frame=false
  for(let i=2;i+4<b.length;){
    if(b[i]!==255)throw 400
    const tag=b[i+1],len=(b[i+2]<<8)+b[i+3]
    if(len<2||i+len+2>b.length)throw 400
    if(tag===218 && frame && len>=8 && i+len+4<b.length)return b
    if(![192,194,196,219,221,224].includes(tag))throw 400
    if(tag===224 && (len!==16||raw.slice(i+4,i+9)!=='JFIF\0'))throw 400
    if(tag===192||tag===194){
      const w=b[i+7]*256+b[i+8],h=b[i+5]*256+b[i+6]
      if(len<11||frame||!w||!h||Math.max(w,h)>1600)throw 400
      frame=true
    }
    i+=len+2
  }
  throw 400
}
// Send only the new report identifier to an operator-configured mailbox.
// Notification failure must not turn an accepted submission into a duplicate.
async function receipt74(id,env,ctx){
  if(env.REPORT_TO && env.REPORT_FROM && env.REPORT_MAIL){
    const notify=async()=>{
      const now=Date.now()
      const quota=await env.DB.prepare("INSERT INTO mail_quota(account,window_start,sent) VALUES('global:notice',?,1) ON CONFLICT(account) DO UPDATE SET sent=CASE WHEN window_start<=? THEN 1 ELSE sent+1 END,window_start=CASE WHEN window_start<=? THEN ? ELSE window_start END WHERE sent<12 OR window_start<=?").bind(now,now-3600000,now-3600000,now,now-3600000).run()
      if(!quota.meta.changes)return
      await env.REPORT_MAIL.send({from:env.REPORT_FROM,to:env.REPORT_TO,subject:'Prism · 新的遊戲回報',text:'回報編號 '+id+'。請登入 Prism 管理後台查看。'})
    }
    const task=notify().catch(()=>console.warn('Prism report notification failed'))
    if(ctx?.waitUntil)ctx.waitUntil(task)
    else await task
  }
  return json({id},201)
}
async function route(req,env,ctx) {
  const url=new URL(req.url),p=url.pathname,m=req.method,db=env.DB
  if(env.LOCAL_ONLY==='1' && !['127.0.0.1','localhost','[::1]'].includes(url.hostname))return fail(403)
  if(req.headers.has('origin') && req.headers.get('origin')!==url.origin)return fail(403)
  if(p==='/health'&&m==='GET'){
    const rows=await db.prepare("SELECT count(*) AS n FROM sqlite_master WHERE name IN ('reports','attachments','prism_accounts','login_sessions','mail_quota','login_challenges','pilot_images','remove_prism_identity','metrics','compatibility')").first()
    if(rows.n!==10 || !env.LIMIT)return fail(503)
    return json({service:'Prism',build:74})
  }
  if(p.startsWith("/auth/")){
    if(env.LOCAL_ONLY!=='1' && (!['public','invite'].includes(env.LOGIN_MODE)||url.protocol!=='https:'))return fail(404)
    if(p==='/auth/status' && m==='GET'){
      const mode=env.LOCAL_ONLY==='1'?'invite':env.LOGIN_MODE
      if(!env.DB||!env.LOGIN_LIMIT||!env.LOGIN_MAIL||!env.LOGIN_FROM||!env.LOGIN_SECRET||env.LOGIN_SECRET.length<32||env.LOGIN_SECRET===env.ADMIN_TOKEN||(mode==='invite'&&!env.LOGIN_ALLOWED))return fail(503)
      return json({mode})
    }
    return login(req,env,{body,only,json,fail})
  }
  if(p==='/console' && m==='GET'){
    if(!env.ADMIN_TOKEN || env.ADMIN_TOKEN.length<32)return fail(401)
    const nonce=crypto.randomUUID()
    return new Response(consolePage(nonce),{headers:{...headers,'content-type':'text/html;charset=utf-8','content-security-policy':"default-src 'none'; script-src 'nonce-"+nonce+"'; style-src 'nonce-"+nonce+"'; connect-src 'self'; frame-ancestors 'none'; base-uri 'none'; form-action 'none'"}})
  }
  if(m==='GET'&&p==='/version'){
    const v=env.LATEST_PUBLIC_VERSION
    return typeof v==='string'&&version.test(v)?json({version:v,url:'https://github.com/EasonChoX/Prism/releases/tag/v'+v}):fail(404)
  }
  const match=p.match(/^\/compatibility\/([1-9][0-9]{0,9})$/)
  if(match && m==='GET'){
    const item=await db.prepare('SELECT * FROM compatibility WHERE appid=?').bind(match[1]).first()
    return item?json(item):fail(404)
  }
  if(m==='POST'&&(p==='/reports'||p==='/stats')){
    if(!env.LIMIT)return fail(503)
    const key=req.headers.get('CF-Connecting-IP')||'local'
    if(!(await env.LIMIT.limit({key})).success)return fail(429)
    const inline=!env.FILES && env.PILOT_D1==='1'
    const b=await body(req,p==='/reports' && (env.FILES||inline) ? 725000:24576)
    if(p==='/stats'){
      if(!only(b,['consent','event'])||b.consent!==true||!['setup_ok','setup_error','launch_ok','launch_error'].includes(b.event))return fail(400)
      await db.prepare("INSERT INTO metrics(day,event,count) VALUES(date('now'),?,1) ON CONFLICT(day,event) DO UPDATE SET count=count+1").bind(b.event).run()
      return json({ok:true},201)
    }
    if(!only(b,['game','kind','detail','diagnostics','screenshot','imageConsent'])||!kinds.includes(b.kind)||!safe(b.game,160)||!safe(b.detail,2500)||!Array.isArray(b.diagnostics)||b.diagnostics.length>24||!b.diagnostics.every(d=>safe(d,160)))return fail(400)
    if(inline && (await db.prepare('SELECT COUNT(*) AS n FROM reports').first()).n>=128)return fail(507)
    const id=crypto.randomUUID()
    const insert=db.prepare('INSERT INTO reports(id,created,game,kind,detail,diagnostics) VALUES(?,?,?,?,?,?)').bind(id,Date.now(),b.game,b.kind,b.detail,JSON.stringify(b.diagnostics))
    if('screenshot' in b || 'imageConsent' in b){
      if(b.imageConsent!==true || !b.screenshot)return fail(400)
      if(!env.FILES && !inline)return fail(503)
      const data=decodeJPEG(b.screenshot),key='reports/'+id+'.jpg'
      if(inline){
        if((await db.prepare('SELECT COUNT(*) AS n FROM pilot_images').first()).n>=32)return fail(507)
        await db.batch([insert,db.prepare('INSERT INTO attachments(report_id,bytes) VALUES(?,?)').bind(id,data.length),
          db.prepare('INSERT INTO pilot_images(report_id,image) VALUES(?,?)').bind(id,data.buffer)])
        return receipt74(id,env,ctx)
      }
      await env.FILES.put(key,data,{httpMetadata:{contentType:'application/octet-stream'}})
      try{await db.batch([insert,db.prepare('INSERT INTO attachments(report_id,bytes) VALUES(?,?)').bind(id,data.length)])}
      catch(e){await env.FILES.delete(key);throw e}
    } else await insert.run()
    return receipt74(id,env,ctx)
  }
  if(!await authorized(req,env))return fail(401)
  if(match&&m==='PUT'){
    const b=await body(req)
    if(!only(b,['build','result','profile'])||!Number.isSafeInteger(b.build)||b.build<1||!['playable','partial','blocked','unknown'].includes(b.result)||(!['default','battery','balanced','performance'].includes(b.profile)&&!(b.build>=74 && b.result==='playable' && ['prefer-vk32','prefer-gl32'].includes(b.profile)))||Number(match[1])>4294967295)return fail(400)
    const result=await db.prepare('INSERT INTO compatibility(appid,result,profile,build,updated) VALUES(?,?,?,?,?) ON CONFLICT(appid) DO UPDATE SET result=excluded.result,profile=excluded.profile,build=excluded.build,updated=excluded.updated WHERE excluded.build>=compatibility.build').bind(match[1],b.result,b.profile,b.build,Date.now()).run()
    if(!result.meta.changes)return fail(409)
    return json({ok:true})
  }
  // Suggest at most five reports. Only a reviewer may link a duplicate.
  const related=p.match(/^\/admin\/reports\/([^/]+)\/related$/)
  if(related && m==='GET'){
    const id=related[1]
    if(!uuid.test(id))return fail(400)
    const row=await db.prepare('SELECT game,kind,detail FROM reports WHERE id=?').bind(id).first()
    if(!row)return fail(404)
    if(row.kind==='success')return json([])
    const items=await db.prepare("SELECT id,created,state,substr(detail,1,120) AS excerpt,lower(trim(detail))=lower(trim(?)) AS exact FROM reports WHERE game=? COLLATE NOCASE AND kind=? AND id<>? AND state<>'duplicate' ORDER BY exact DESC,created DESC,id DESC LIMIT 5").bind(row.detail,row.game,row.kind,id).all()
    return json(items.results)
  }
  if(p==='/admin/stats'&&m==='GET')return json((await db.prepare('SELECT * FROM metrics ORDER BY day DESC LIMIT 120').all()).results)
  if(p==='/admin/reports'&&m==='GET'){
    const param=k=>(url.searchParams.get(k)||'').slice(0,100)
    const q=param('q'),kind=param('kind'),state=param('state'),offset=Math.min(100000,Math.max(0,parseInt(param('offset'))||0))
    return json((await db.prepare("SELECT reports.*,(SELECT bytes FROM attachments WHERE report_id=reports.id) AS attachment FROM reports WHERE (?='' OR kind=?) AND (?='' OR state=?) AND instr(lower(game||' '||detail||' '||id),lower(?))>0 ORDER BY created DESC,id DESC LIMIT 50 OFFSET ?").bind(kind,kind,state,state,q,offset).all()).results)
  }
  const photo=p.match(/^\/admin\/reports\/([^/]+)\/screenshot$/)
  if(photo && (m==='GET'||m==='DELETE')){
    const id=photo[1]
    if(!uuid.test(id))return fail(400)
    if(!env.FILES && env.PILOT_D1!=='1')return fail(503)
    if(!await db.prepare('SELECT bytes FROM attachments WHERE report_id=?').bind(id).first())return fail(404)
    const key='reports/'+id+'.jpg'
    if(m==='DELETE'){
      if(env.FILES)await env.FILES.delete(key)
      await db.prepare('DELETE FROM attachments WHERE report_id=?').bind(id).run()
      return json({ok:true})
    }
    const file=env.FILES?await env.FILES.get(key):await db.prepare('SELECT image AS body FROM pilot_images WHERE report_id=?').bind(id).first()
    if(!file)return fail(404)
    return new Response(file.body,{headers:{...headers,'content-disposition':'attachment; filename="screenshot.jpg"','content-type':'application/octet-stream'}})
  }
  if(p.startsWith('/admin/reports/')){
    const id=p.slice(15)
    if(!uuid.test(id))return fail(400)
    if(m==='DELETE'){
      if(await db.prepare('SELECT bytes FROM attachments WHERE report_id=?').bind(id).first()){
        if(!env.FILES && env.PILOT_D1!=='1')return fail(503)
        if(env.FILES)await env.FILES.delete('reports/'+id+'.jpg')
      }
      await db.prepare("UPDATE reports SET state='new',duplicate=NULL WHERE duplicate=?").bind(id).run()
      await db.prepare('DELETE FROM reports WHERE id=?').bind(id).run()
      return json({ok:true})
    }
    if(m==='PATCH'){
      const b=await body(req)
      if(!states.includes(b.state)||!only(b,['state','fixed','duplicate']))return fail(400)
      const duplicate=b.state==='duplicate'?b.duplicate:null,fixed=b.state==='fixed'?b.fixed:null
      if(b.state==='fixed'&&(typeof fixed!=='string'||!version.test(fixed)))return fail(400)
      if(b.state==='duplicate'&&(!uuid.test(duplicate)||duplicate===id||!(await db.prepare("SELECT id FROM reports WHERE id=? AND state!='duplicate'").bind(duplicate).first())||await db.prepare('SELECT id FROM reports WHERE duplicate=?').bind(id).first()))return fail(400)
      const result=await db.prepare('UPDATE reports SET state=?,fixed=?,duplicate=? WHERE id=?').bind(b.state,fixed,duplicate,id).run()
      return result.meta.changes?json({ok:true}):fail(404)
    }
  }
  return fail(404)
}
export default {async fetch(req,env,ctx){try{return await route(req,env,ctx)}catch(e){return fail(typeof e==='number'?e:500)}}}
