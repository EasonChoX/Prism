"""Isolated, local-only integration test. No Cloudflare account is required."""
from pathlib import Path
from http.server import BaseHTTPRequestHandler, HTTPServer
import queue, threading, sys, re
import json, os, secrets, shutil, socket, subprocess, tempfile, time
from urllib.request import build_opener, ProxyHandler, Request, HTTPRedirectHandler
from urllib.error import URLError, HTTPError
class NoRedirect(HTTPRedirectHandler):
    def redirect_request(self, *args): return None
http = build_opener(ProxyHandler({}),NoRedirect())
tool = os.environ.get('WRANGLER') or shutil.which('wrangler')
if not tool: raise SystemExit('Use Wrangler 4 on PATH or set WRANGLER')
root=Path(__file__).resolve().parent
with tempfile.TemporaryDirectory(prefix='prism-cloud71-') as temp:
    work=Path(temp)
    for f in ['wrangler.local.jsonc','worker.mjs','login.mjs','schema.sql','console.mjs']:
        shutil.copyfile(root/f,work/f)
    pilot='--pilot' in sys.argv
    if pilot:
        (work/'worker.mjs').write_bytes(subprocess.check_output([sys.executable,str(root/'bundle72.py')]))
    config=json.loads((work/'wrangler.local.jsonc').read_text())
    assert config['workers_dev']==config['preview_urls']==False and not config['routes']
    assert all(b['remote']==False for key in ['d1_databases','r2_buckets'] for b in config[key])
    # Test-only allowance for the two full session cycles on loopback.
    config['ratelimits'][1]['simple']['limit']=30
    (work/'wrangler.local.jsonc').write_text(json.dumps(config))
    token=secrets.token_hex(32)
    (work/'.dev.vars').write_text('ADMIN_TOKEN='+token+'\n')
    env={k:v for k,v in os.environ.items() if k in ['PATH','HOME','TMPDIR','LANG','SHELL']}
    env.update(HOME=temp, XDG_CONFIG_HOME=temp, WRANGLER_SEND_METRICS='false',CI='1',NO_COLOR='1',WRANGLER_LOG_PATH=str(work/'logs'))
    local=['--local','--config','wrangler.local.jsonc','--persist-to',str(work/'isolated')]
    if not pilot:subprocess.run([tool,'d1','execute','prism-local',*local,'--file','schema.sql'],env=env,cwd=work,check=True,timeout=60,stdout=subprocess.DEVNULL)
    # The mock mail sink lives only in the disposable Worker copy. No SMTP
    # transport, no Cloudflare account and no user-provided data are involved.
    mac=sys.platform=='darwin' and not pilot and '--skip-swift' not in sys.argv
    if mac:
        def sdk(version):
            return subprocess.run(['xcrun','--sdk',version,'--show-sdk-path'],text=True,capture_output=True).stdout.strip()
        selected=sdk('macosx26.5') or sdk('macosx')
        subprocess.run(['swiftc','-sdk',selected,'-target','arm64-apple-macosx14.0','-parse-as-library','-module-cache-path',os.environ.get('PRISM_MODULE_CACHE',str(work/'cache')),str(root.parent/'Login71.swift'),str(root/'LoginTest71.swift'),'-o',str(work/'login-qa')],check=True,timeout=120)
        inbox=queue.Queue()
        route='/'+secrets.token_hex(24)
        class Mail(BaseHTTPRequestHandler):
            def log_message(self,*args):pass
            def do_POST(self):
                if self.path!=route:self.send_error(403);return
                data=self.rfile.read(min(1024,int(self.headers.get('Content-Length','0')))).decode()
                result=re.search(r'(?<![0-9])[0-9]{8}(?![0-9])',data)
                if not result:self.send_error(400);return
                inbox.put(result[0]);self.send_response(204);self.end_headers()
        sink=HTTPServer(('127.0.0.1',0),Mail)
        threading.Thread(target=sink.serve_forever,daemon=True).start()
        delivery='http://127.0.0.1:'+str(sink.server_port)+route
        localWorker=work/'worker.mjs'
        marker='async function route(req,env,ctx) {'
        mock="env={...env, LOGIN_MAIL:{send:async (msg)=>{if(msg.to!=='prism.qa@example.invalid'||!(await fetch("+json.dumps(delivery)+",{method:'POST',body:msg.text})).ok)throw Error('test delivery')}}};"
        localWorker.write_text(localWorker.read_text().replace(marker,marker+mock))
        with (work/'.dev.vars').open('a') as f:
            print('LOGIN_SECRET='+secrets.token_hex(32),'LOGIN_FROM=from@example.invalid','LOGIN_ALLOWED=prism.qa@example.invalid',sep='\n',file=f)
    with socket.socket() as listener, socket.socket() as inspector:
        for s in [listener,inspector]: s.bind(('127.0.0.1',0))
        port,inspect=listener.getsockname()[1],inspector.getsockname()[1]
    base='http://127.0.0.1:'+str(port)
    def call(path,code=200,method='GET',data=None,admin=False):
        h={'Content-Type':'application/json'}
        if admin: h['Authorization']='Bearer '+token
        req=Request(base+path,method=method,data=None if data==None else json.dumps(data).encode(),headers=h)
        try: res=http.open(req,timeout=4)
        except HTTPError as e: res=e
        with res:
            if res.status!=code: raise ValueError((method,path,res.status,code))
            return res.read() if path=='/console' else json.load(res)
    job=subprocess.Popen([tool,'dev',*local,'--ip','127.0.0.1','--port',str(port),'--inspector-ip','127.0.0.1','--inspector-port',str(inspect)],cwd=work,env=env,stdin=subprocess.DEVNULL,stdout=subprocess.DEVNULL)
    try:
        for _ in range(90):
            if job.poll()!=None: raise RuntimeError('Local Worker stopped before test')
            try:
                if b'Developer Console' in call('/console'):break
            except URLError:pass
            time.sleep(.25)
        else:raise RuntimeError('No local Worker')
        if pilot:
            assert call('/health')['build']==74
            call('/auth/request',404,'POST',{})
            call('/auth/session',404)
            print('PASS account routes unavailable in the staging bundle')
        path='/admin/reports'
        call(path,401)
        report={'game':'Prism QA','kind':'display','detail':'Fixture on level one','diagnostics':['Prism 3.0 (74)']}
        a=call('/reports',201,'POST',report)['id']
        b=call('/reports',201,'POST',report)['id']
        assert call(path+'/'+a+'/related',admin=True)[0]['id']==b
        call(path+'/'+b,200,'PATCH',{'state':'duplicate','duplicate':a},True)
        assert call(path+'?state=duplicate',admin=True)[0]['id']==b
        call(path+'/'+a,200,'DELETE',admin=True)
        assert call(path,admin=True)[0]['state']=='new'
        call(path+'/'+b,200,'DELETE',admin=True)
        assert call(path,admin=True)==[]
        print('PASS local Wrangler, D1, admin isolation, report, related, link, unlink and delete')
        if mac:
            qa=subprocess.Popen([str(work/'login-qa'),str(port)],stdin=subprocess.PIPE,text=True)
            try:
                for _ in range(2):
                    for _ in range(150):
                        if qa.poll() is not None:raise RuntimeError('Mac login test stopped')
                        try:code=inbox.get(timeout=.1);break
                        except queue.Empty:pass
                    else:raise RuntimeError('No local code')
                    print(code,file=qa.stdin,flush=True)
                if qa.wait(timeout=18):raise RuntimeError('Swift auth test failed')
            finally:
                if qa.poll() is None:qa.terminate();qa.wait(timeout=5)
                sink.shutdown();sink.server_close()
    finally:
        job.terminate()
        try:job.wait(timeout=8)
        except subprocess.TimeoutExpired:job.kill();job.wait()
