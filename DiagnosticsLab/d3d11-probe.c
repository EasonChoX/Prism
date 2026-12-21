// SPDX-License-Identifier: MIT
#define COBJMACROS
#include <windows.h>
#include <d3d9.h>
#include <d3d11.h>
#include <stdio.h>
#define CHECK(name,call) do { HRESULT hr=(call); printf("stage=%s HRESULT=0x%08lx\n",name,(unsigned long)hr); if(FAILED(hr))return 1; }while(0)
static int test9(HWND w){
    IDirect3D9 *api=Direct3DCreate9(D3D_SDK_VERSION);
    if(!api)return 2;
    D3DPRESENT_PARAMETERS p={0};
    p.Windowed=TRUE;p.SwapEffect=D3DSWAPEFFECT_DISCARD;p.hDeviceWindow=w;
    IDirect3DDevice9 *device=NULL;
    CHECK("device9",IDirect3D9_CreateDevice(api,0,D3DDEVTYPE_HAL,w,D3DCREATE_SOFTWARE_VERTEXPROCESSING,&p,&device));
    for(int frame=0;frame<3;frame++){
    if(frame==2){p.BackBufferWidth=192;p.BackBufferHeight=128;CHECK("reset9",IDirect3DDevice9_Reset(device,&p));}
    CHECK("clear9",IDirect3DDevice9_Clear(device,0,NULL,D3DCLEAR_TARGET,0xff0080ff,1,0));
    IDirect3DSurface9 *src=NULL,*dst=NULL; D3DSURFACE_DESC desc; D3DLOCKED_RECT lock;
    CHECK("target9",IDirect3DDevice9_GetRenderTarget(device,0,&src));
    CHECK("desc9",IDirect3DSurface9_GetDesc(src,&desc));
    if(desc.Format!=D3DFMT_X8R8G8B8 && desc.Format!=D3DFMT_A8R8G8B8)return 6;
    CHECK("stage9",IDirect3DDevice9_CreateOffscreenPlainSurface(device,desc.Width,desc.Height,desc.Format,D3DPOOL_SYSTEMMEM,&dst,NULL));
    CHECK("copy9",IDirect3DDevice9_GetRenderTargetData(device,src,dst));
    CHECK("lock9",IDirect3DSurface9_LockRect(dst,&lock,NULL,D3DLOCK_READONLY));
    DWORD rgb=(*(DWORD*)lock.pBits)&0xffffff;
    CHECK("unlock9",IDirect3DSurface9_UnlockRect(dst));
    IDirect3DSurface9_Release(dst);IDirect3DSurface9_Release(src);
    printf("pixel=%06lx frame=%d\n",rgb,frame);if(rgb!=0x0080ff)return 5;
    CHECK("present9",IDirect3DDevice9_Present(device,NULL,NULL,NULL,NULL));
    Sleep(100);}
    IDirect3DDevice9_Release(device);IDirect3D9_Release(api);return 0;
}
static int test11(HWND w){
    ID3D11Device *d=NULL;ID3D11DeviceContext *c=NULL;IDXGISwapChain *s=NULL;
    DXGI_SWAP_CHAIN_DESC desc={0};
    desc.BufferDesc.Format=DXGI_FORMAT_R8G8B8A8_UNORM;desc.SampleDesc.Count=1;
    desc.BufferUsage=DXGI_USAGE_RENDER_TARGET_OUTPUT;desc.BufferCount=1;desc.OutputWindow=w;desc.Windowed=TRUE;
    D3D_FEATURE_LEVEL level=0,levels[]={D3D_FEATURE_LEVEL_11_0,D3D_FEATURE_LEVEL_10_1,D3D_FEATURE_LEVEL_10_0};
    CHECK("device11",D3D11CreateDeviceAndSwapChain(NULL,D3D_DRIVER_TYPE_HARDWARE,NULL,0,levels,3,D3D11_SDK_VERSION,&desc,&s,&d,&level,&c));
    printf("feature=0x%x\n",(unsigned)level);
    for(int frame=0;frame<3;frame++){
    if(frame==2){CHECK("resize11",IDXGISwapChain_ResizeBuffers(s,0,192,128,DXGI_FORMAT_UNKNOWN,0));}
    ID3D11Texture2D *t=NULL;ID3D11RenderTargetView *view=NULL;
    CHECK("buffer11",IDXGISwapChain_GetBuffer(s,0,&IID_ID3D11Texture2D,(void**)&t));
    CHECK("view11",ID3D11Device_CreateRenderTargetView(d,(ID3D11Resource*)t,NULL,&view));
    const float blue[]={0,0.5f,1,1};
    ID3D11DeviceContext_ClearRenderTargetView(c,view,blue);
    D3D11_TEXTURE2D_DESC td; ID3D11Texture2D *dst=NULL; D3D11_MAPPED_SUBRESOURCE read;
    ID3D11Texture2D_GetDesc(t,&td);td.Usage=D3D11_USAGE_STAGING;td.BindFlags=td.MiscFlags=0;td.CPUAccessFlags=D3D11_CPU_ACCESS_READ;
    CHECK("stage11",ID3D11Device_CreateTexture2D(d,&td,NULL,&dst));
    ID3D11DeviceContext_CopyResource(c,(ID3D11Resource*)dst,(ID3D11Resource*)t);
    CHECK("map11",ID3D11DeviceContext_Map(c,(ID3D11Resource*)dst,0,D3D11_MAP_READ,0,&read));
    DWORD rgba=*(DWORD*)read.pData;
    ID3D11DeviceContext_Unmap(c,(ID3D11Resource*)dst,0);ID3D11Texture2D_Release(dst);
    printf("pixel=%08lx frame=%d\n",rgba,frame);if(rgba!=0xffff8000 && rgba!=0xffff7f00)return 5;
    CHECK("present11",IDXGISwapChain_Present(s,0,0));
    Sleep(100);
    ID3D11RenderTargetView_Release(view);ID3D11Texture2D_Release(t);}
    IDXGISwapChain_Release(s);ID3D11DeviceContext_Release(c);ID3D11Device_Release(d);return 0;
}
int main(int argc,char **argv){
    setbuf(stdout,NULL);
    printf("arch=%u\n",(unsigned)(8*sizeof(void*)));
    if(argc!=2)return 3;
    if(!strcmp(argv[1],"cpu"))return 0;
    HWND w=CreateWindowA("STATIC","Prism Lab",WS_OVERLAPPEDWINDOW|WS_VISIBLE,100,100,320,240,NULL,NULL,NULL,NULL);
    if(!w)return 4;
    int result=!strcmp(argv[1],"9")?test9(w):test11(w);
    DestroyWindow(w);return result;
}
