#include "Engine74.h"
#include <stdio.h>
#include <assert.h>
#define B(n) pce74_bit(n)
int main(void) {
    const int widths[]={0,32,64},apis[]={0,9,11,12};
    long n=0;
    for(int i=0;i<3;i++) for(int j=0;j<4;j++) for(int allowed=0;allowed<128;allowed+=2)
    for(int failed=0;failed<128;failed+=2) for(int hint=0;hint<7;hint++) {
        int width=widths[i],api=apis[j];
        int pick=pce74_route(width,api,allowed,failed,0,0,hint,1,0);
        int available=allowed & ~failed;
        assert(pick==0 || (available & B(pick)));
        if(!width || api==12 || !api) assert(pick==0 || pick==P74_STEAM);
        if(width!=32) assert(pick!=P74_VK32 && pick!=P74_GL32 && pick!=P74_UNITY);
        if(width!=64 || api!=11) assert(pick!=P74_WINE);
        assert(pick!=P74_METAL);
        int restricted=pce74_route(width,api,allowed,failed,0,P74_WINE,hint,1,1);
        assert(restricted==((available&B(P74_STEAM))?P74_STEAM:0));
        n++;
    }
    assert(pce74_route(32,9,126,0,0,0,3,0,0)==3);
    assert(pce74_route(32,9,126,8,0,0,3,0,0)==2);
    assert(pce74_route(32,11,126,0,0,0,3,1,0)==4);
    assert(pce74_route(32,11,126,0,0,2,3,1,0)==2);
    assert(pce74_route(32,11,126,8,3,2,0,0,0)==3);
    assert(pce74_route(64,11,126,0,2,0,0,0,0)==0);
    assert(pce74_route(32,11,126,0,6,0,0,0,0)==0);
    assert(pce74_route(64,12,126,0,5,0,0,0,0)==0);
    assert(pce74_route(64,11,126,2,0,0,0,0,0)==5);
    assert(pce74_route(64,11,126,34,0,0,0,0,0)==0);
    for(int m=0;m<2048;m++) {
        int r=pce74_retry(m&1,(m&2)?45000:44999,!(m&4),!(m&8),!(m&16),m&32,m&64,
                          m&128,!(m&256),!(m&512),m&1024);
        assert(r==(m==0));
    }
    printf("PASS PCE74 %ld routing combinations, 10 priority checks and 2048 retry cases\n",n);
}
