#pragma once
// 81ART Native Ribbon Engine — isolated C ABI. All calls on SketchUp's UI thread.
#if defined(_WIN32)
# if defined(ART81_RIBBON_BUILD)
#  define ART81_API extern "C" __declspec(dllexport)
# else
#  define ART81_API extern "C" __declspec(dllimport)
# endif
#else
# define ART81_API extern "C" __attribute__((visibility("default")))
#endif
ART81_API int art81_ribbon_attach();
ART81_API int art81_ribbon_set_catalog(const char* utf8, int bytes);
ART81_API int art81_ribbon_poll(char* utf8, int capacity);
ART81_API int art81_ribbon_detach();
ART81_API int art81_ribbon_status(char* utf8, int capacity);
