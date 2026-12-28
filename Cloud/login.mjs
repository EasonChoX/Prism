// Optional passwordless email. No administrative or game entitlements.
// Tokens, mailbox addresses and login codes are never stored in plaintext in D1.
const enc=new TextEncoder()
const hex=bytes=>Array.from(new Uint8Array(bytes),b=>b.toString(16).padStart(2,'0')).join('')
const random=n=>hex(crypto.getRandomValues(new Uint8Array(n)))
function digits(){
  let x
  do {x=crypto.getRandomValues(new Uint32Array(1))[0]} while (x>=4200000000)
  return String(x%100000000).padStart(8,'0')
}
const valid=s=>typeof s==='string'&&s.length<=254&&/^[a-z0-9_+-]+(?:\.[a-z0-9_+-]+)*@[a-z0-9](?:[a-z0-9-]*[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]*[a-z0-9])?)+$/i.test(s)&&s.split('@')[0].length<=64
export async function login(req,env,{body,only,json,fail}){
  if(!env.DB||!env.LOGIN_LIMIT||typeof env.LOGIN_SECRET!=='string'||env.LOGIN_SECRET.length<32||env.LOGIN_SECRET===env.ADMIN_TOKEN)return fail(503)
  const url=new URL(req.url),path=url.pathname,method=req.method
  if(url.search||req.headers.has('cookie')||req.headers.has('origin'))return fail(400)
  if(!['/auth/request','/auth/verify','/auth/session','/auth/sessions','/auth/account'].includes(path))return fail(404)
  const signingKey=await crypto.subtle.importKey('raw',enc.encode(env.LOGIN_SECRET),{name:'HMAC',hash:'SHA-256'},false,['sign'])
  const tag=async (purpose,value)=>hex(await crypto.subtle.sign('HMAC',signingKey,enc.encode(purpose+'\0'+value)))
  const ip=req.headers.get('CF-Connecting-IP')||'local'
  if(!(await env.LOGIN_LIMIT.limit({key:await tag('limit',ip)})).success)return fail(429)
  const now=Date.now(),db=env.DB
  if(['/auth/session','/auth/sessions','/auth/account'].includes(path)){
    if(!['GET','DELETE'].includes(method))return fail(405)
    const m=(req.headers.get('Authorization')||'').match(/^Bearer ([a-f0-9]{64})$/)
    if(!m)return fail(401)
    const hash=await tag('session',m[1])
    if(path==='/auth/account'){
      if(method!=='DELETE')return fail(405)
      const payload=await body(req,128)
      if(!only(payload,['confirmation']) || payload.confirmation!=='delete-account')return fail(400)
      // Require a recent sign-in and use one atomic statement plus the cleanup trigger.
      const changed=await db.prepare('DELETE FROM prism_accounts WHERE account=(SELECT account FROM login_sessions WHERE handle=? AND expires>?)').bind(hash,now+30*86400000-600000).run()
      return changed.meta.changes?json({ok:true}):fail(403)
    }
    if(path==='/auth/sessions'){
      const owner=await db.prepare('SELECT account FROM login_sessions WHERE handle=? AND expires>?').bind(hash,now).first()
      if(!owner)return fail(401)
      if(method==='DELETE'){
        await db.prepare('DELETE FROM login_sessions WHERE account=? AND handle<>? AND EXISTS(SELECT 1 FROM login_sessions WHERE handle=? AND expires>?)').bind(owner.account,hash,hash,now).run()
      }
      const live=await db.prepare('SELECT COUNT(*) AS others FROM login_sessions WHERE account=? AND handle<>? AND expires>?').bind(owner.account,hash,now).first()
      return json({others:live.others})
    }
    if(method==='DELETE'){
      await db.prepare('DELETE FROM login_sessions WHERE handle=?').bind(hash).run()
      return json({ok:true})
    }
    const row=await db.prepare('SELECT s.expires,a.uid FROM login_sessions s JOIN prism_accounts a ON s.account=a.account WHERE s.handle=? AND s.expires>?').bind(hash,now).first()
    return row?json({expires:row.expires,uid:row.uid}):fail(401)
  }
  if(method!=='POST')return fail(405)
  const b=await body(req,1024)
  if(path==='/auth/request'){
    if(!only(b,['email','language'])||!valid(b.email)||!['en','zh-Hant'].includes(b.language))return fail(400)
    const publicMode=env.LOGIN_MODE==='public' && env.LOCAL_ONLY!=='1'
    if(!env.LOGIN_MAIL||!valid(env.LOGIN_FROM)||(!publicMode&&!env.LOGIN_ALLOWED))return fail(503)
    const to=publicMode ? b.email.toLowerCase() : env.LOGIN_ALLOWED.split(',').map(s=>s.trim()).find(s=>valid(s)&&s.toLowerCase()===b.email.toLowerCase())
    if(!to)return fail(403)
    const account=await tag('account',to.toLowerCase())
    const challenge=random(16),code=digits(),expires=now+600000
    const proof=await tag('verify',challenge+':'+code)
    await db.prepare('DELETE FROM login_challenges WHERE expires<=?').bind(now).run()
    await db.prepare('DELETE FROM login_sessions WHERE expires<=?').bind(now).run()
    const inserted=await db.prepare('INSERT INTO login_challenges(account,challenge,proof,created,expires,attempts) VALUES(?,?,?,?,?,0) ON CONFLICT(account) DO UPDATE SET challenge=excluded.challenge,proof=excluded.proof,created=excluded.created,expires=excluded.expires,attempts=0 WHERE login_challenges.created<=?').bind(account,challenge,proof,now,expires,now-60000).run()
    if(!inserted.meta.changes)return fail(429)
    // Server-wide per-mailbox quota, independent of the caller's network.
    await db.prepare('DELETE FROM mail_quota WHERE window_start<=?').bind(now-86400000).run()
    const quota=await db.prepare('INSERT INTO mail_quota(account,window_start,sent) VALUES(?,?,1) ON CONFLICT(account) DO UPDATE SET sent=sent+1 WHERE sent<8').bind(account,now).run()
    if(!quota.meta.changes){
      await db.prepare('DELETE FROM login_challenges WHERE challenge=?').bind(challenge).run()
      return fail(429)
    }
    // A shared daily ceiling bounds public delivery even if requests come from different networks.
    if(publicMode){
      const ceiling=Number(env.LOGIN_DAILY_LIMIT || 100)
      const allowed=Number.isSafeInteger(ceiling)&&ceiling>0&&ceiling<=10000
      const budget=allowed && await db.prepare("INSERT INTO mail_quota(account,window_start,sent) VALUES('global:otp',?,1) ON CONFLICT(account) DO UPDATE SET sent=sent+1 WHERE sent<?").bind(now,ceiling).run()
      if(!budget || !budget.meta.changes){
        await db.prepare('DELETE FROM login_challenges WHERE challenge=?').bind(challenge).run()
        return fail(allowed?429:503)
      }
    }
    const english=b.language==='en'
    try{
      await env.LOGIN_MAIL.send({from:env.LOGIN_FROM,to,subject:english?'Prism sign-in code':'Prism 登入驗證碼',text:english?'Your Prism code is '+code+'. It expires in 10 minutes. Never share it. Ignore this message if you did not request it.':'你的 Prism 登入驗證碼為 '+code+'，10 分鐘內有效。請勿轉傳。如果沒有要求登入，請忽略這封信。'})
    }catch{
      await db.prepare('DELETE FROM login_challenges WHERE challenge=?').bind(challenge).run()
      return fail(502)
    }
    return json({challenge,expires},201)
  }
  if(!only(b,['challenge','code'])||typeof b.challenge!=='string'||!/^[0-9a-f]{32}$/.test(b.challenge)||typeof b.code!=='string'||!/^[0-9]{8}$/.test(b.code))return fail(400)
  const proof=await tag('verify',b.challenge+':'+b.code)
  // Atomic consumption prevents overlapping requests from redeeming the same code.
  const row=await db.prepare('DELETE FROM login_challenges WHERE challenge=? AND proof=? AND expires>? AND attempts<5 RETURNING account').bind(b.challenge,proof,now).first()
  if(!row){
    await db.prepare('UPDATE login_challenges SET attempts=attempts+1 WHERE challenge=? AND attempts<5').bind(b.challenge).run()
    return fail(401)
  }
  const proposed=crypto.randomUUID()
  await db.prepare('INSERT INTO prism_accounts(account,uid,created) VALUES(?,?,?) ON CONFLICT(account) DO NOTHING').bind(row.account,proposed,now).run()
  const account=await db.prepare('SELECT uid FROM prism_accounts WHERE account=?').bind(row.account).first()
  const token=random(32),expires=now+30*86400000
  await db.prepare('INSERT INTO login_sessions(handle,account,expires) VALUES(?,?,?)').bind(await tag('session',token),row.account,expires).run()
  return json({token,expires,uid:account.uid,created:account.uid===proposed},201)
}
