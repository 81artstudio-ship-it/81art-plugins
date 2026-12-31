# 81ART Workspace 2022 native MFC layout experiment

Observed user host: SketchUp 22.0.316, Ruby 2.7.2, x64, MFC mfc140u.dll, Afx top-level window, Qt not loaded. The 2023 Qt5 and 2026 Qt6 bridges are separate.

This proof tests whether a genuine child can participate in the MFC frame's control-bar layout through WM_SIZEPARENT, using the installed Microsoft MFC SDK header rather than guessing structure offsets. It does not subclass, reparent existing windows, or manually resize the model pane. It rejects ambiguous hosts, wrong threads, missing direct leftover panes, and rolls back if the model pane does not give up space. The proof only draws a label; it is not the final Workspace UI and is not wired into the Ruby updater. Windows CI exercises a simulated CFrameWnd, including reserved pane, collapse, expand, and restore. Real SketchUp acceptance and full icon/catalog UI integration are required before production. The current main releases and versions.json remain unchanged.
