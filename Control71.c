// A GUI-subsystem Wine companion for a single selected executable.
// No enumeration outside this prefix. Never request a process tree shutdown.
typedef unsigned int U;
typedef unsigned short W;
typedef void *H;
typedef unsigned long long Q;
typedef struct {U size,usage,id;Q heap;U module,threads,parent,priority,flags;W name[260];} Entry;
typedef struct {U attr,created[2],accessed[2],written[2],volume,high,low,links,indexH,indexL;} File;
typedef struct {U id,posted;} Target;
_Static_assert(sizeof(Entry)==568 && sizeof(File)==52,"Windows x64 layouts");
#ifndef TESTING
#define API __declspec(dllimport)
API H CreateToolhelp32Snapshot(U,U);
API int Process32FirstW(H,Entry*);
API int Process32NextW(H,Entry*);
API U GetEnvironmentVariableW(const W*,W*,U);
API H CreateFileW(const W*,U,U,H,U,U,H);
API int GetFileInformationByHandle(H,File*);
API H OpenProcess(U,int,U);
API int CloseHandle(H);
API int QueryFullProcessImageNameW(H,U,W*,U*);
API int GetProcessTimes(H,Q*,Q*,Q*,Q*);
API U WaitForSingleObject(H,U);
API int TerminateProcess(H,U);
API int EnumWindows(int(*)(H,Target*),Target*);
API int IsWindowVisible(H);
API U GetWindowThreadProcessId(H,U*);
API int PostMessageW(H,U,Q,Q);
API H GetStdHandle(U);
API int WriteFile(H,const void*,U,U*,H);
API void ExitProcess(U);
#else
#include "ControlTest71.c"
#endif
static inline int identify(const W *path,File *f) {
    H h=CreateFileW(path,0,7,0,3,0,0);
    if(h==(H)-1)return 0;
    int ok=GetFileInformationByHandle(h,f);
    CloseHandle(h);
    return ok && !(f->attr&16) && (f->indexL||f->indexH);
}
static int request(H w,Target *t) {
    U pid=0;
    if(IsWindowVisible(w) && GetWindowThreadProcessId(w,&pid) && pid==t->id)
        if(PostMessageW(w,0x10,0,0)) t->posted++;
    return 1;
}
static inline int same(File a,File b) {
    return a.volume==b.volume && a.indexH==b.indexH && a.indexL==b.indexL;
}
static inline int execute(void) {
    W path[1024],confirm[26];
    U n=GetEnvironmentVariableW(L"PRISM_GAME71",path,1024);
    File expected;
    if(!n||n>=1024||!identify(path,&expected))return 10;
    U force=GetEnvironmentVariableW(L"PRISM_STOP71",confirm,26);
    if(force && force!=24)return 11;
    H snap=CreateToolhelp32Snapshot(2,0);
    if(snap==(H)-1)return 12;
    Entry e;e.size=sizeof(e);
    H found=0;
    Target t={0,0};
    for(int ok=Process32FirstW(snap,&e);ok;ok=Process32NextW(snap,&e)) {
        H p=OpenProcess(0x101000,0,e.id);
        if(!p)continue;
        File current;n=1024;
        if(QueryFullProcessImageNameW(p,0,path,&n) && n<1024 && identify(path,&current)
           && same(expected,current) && WaitForSingleObject(p,0)==258) {
            if(found){CloseHandle(found);CloseHandle(p);CloseHandle(snap);return 13;}
            found=p;t.id=e.id;
        } else CloseHandle(p);
    }
    CloseHandle(snap);
    if(!found)return 14;
    Q birth,tmp;
    if(!GetProcessTimes(found,&birth,&tmp,&tmp,&tmp) || !birth){CloseHandle(found);return 15;}
    char token[24];
    for(U i=0;i<24;i++) {
        U v=(i<8 ? t.id>>(4*i) : birth>>(4*(i-8))) & 15;
        token[i]=(char)(v<10 ? '0'+v:'a'+v-10);
    }
    if(force) {
        for(U i=0;i<24;i++)if(confirm[i]!=token[i]){CloseHandle(found);return 16;}
        // Keep the original handle open and check identity again before forcing.
        H h=OpenProcess(0x101001,0,t.id);
        Q check;
        int ok=h && GetProcessTimes(h,&check,&tmp,&tmp,&tmp) && check==birth
            && WaitForSingleObject(found,0)==258 && TerminateProcess(h,1);
        if(h)CloseHandle(h);
        if(!ok){CloseHandle(found);return 17;}
    } else {
        if(WaitForSingleObject(found,0)!=258){CloseHandle(found);return 14;}
        EnumWindows(request,&t);
    }
    U ended=WaitForSingleObject(found,force?3000:7000);
    CloseHandle(found);
    if(!ended)return 0;
    if(force || ended!=258)return 18;
    U written=0;
    if(!WriteFile(GetStdHandle((U)-11),token,24,&written,0) || written!=24)return 19;
    return t.posted?20:21;
}
#ifndef TESTING
void start(void){ExitProcess(execute());}
#endif
