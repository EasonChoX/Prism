export function consolePage(nonce){return `<!doctype html><html lang="zh-Hant"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Prism · Developer Console</title>
<style nonce="${nonce}">:root{color-scheme:light dark;font:15px system-ui}body{max-width:1000px;margin:5vh auto;padding:16px}section{margin:20px 0;padding:16px;border:1px solid #8885;border-radius:14px}input,select,button{font:inherit;padding:6px;margin:3px;border-radius:7px;border:1px solid #8888}button{cursor:pointer;color:#378cee}pre{white-space:pre-wrap;overflow-wrap:anywhere}small{opacity:.7}</style>
<h1>Prism　<small>Developer Console</small></h1>
<input type="password" id="token" autocomplete="off" placeholder="管理憑證"><button id="login">登入</button><button id="logout">登出</button>
<div hidden id="tools"><section>相容性資料　<input placeholder="Steam 編號" id="appid" size="10"><input type="number" min="1" placeholder="Build" id="build">
<select id="result"><option>unknown</option><option>playable</option><option>partial</option><option>blocked</option></select><select id="profile"><option>default</option><option>battery</option><option>balanced</option><option>performance</option><option>prefer-vk32</option><option>prefer-gl32</option></select><button id="publish">儲存公開紀錄</button></section>
<input id="q" placeholder="搜尋遊戲、描述或回報編號"><select id="kind"><option value="">所有類型</option></select><select id="filter"><option value="">所有狀態</option></select>
<button id="find">搜尋</button><button id="prev">上一頁</button><button id="next">下一頁</button><button id="stats">統計</button></div>
<p role="status" id="msg"></p><main id="rows"></main>
<script nonce="${nonce}">
const el=x=>document.getElementById(x),say=x=>el('msg').textContent=x,states=['new','investigating','fixed','duplicate','closed']
let auth='',offset=0,generation=0,timer
const list=(target,opts)=>opts.forEach(x=>target.add(new Option(x,x)))
list(el('kind'),['success','launch','crash','display','input','audio','network','other'])
list(el('filter'),states)
async function api(path,method='GET',data){
 const gen=generation
 const r=await fetch(path,{method,headers:{Authorization:'Bearer '+auth,'Content-Type':'application/json'},body:JSON.stringify(data),redirect:'error'})
 if(!r.ok)throw Error('HTTP '+r.status)
 const json=await r.json()
 if(gen!==generation)throw Error('工作階段已結束')
 return json
}
const run=f=>()=>Promise.resolve().then(f).catch(e=>say(e.message))
async function load(){
 const args=new URLSearchParams({q:el('q').value,kind:el('kind').value,state:el('filter').value,offset})
 const rows=await api('/admin/reports?'+args)
 el('tools').hidden=false;el('rows').replaceChildren();el('prev').disabled=offset===0;el('next').disabled=rows.length<50
 say('本頁 '+rows.length+' 筆')
 for(const row of rows){
  const card=document.createElement('section')
  const add=(tag,text='')=>{const a=document.createElement(tag);a.textContent=text;card.append(a);return a}
  add('strong',row.game+' · '+row.kind+' · '+new Date(row.created).toLocaleString())
  add('pre',[row.id,row.detail,...JSON.parse(row.diagnostics)].join('\\n'))
  const status=add('select');list(status,states);status.value=row.state
  const detail=add('input');detail.placeholder='修復版本或重複回報 ID';detail.value=row.fixed||row.duplicate||''
  const path='/admin/reports/'+row.id
  if(row.kind!=='success'){
   const suggestions=add('div')
   add('button','比對同款遊戲的回報').onclick=run(async()=>{
    const candidates=await api(path+'/related')
    suggestions.replaceChildren()
    if(!candidates.length)suggestions.textContent='沒有相同遊戲及類型的其他回報。'
    for(const item of candidates){
     const pick=document.createElement('button')
     pick.textContent=(item.exact?'相同描述':'同類型')+' · '+new Date(item.created).toLocaleDateString()+' · '+item.excerpt
     pick.onclick=()=>{status.value='duplicate';detail.value=item.id;say('已填入關聯編號，確認後再按儲存。')}
     suggestions.append(pick)
    }
   })
  }
  if(row.attachment){
   add('button','下載截圖').onclick=run(async()=>{
    const current=generation
    const r=await fetch(path+'/screenshot',{headers:{Authorization:'Bearer '+auth},redirect:'error'})
    if(!r.ok)throw Error('HTTP '+r.status)
    const blob=await r.blob()
    if(current!==generation)return
    const a=document.createElement('a');a.href=URL.createObjectURL(blob);a.download=row.id+'.jpg';a.click()
    setTimeout(()=>URL.revokeObjectURL(a.href),30000)
   })
   add('button','刪除截圖').onclick=run(async()=>{if(confirm('要永久刪除這張截圖嗎？')){await api(path+'/screenshot','DELETE');await load()}})
  }
  add('button','儲存').onclick=run(async()=>{await api(path,'PATCH',{state:status.value,fixed:detail.value,duplicate:detail.value});await load()})
  add('button','刪除').onclick=run(async()=>{if(confirm('確認刪除此回報？')){await api(path,'DELETE');await load()}})
  el('rows').append(card)
 }
}
el('logout').onclick=()=>{generation++;auth='';clearInterval(timer);el('rows').replaceChildren();el('tools').hidden=true;el('token').value='';el('q').value='';say('已登出')}
el('login').onclick=run(async()=>{const t=el('token').value;el('logout').click();auth=t;offset=0;await load();let latest=(await api('/admin/reports?state=new'))[0]?.id;timer=setInterval(run(async()=>{const id=(await api('/admin/reports?state=new'))[0]?.id;if(id && id!==latest)say('收到新回報，按搜尋更新');latest=id}),60000)})
el('find').onclick=run(()=>{offset=0;return load()})
el('prev').onclick=run(()=>{offset=Math.max(0,offset-50);return load()})
el('next').onclick=run(()=>{offset+=50;return load()})
el('stats').onclick=run(async()=>{const items=await api('/admin/stats');say(JSON.stringify(items))})
el('publish').onclick=run(async()=>{const id=el('appid').value;if(!/^[1-9][0-9]{0,9}$/.test(id))throw Error('編號錯誤');if(confirm('確認公開相容性紀錄？')){await api('/compatibility/'+id,'PUT',{result:el('result').value,profile:el('profile').value,build:Number(el('build').value)});say('已更新')}})
</script></html>`}
