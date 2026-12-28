/* In-process identity and window fixtures. No process is controlled by this test. */
#ifdef TESTING
#include <assert.h>
#include <stdio.h>
#include <string.h>
static inline int execute(void);
static U count=1, candidate=5, visible=1, closes, forced, output, accepted, gone, identity=3, pid=51;
static Q birth=0x0123456789abcdefULL;
static char answer[24];
static H CreateToolhelp32Snapshot(U flags,U unused){assert(flags==2);return (H)7;}
static int Process32FirstW(H h,Entry *e){assert(e->size==568);e->id=pid;return count>0;}
static int Process32NextW(H h,Entry *e){e->id++;return e->id<pid+count;}
static U GetEnvironmentVariableW(const W*key,W*value,U size){
 if(key[6]=='G'){value[0]=5;value[1]=0;return 1;}
 if(!accepted)return 0;
 for(int i=0;i<24;i++)value[i]=(W)answer[i];
 value[24]=0;return 24;
}
static H CreateFileW(const W *p,U a,U b,H c,U d,U e,H f){return (H)(Q)*p;}
static int GetFileInformationByHandle(H h,File *f){*f=(File){.volume=identity,.indexL=(U)(Q)h};return 1;}
static H OpenProcess(U a,int unused,U id){assert(a==0x101000||a==0x101001);return (H)(Q)id;}
static int CloseHandle(H h){return 1;}
static int QueryFullProcessImageNameW(H h,U flags,W *p,U *n){p[0]=candidate;p[1]=0;*n=1;return 1;}
static int GetProcessTimes(H h,Q *start,Q *a,Q *b,Q *c){*start=birth;return 1;}
static U WaitForSingleObject(H h,U wait){return gone || (wait==3000 && forced) ? 0:258;}
static int TerminateProcess(H h,U code){assert((Q)h==pid && accepted);forced++;return 1;}
static int EnumWindows(int(*run)(H,Target*),Target*t){run((H)1,t);run((H)2,t);return 1;}
static int IsWindowVisible(H h){return visible;}
static U GetWindowThreadProcessId(H h,U *id){*id=h==(H)1 ? pid:pid+99;return 1;}
static U quitOnClose=0;
static int PostMessageW(H h,U m,Q a,Q b){assert(m==0x10 && h==(H)1);closes++;gone=quitOnClose;return 1;}
static H GetStdHandle(U h){return (H)8;}
static int WriteFile(H h,const void *src,U n,U*written,H a){assert(n==24);memcpy(answer,src,n);*written=n;output++;return 1;}
int main(void){
 count=0;assert(execute()==14);count=1;
 candidate=6;assert(execute()==14);candidate=5;
 count=2;assert(execute()==13);count=1;
 assert(!closes && !forced && !output);
 quitOnClose=1;assert(execute()==0 && closes==1 && !forced && !output);
 quitOnClose=0;gone=0;assert(execute()==20 && closes==2 && !forced && output==1);
 visible=0;assert(execute()==21 && closes==2 && !forced && output==2);
 accepted=1;pid++;assert(execute()==16);pid--;
 birth++;assert(execute()==16);birth--;
 candidate=8;assert(execute()==14);candidate=5;
 assert(!forced && execute()==0 && forced==1 && closes==2);
 puts("PASS 71 exact file, unique target, WM_CLOSE, hidden window, force confirmation, stale PID and birth");
}
#endif
