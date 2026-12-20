# Before Light

Recreation of the complete **After Dark** (Berkeley Systems, 1989–1999) screensaver
catalog as live wallpapers for Windows and Linux — modern rendering, original layouts.

- Engine: Godot 4.8 (single codebase → Windows + Linux)
- Entry: `godot --path . -- <module>` (default `starfield`)
- Resolution-safe by contract: modules draw against the live viewport size
  (tested targets: 5440×1440 spanned and standard 16:9)
- Catalog + status: `scripts/registry.gd` (`implemented` / `planned`)

## Live wallpaper usage
- **Windows:** Lively Wallpaper (free) → add app → `before_light.exe -- <module>`;
  or run borderless-maximized directly (`--fullscreen`).
- **Linux/X11:** launch with `--fullscreen`; or pin below icons via
  `wmctrl -r :ACTIVE: -b add,below`. Hyprland: windowrule `workspace ..., noanim` +
  layer `background`. Wayland compositors vary; docs per target in docs/.

## Status
Wave 1 (10 flagship modules) implemented; remainder implemented in waves via the
module contract in `scripts/module_base.gd`.
