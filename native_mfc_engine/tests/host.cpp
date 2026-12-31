#include <afxwin.h>
#include "../src/probe.h"
#include <cstdio>
CWinApp app;
static int check(bool ok,const char* what){
    if(!ok)std::fprintf(stderr,"%s: %s\n",what,art81_mfc_probe_status());
    return ok?0:1;
}
static int height(HWND h){RECT r{};GetWindowRect(h,&r);return r.bottom-r.top;}
int main(){
    if(!AfxWinInit(GetModuleHandleW(nullptr),nullptr,GetCommandLineW(),0))return 1;
    auto frame=new CFrameWnd;
    if(!frame->Create(nullptr,L"SketchUp 2022 simulated MFC host",WS_OVERLAPPEDWINDOW,CRect(10,10,1110,810)))return 2;
    CWnd view;
    if(!view.Create(AfxRegisterWndClass(0),L"Model pane",WS_CHILD|WS_VISIBLE,CRect(0,0,1,1),frame,AFX_IDW_PANE_FIRST))return 3;
    frame->ShowWindow(SW_SHOWNORMAL);frame->RecalcLayout();frame->UpdateWindow();
    const int before=height(view.GetSafeHwnd());
    if(art81_mfc_probe_attach(view.GetSafeHwnd()))return 4;
    if(check(art81_mfc_probe_attach(frame->GetSafeHwnd())==1,"attach"))return 5;
    const auto rail=art81_mfc_probe_window();
    if(check(GetParent(rail)==frame->GetSafeHwnd() && (GetWindowLongPtrW(rail,GWL_STYLE)&WS_CHILD),"child"))return 6;
    if(check(height(view.GetSafeHwnd())<before,"pane reserved"))return 7;
    const int expanded=height(view.GetSafeHwnd());
    if(check(art81_mfc_probe_compact(1)==1&&height(view.GetSafeHwnd())>expanded,"collapse"))return 8;
    if(check(art81_mfc_probe_compact(0)==1&&height(view.GetSafeHwnd())==expanded,"expand"))return 9;
    if(check(art81_mfc_probe_detach()==1&&!IsWindow(rail)&&height(view.GetSafeHwnd())==before,"detach"))return 10;
    view.DestroyWindow();frame->DestroyWindow();return 0;
}
