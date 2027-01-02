# 81ART repository development instructions

Before changing or adding any 81ART SketchUp plugin, read docs/81ART_ARCHITECTURE.md and follow the existing 81ART Tools runtime/contract standards.

- Define one owner per business capability. Reuse the owner's versioned Runtime service instead of copying algorithms, reading private storage, or calling another plugin's internal module.
- Cabinet owns the shared learned construction library and template fit; Drawer owns basic boxes and selection tools; AI Agent orchestrates services; Tools owns lifecycle, updater, locking and registration; Workspace owns navigation.
- Cross-plugin model mutations must be executed under the owning plugin's lease, not nested under another owner's mutation. One model operation and Undo by the owner; preserve input on failure.
- Keep user-owned data outside the installed plugin, retain existing local records and compatibility APIs; do not silently overwrite/remove samples. Version a new API for incompatible changes.
- Maintain Ruby/SketchUp compatibility for 2022, 2023 and 2026. Include all Ruby source paths in art81_contract.json and verify RBZ CRC, SHA256, manifest size, loader version, and production updater contract. Release dependent packages together when necessary.
- Validate service availability, owner locking, model rollback, existing data and feature regression. Document what remains untested in native SketchUp; do not label unverified geometry production-ready.
- Update the capability/ownership map when adding or relocating a feature.
