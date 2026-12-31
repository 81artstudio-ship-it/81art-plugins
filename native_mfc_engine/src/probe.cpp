// Experimental native MFC layout proof. No host hooks, subclasses,
// private C++ object casts, direct viewport movement, or overlay windows.
#include <afxwin.h>
#include <afxpriv.h>
#define ART81_PROBE_EXPORT
#include "probe.h"
#include <algorithm>
#include <cstdlib>
#include <cwchar>
#include <cstdio>

namespace {
constexpr wchar_t cls[]=L"ART81_MFC_Reserved_Dock_Proof";
HWND parent=nullptr, pane=nullptr, rail=nullptr;
HMODULE module=nullptr;
const char* status="not attached";
bool compact=false;
unsigned layoutPasses=0, sizeParentCalls=0, visibleCalls=0, queryCalls=0;
char diagnostic[384]{};
int fail(const char* why){status=why;return 0;}
bool onThread(HWND hwnd){
    DWORD pid=0; const DWORD tid=GetWindowThreadProcessId(hwnd,&pid);
    return tid==GetCurrentThreadId() && pid==GetCurrentProcessId();
}
int height(HWND hwnd){
    auto dpi=GetDpiForWindow(hwnd);
    return MulDiv(compact?36:80,dpi?static_cast<int>(dpi):96,96);
}
RECT bounds(HWND hwnd){RECT r{};GetWindowRect(hwnd,&r);return r;}
int h(const RECT& r){return r.bottom-r.top;}
int w(const RECT& r){return r.right-r.left;}
bool overlaps(const RECT& a,const RECT& b){RECT r{};return IntersectRect(&r,&a,&b)!=FALSE;}
void requestLayout(HWND hwnd){
    RECT r{};GetClientRect(hwnd,&r);
    SendMessageW(hwnd,WM_SIZE,IsZoomed(hwnd)?SIZE_MAXIMIZED:SIZE_RESTORED,MAKELPARAM(w(r),h(r)));
    // MFC can defer frame layout until its idle-update pass.
    SendMessageW(hwnd,WM_IDLEUPDATECMDUI,TRUE,0);
}
LRESULT CALLBACK windowProc(HWND hwnd,UINT msg,WPARAM wp,LPARAM lp){
    switch(msg){
    case WM_SIZEPARENT:{
        ++sizeParentCalls;
        auto* layout=reinterpret_cast<AFX_SIZEPARENTPARAMS*>(lp);
        if(!layout || !IsWindowVisible(hwnd))return 0;
        ++visibleCalls;
        if(!layout->hDWP)++queryCalls;
        auto r=layout->rect;
        const int size=height(hwnd);
        if(w(r)<100||h(r)<size+100)return 0;
        r.bottom=r.top+size;
        layout->rect.top=r.bottom;
        layout->sizeTotal.cx=(std::max)(layout->sizeTotal.cx,static_cast<LONG>(w(r)));
        layout->sizeTotal.cy+=size;
        if(layout->hDWP){
            layout->hDWP=DeferWindowPos(layout->hDWP,hwnd,nullptr,r.left,r.top,w(r),h(r),SWP_NOZORDER|SWP_NOACTIVATE);
            if(layout->hDWP)++layoutPasses;
        }
        return 0;
    }
    case WM_ERASEBKGND:return 1;
    case WM_PAINT:{
        PAINTSTRUCT ps{};auto dc=BeginPaint(hwnd,&ps);RECT r{};GetClientRect(hwnd,&r);
        auto bg=CreateSolidBrush(RGB(25,26,30));FillRect(dc,&r,bg);DeleteObject(bg);
        SetBkMode(dc,TRANSPARENT);SetTextColor(dc,RGB(246,246,248));
        SelectObject(dc,GetStockObject(DEFAULT_GUI_FONT));r.left+=12;
        DrawTextW(dc,L"81ART WORKSPACE  |  Kiểm thử ghim MFC",-1,&r,DT_LEFT|DT_SINGLELINE|DT_VCENTER);
        EndPaint(hwnd,&ps);return 0;
    }
    case WM_NCDESTROY:
        if(rail==hwnd)rail=nullptr;
        break;
    default:break;
    }
    return DefWindowProcW(hwnd,msg,wp,lp);
}
bool registerClass(){
    if(!GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS|GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,reinterpret_cast<LPCWSTR>(&windowProc),&module))return false;
    WNDCLASSW wc{};wc.hInstance=module;wc.lpfnWndProc=windowProc;wc.lpszClassName=cls;wc.hCursor=LoadCursorW(nullptr,IDC_ARROW);
    if(RegisterClassW(&wc))return true;
    WNDCLASSW actual{};
    return GetLastError()==ERROR_CLASS_ALREADY_EXISTS && GetClassInfoW(module,cls,&actual)&&actual.lpfnWndProc==windowProc;
}
bool hostOk(HWND frame){
    if(!frame||!IsWindow(frame)||!onThread(frame)||GetAncestor(frame,GA_ROOT)!=frame||!IsWindowVisible(frame)||IsIconic(frame))return false;
    wchar_t name[256]{},title[512]{};
    GetClassNameW(frame,name,256);GetWindowTextW(frame,title,512);
    return wcsncmp(name,L"Afx",3)==0 && wcsstr(title,L"SketchUp") && GetModuleHandleW(L"mfc140u.dll");
}
void rollback(){
    const auto old=parent;
    if(rail&&IsWindow(rail))DestroyWindow(rail);
    rail=nullptr;pane=nullptr;parent=nullptr;compact=false;
    if(old&&IsWindow(old)&&onThread(old))requestLayout(old);
}
bool verified(const RECT& before,int expected,unsigned prior){
    if(!rail||!pane||!IsWindow(rail)||!IsWindow(pane)||layoutPasses==prior)return false;
    const auto after=bounds(pane), bar=bounds(rail);
    // Only accept genuine layout participation and a reduced model pane.
    return h(bar)==expected && w(bar)>100 && h(before)-h(after)>=expected-2 && !overlaps(after,bar);
}
}
int art81_mfc_probe_attach(HWND frame){
    if(rail)return fail("already attached");
    if(!hostOk(frame))return fail("not a same-thread visible SketchUp MFC frame");
    auto view=GetDlgItem(frame,AFX_IDW_PANE_FIRST);
    if(!view||GetParent(view)!=frame||!IsWindowVisible(view))return fail("no direct MFC leftover pane; no changes made");
    const auto before=bounds(view);if(w(before)<500||h(before)<300)return fail("pane too small");
    UINT id=0;
    for(UINT i=AFX_IDW_CONTROLBAR_FIRST+40;i<=AFX_IDW_CONTROLBAR_FIRST+79 && i<=AFX_IDW_CONTROLBAR_LAST;++i)if(!GetDlgItem(frame,i)){id=i;break;}
    if(!id||!registerClass())return fail("no free control-bar ID or class registration failed");
    parent=frame;pane=view;compact=false;layoutPasses=0;sizeParentCalls=0;visibleCalls=0;queryCalls=0;
    rail=CreateWindowExW(0,cls,L"",WS_CHILD|WS_CLIPSIBLINGS|WS_CLIPCHILDREN,0,0,0,0,frame,reinterpret_cast<HMENU>(static_cast<UINT_PTR>(id)),module,nullptr);
    if(!rail){rollback();return fail("child creation failed");}
    SetWindowPos(rail,HWND_TOP,0,0,0,0,SWP_NOMOVE|SWP_NOSIZE|SWP_NOACTIVATE|SWP_SHOWWINDOW);
    requestLayout(frame);
    if(!verified(before,height(frame),0)){
        const auto after=bounds(pane), bar=bounds(rail);
        std::snprintf(diagnostic,sizeof(diagnostic),
            "MFC layout rejected; messages=%u visible=%u queries=%u deferred=%u before=%d after=%d bar=%dx%d expected=%d overlap=%d; rolled back",
            sizeParentCalls,visibleCalls,queryCalls,layoutPasses,h(before),h(after),w(bar),h(bar),height(frame),overlaps(after,bar)?1:0);
        rollback();return fail(diagnostic);
    }
    status="MFC layout reserved; proof only";return 1;
}
int art81_mfc_probe_compact(int value){
    if(!rail||!onThread(parent))return fail("no same-thread dock");
    const bool next=value!=0;
    if(next==compact)return 1;
    const auto before=bounds(pane);const auto prior=layoutPasses;
    const int oldHeight=height(parent);compact=next;const int newHeight=height(parent);
    requestLayout(parent);
    const auto after=bounds(pane),bar=bounds(rail);
    if(layoutPasses==prior||h(bar)!=newHeight||std::abs((h(after)-h(before))-(oldHeight-newHeight))>2||overlaps(after,bar)){
        rollback();return fail("compact layout rejected; removed proof");
    }
    InvalidateRect(rail,nullptr,FALSE);return 1;
}
int art81_mfc_probe_detach(){
    if(parent&&!onThread(parent))return fail("not on host GUI thread");
    rollback();status="detached";return 1;
}
HWND art81_mfc_probe_window(){return rail;}
const char* art81_mfc_probe_status(){return status;}
