# Before Light

Recreation of the complete **After Dark** (Berkeley Systems, 1989–1999) screensaver
catalog as live wallpapers for Windows and Linux — modern rendering, original layouts.

- Engine: Godot 4.8 (single codebase → Windows + Linux)
- Entry: `godot --path . -- <module>` (default `starfield`)
- Resolution-safe by contract: modules draw against the live viewport size
  (tested targets: 5440×1440 spanned and standard 16:9)
- Catalog + status: `scripts/registry.gd` (`implemented` / `unverified` / `planned`)

## Live wallpaper usage
- **Windows:** Lively Wallpaper (free) → add app → `before_light.exe -- <module>`;
  or run borderless-maximized directly (`--fullscreen`).
- **Linux/X11:** launch with `--fullscreen`; or pin below icons via
  `wmctrl -r :ACTIVE: -b add,below`. Hyprland: windowrule `workspace ..., noanim` +
  layer `background`. Wayland compositors vary; docs per target in docs/.

## Status
93 modules in the registry; **33 are implemented and shown in the app** — every one a
port verified against vendored original sources in `assets/ad/` (per
`docs/ref_mapping.json`; 32 art-backed + starfield). The other 60 are `unverified`:
built during earlier waves but lacking a verifiable source file, so per policy they
stay hidden from the browser until each is sourced and audited
(audit wave of 12/24: all 33 audited by parallel review — 19 faithful as-is,
14 rewritten to their real AD data). Windows release binary is exported from this
project (`exports/`, gitignored); Linux builds via the `Linux` export preset.
