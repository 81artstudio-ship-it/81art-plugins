# 81ART Native Ribbon Engine — development source (2026 first)

**Not an installable or released plugin. No change to `versions.json`.** This is a Qt 6 C++ native widget proof of concept, not HtmlDialog positioning: it inserts an immovable `QToolBar` as a dedicated row below the existing menu and above the first top toolbar, leaving SketchUp's normal layout to allocate the space. It uses its own 81ART design and the existing Ruby catalog; no other plugin UI or source was copied.

## Architecture

- `src/bridge.cpp`: uses the *existing* Qt `QApplication` on its GUI thread. Requires a uniquely identifiable SketchUp `QMainWindow`, a visible top-toolbar anchor, and an exact match between runtime and compile-time Qt version. Does not launch another Qt application, use `SetParent`, subclass the Win32 frame or modify registry.
- Add native toolbar and a row break above the existing toolbar. Set movable and floatable false; only allow top toolbar area. Remove only the break added by this module on detach. All widget ownership stays with Qt.
- Uses a bounded JSON event queue and C ABI; Ruby timer polls command IDs on SketchUp's main thread. Existing `ART81::Tools` catalog, validation, favorites and preferences remain authoritative.
- `ruby/native_ribbon.rb`: development adapter; deliberately not required by the current shipping core. No DLL generated or signed in the current environment.
- `tests/host_test.cpp`: executable test in a simulated Qt QMainWindow; verifies top order, non-movable flags, viewport layout, resize and cleanup. This is not an actual SketchUp test.

## Build on Windows (SketchUp 2026 target)

1. In an authorized Windows test installation, identify the **exact** Qt6Core/Qt6Widgets runtime version, x64 architecture and MSVC ABI shipped with SketchUp. Do not guess a Qt version or distribute SketchUp's binaries. Install a matching Qt SDK and MSVC toolchain with appropriate licenses.
2. Run in the x64 developer prompt (substitute exact Qt version/prefix):
   ```powershell
   cmake -S . -B build -A x64 -DART81_HOST_QT_VERSION=<exact-version> -DCMAKE_PREFIX_PATH=<matching-Qt-prefix>
   cmake --build build --config Release
   ctest --test-dir build -C Release --output-on-failure
   ```
3. Test the generated library only in a disposable or backed-up SketchUp test environment. Verify checksum, then load the dev adapter from the Ruby console, and explicitly start it with the absolute library path + SHA256. Do not integrate automatic loading into main until real-host acceptance.

## Acceptance before publication

- Fresh SketchUp 2026, new and existing models: native row below menu and before all toolbars; no titlebar, no drag, no hiding or overlap of viewport or tools. Login/startup/empty model, DPI 100/125/150/200%, dual monitor, maximize/minimize, resize, rerender, scene tabs, restart, unload and plugin upgrade.
- Verify command dispatch against real 81ART plugin catalog, disabled flags, search, favorites, user preferences, and failure fallback. No duplicate toolbar, no corrupted toolbar arrangement; detach only own widgets. Check compatibility for each 2026 maintenance version intended for release.
- Only after 2026 is accepted: Qt backend for 2023 with exact runtime/ABI; separate MFC backend for 2022. Do not load Qt 6 DLL into 2022, or assume binary compatibility across releases. The 2022 backend is intentionally unimplemented pending Windows host inspection.
- Publish RBZ/manifest after successful real SketchUp validation, leaving all other plugin packages unchanged.

## Status

Source only. The available Linux environment lacks Qt development headers and a Windows SketchUp 2026 process; neither the native DLL nor simulated C++ host has been built or run. **No production deployment claim.**
