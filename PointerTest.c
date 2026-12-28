#include <assert.h>
#include <string.h>
#define TESTING
#define API
#include "Pointer.c"
static int tick,clips,releases,warps,mode;
static Rect bounds={0,0,1920,1080};
// Visible cursor throughout. Tick 2 is another app; tick 3 refocus;
// F8/Escape release on ticks 1 and 4; focus recaptures at tick 3.
short GetAsyncKeyState(int key){
 if(mode==1 && key==119 && (tick==1 || tick==4))return -32768;
 if(mode==2 && key==27 && (tick==1 || tick==4))return -32768;
 return 0;
}
int SetCursorPos(int x,int y){assert(x==720 && y==440);warps++;return 1;}
H GetForegroundWindow(void){return tick==2?(H)2:(H)1;}
U GetWindowThreadProcessId(H h,U *id){return *id=h==(H)2?11:10;}
int GetClientRect(H h,Rect *r){*r=(Rect){0,0,1280,720};return 1;}
int ClientToScreen(H h,Point *p){*p=(Point){80,80};return 1;}
int GetCursorInfo(Cursor *c){c->pos=tick==0?(Point){80,80}:(Point){720,440};c->flags=mode==3?0:1;return 1;}
int GetClipCursor(Rect *r){*r=bounds;return 1;}
int ClipCursor(const Rect *r){
 if(r){assert(r->l==80&&r->b==800);assert(tick==0||tick==3);bounds=*r;clips++;}
 else{assert(tick==1||tick==2||tick==4||tick==6);bounds=(Rect){0,0,1920,1080};releases++;}
 return 1;
}
int IsIconic(H h){return 0;}
void Sleep(U ms){assert(++tick<8);}
H OpenProcess(U access,int inherit,U id){return (H)3;}
int CloseHandle(H h){return 1;}
int QueryFullProcessImageNameW(H h,U f,unsigned short *s,U *n){
 const char *path="C:\\Backrooms-Win64-Shipping.exe";*n=strlen(path);
 for(U i=0;i<*n;i++)s[i]=path[i];return 1;
}
U WaitForSingleObject(H h,U ms){return tick==6?0:258;}
static int duplicate=1;
H CreateMutexA(H a,int owned,const char *s){assert(!owned&&strstr(s,"PrismPointer71"));return (H)4;}
U GetLastError(void){return duplicate?183:0;}
int main(void){
 assert(start()==0 && tick==0 && clips==0);
 duplicate=0;
 for(mode=0;mode<4;mode++){
  tick=clips=releases=warps=0;start();
  assert(clips==2&&releases==2&&warps==(mode==3));
  assert(bounds.l==0&&bounds.r==1920);
 }
 return 0;
}
