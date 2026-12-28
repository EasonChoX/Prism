// Wine companion. Confine automatically or with F8 in a known foreground game.
// No hooks, event recording or access to game memory.
typedef unsigned int U;
typedef void *H;
typedef struct {int x,y;} Point;
typedef struct {int l,t,r,b;} Rect;
typedef struct {U size,flags; H cursor; Point pos;} Cursor;
#ifndef TESTING
#define API __declspec(dllimport)
#endif
API short GetAsyncKeyState(int);
API int SetCursorPos(int,int);
API H GetForegroundWindow(void);
API U GetWindowThreadProcessId(H,U*);
API int GetClientRect(H,Rect*);
API int ClientToScreen(H,Point*);
API int GetCursorInfo(Cursor*);
API int GetClipCursor(Rect*);
API int ClipCursor(const Rect*);
API int IsIconic(H);
API void Sleep(U);
API H CreateMutexA(H,int,const char*);
API U GetLastError(void);
API H OpenProcess(U,int,U);
API int CloseHandle(H);
API int QueryFullProcessImageNameW(H,U,unsigned short*,U*);
API U WaitForSingleObject(H,U);
static int match(unsigned short *s,U n,const char *name) {
    U i=0;
    while(name[i]) i++;
    if(n<=i || s[n-i-1]!=92)return 0;
    s+=n-i;
    for(U j=0;j<i;j++) {
        U c=s[j];if(c>='A' && c<='Z')c+=32;
        if(c!=(U)name[j])return 0;
    }
    return 1;
}
static H game(H w) {
    U id=0,n=1024;
    unsigned short path[1024];
    if(!GetWindowThreadProcessId(w,&id))return 0;
    H p=OpenProcess(0x101000,0,id); // query limited information + synchronize
    if(!p)return 0;
    if(QueryFullProcessImageNameW(p,0,path,&n) && (match(path,n,"backrooms-win64-shipping.exe") || match(path,n,"drop-win64-shipping.exe")))return p;
    CloseHandle(p);return 0;
}
static int same(Rect a,Rect b){return a.l==b.l && a.r==b.r && a.t==b.t && a.b==b.b;}
int start(void){
    // One foreground cursor owner per Wine session, including during a retry.
    H session=CreateMutexA(0,0,"Local\\PrismPointer71");
    if(!session)return 1;
    if(GetLastError()==183){CloseHandle(session);return 0;}
    H window=0,process=0,last=0;
    int owned=0,paused=0,down=0,escDown=0,previousFocus=0; U pid=0;
    Rect lock={0},current;
    Cursor c;
    c.size=sizeof(c);
    for(U tick=0;tick<4320000;tick++){
        H w=GetForegroundWindow();
        int ended=process && WaitForSingleObject(process,0)!=258;
        if(!process && w && (w!=last || tick%60==0)){
            process=game(w);if(process){window=w;GetWindowThreadProcessId(w,&pid);}
        }
        if(process && w && w!=window){
            U id=0;GetWindowThreadProcessId(w,&id);
            if(id==pid)window=w;
        }
        last=w;
        Rect r;
        Point origin={0};
        int focus=!ended && window && w==window && !IsIconic(w);
        // Wine may leave the cursor reported as visible even in mouselook.
        // Capture on focus, not on the unreliable cursor visibility flag.
        int key=focus && (GetAsyncKeyState(0x77)&0x8000);
        int esc=focus && (GetAsyncKeyState(27)&0x8000);
        if(focus && !previousFocus)paused=0;
        if((key && !down) || (esc && !escDown))paused=!paused;
        down=key;escDown=esc;previousFocus=focus;
        int active=focus && !paused &&
            GetCursorInfo(&c) && GetClientRect(w,&r) &&
            r.r>=320 && r.b>=200 && ClientToScreen(w,&origin);
        if(active){
            r.l=origin.x;r.t=origin.y;r.r+=origin.x;r.b+=origin.y;
        }
        if(owned && (!active || !same(lock,r))){
            if(GetClipCursor(&current) && same(current,lock))ClipCursor(0);
            owned=0;
        }
        if(ended || (!process && tick>1800))break;
        if(active && GetClipCursor(&current) && !same(current,r)){
            // Preserve tighter clips set by the game itself.
            if(current.l<=r.l && current.t<=r.t && current.r>=r.r && current.b>=r.b &&
               GetForegroundWindow()==w && ClipCursor(&r)){lock=r;owned=1;}
        }
        if(active && !(c.flags & 1) && GetClipCursor(&current) && same(current,r) && (c.pos.x<=r.l+1 || c.pos.x>=r.r-2 || c.pos.y<=r.t+1 || c.pos.y>=r.b-2) && GetForegroundWindow()==w)
            SetCursorPos((r.l+r.r)/2,(r.t+r.b)/2);
        Sleep(active ? 8 : process ? 25 : 100);
    }
    if(owned && GetClipCursor(&current) && same(current,lock))ClipCursor(0);
    if(process)CloseHandle(process);
    CloseHandle(session);
    return 0;
}
