#pragma once
#include <windows.h>
#ifdef ART81_PROBE_EXPORT
#define ART81_API __declspec(dllexport)
#else
#define ART81_API __declspec(dllimport)
#endif
extern "C" {
ART81_API int art81_mfc_probe_attach(HWND frame);
ART81_API int art81_mfc_probe_compact(int compact);
ART81_API int art81_mfc_probe_detach();
ART81_API HWND art81_mfc_probe_window();
ART81_API const char* art81_mfc_probe_status();
}
