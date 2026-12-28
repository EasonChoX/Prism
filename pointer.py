"""Build a single, freestanding x64 Wine helper on macOS using Apple Clang.
Only .text, literal data and REL32 references are supported."""
import sys,struct as s,subprocess,tempfile,pathlib
control=len(sys.argv)==3 and sys.argv[2]=='control71'
with tempfile.TemporaryDirectory() as d:
    obj=pathlib.Path(d)/'pointer.obj'
    subprocess.run(['clang','--target=x86_64-pc-windows-msvc','-ffreestanding','-fno-stack-protector','-fno-unwind-tables','-Os','-c','Control71.c' if control else 'Pointer.c','-o',obj],check=True)
    b=obj.read_bytes()
machine,n,_,sym,count=s.unpack_from('<HHIII',b)
assert machine==0x8664
def symbol(i):
    name,v,section=s.unpack_from('<8sIh',b,sym+18*i)
    if name[:4]==bytes(4):
        name=b[sym+18*count+s.unpack_from('<I',name,4)[0]:]
    return name.split(b'\0')[0],v,section
sections={}
data=bytearray(60)
def add(blob,align=2):
    data.extend(bytes(-len(data)%align))
    at=len(data)+8192
    data.extend(blob)
    return at
for i in range(n):
    name,_,_,size,pos,r,_,k=s.unpack_from('<8sIIIIIIH',b,20+40*i)
    if name.rstrip(b'\0')==b'.text':
        code=bytearray(b[pos:pos+size]);rel=r;num=k;sections[i+1]=4096
    elif name.rstrip(b'\0')==b'.rdata':
        assert k==0
        sections[i+1]=add(b[pos:pos+size],16)
imports={}
apis_by_dll=[(b'kernel32.dll',b'Sleep CreateMutexA GetLastError OpenProcess CloseHandle QueryFullProcessImageNameW WaitForSingleObject'),(b'user32.dll',b'GetAsyncKeyState SetCursorPos GetForegroundWindow GetWindowThreadProcessId GetClientRect ClientToScreen GetCursorInfo GetClipCursor ClipCursor IsIconic')]
if control:
    apis_by_dll=[(b'kernel32.dll',b'CreateToolhelp32Snapshot Process32FirstW Process32NextW GetEnvironmentVariableW CreateFileW GetFileInformationByHandle OpenProcess CloseHandle QueryFullProcessImageNameW GetProcessTimes WaitForSingleObject TerminateProcess GetStdHandle WriteFile ExitProcess'),
                 (b'user32.dll',b'EnumWindows IsWindowVisible GetWindowThreadProcessId PostMessageW')]
for i,(dll,apis) in enumerate(apis_by_dll):
    names=apis.split()
    entries=b''.join(s.pack('<Q',add(bytes(2)+a+b'\0')) for a in names)+bytes(8)
    orig=add(entries,8);iat=add(entries,8)
    dllname=add(dll+b'\0')
    s.pack_into('<5I',data,i*20,orig,0,0,dllname,iat)
    for j,a in enumerate(names):imports[b'__imp_'+a]=iat+8*j
for i in range(num):
    off,index,kind=s.unpack_from('<IIH',b,rel+10*i)
    assert kind==4
    name,v,section=symbol(index)
    dst=sections[section]+v if section else imports[name]
    s.pack_into('<i',code,off,dst-4096-off-4+s.unpack_from('<i',code,off)[0])
assert any(symbol(i)==(b'start',0,1) for i in range(count))
h=bytearray(512);h[:2]=b'MZ'
def put(offset,fmt,*args):s.pack_into('<'+fmt,h,offset,*args)
put(60,'I',128);put(128,'4sHHIIIHH',b'PE',machine,2,0,0,0,240,0x23)
for arr in (code,data):
    arr.extend(bytes(-len(arr)%512));assert len(arr)<=4096
put(152,'HBBIIIIIQII',523,1,0,len(code),len(data),0,4096,4096,0x140000000,4096,512)
put(192,'6H4IHH4QII',6,0,0,0,6,0,0,12288,512,0,2,0x100,1048576,4096,1048576,4096,0,16)
put(272,'II',8192,60)
for i,(name,blob,offset,flags) in enumerate([(b'.text',code,512,0x60000020),(b'.idata',data,512+len(code),0xc0000040)]):
    put(392+i*40,'8s6I2HI',name,len(blob),4096*(i+1),len(blob),offset,0,0,0,0,flags)
pathlib.Path(sys.argv[1]).write_bytes(h+code+data)
