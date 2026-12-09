# Architecture & Theming Pipeline

This setup treats **MangoWM** as the Wayland compositor, **Quickshell** as the unified status bar, notification daemon, OSD, and control center, and **Matugen** as the single source of truth for colors across all applications.

---

## System Overview

```mermaid
flowchart LR
    M["MangoWM (~/.config/mango/config.conf)"]
    MMSG["mmsg IPC (watch / get / dispatch)"]
    QS["Quickshell (~/.config/quickshell/shell.qml)"]
    SWAYBG["swaybg (wallpaper layer)"]
    MAT["Matugen (~/.config/matugen/config.toml)"]

    M -- "exec_once & keybinds" --> QS
    M <-- "tags, layouts, reload_config" --> MMSG
    MMSG <-- "all-tags & setlayout" --> QS
    QS -- "wallpaper-transition.sh" --> SWAYBG
    QS -- "image / mode" --> MAT

    MAT --> QS_JSON["quickshell/matugen-colors.json"]
    MAT --> M_CONF["mango/matugen-colors.conf"]
    MAT --> K_CONF["kitty/current-theme.conf"]
    MAT --> F_INI["fuzzel/fuzzel.ini"]
    MAT --> N_LUA["nvim/colors/matugen.lua"]

    QS_JSON -- "PaletteLoader.reload()" --> QS
    M_CONF -- "mmsg dispatch reload_config" --> M
    K_CONF -- "kitty @ set-colors" --> KITTY["Running Kitty windows"]
    N_LUA -- "fs_event watcher" --> NVIM["Running Neovim instances"]
```

---

## Startup Sequence

When MangoWM starts, the `exec_once` block in `mango/.config/mango/config.conf` launches:

1. `swaybg -i "$HOME/Pictures/walls/wallhaven-po5ykj.jpg"` — Renders the initial wallpaper before Quickshell completes startup.
2. `qs --no-duplicate -p "$HOME/.config/quickshell"` — Starts the Quickshell session (`shell.qml`), which:
   - Calls `PaletteLoader.reload()` to apply `matugen-colors.json` over the fallback Tokyo Night palette in `Theme.qml`.
   - Calls `Wallpaper.refresh()` and `Wallpaper.detect()` to index `~/Pictures/walls`, read `wallpaper.state`, and sync `swaybg` + Matugen if the saved wallpaper differs.
   - Starts the D-Bus `NotificationServer`, `NotificationToasts`, `VolumeOSD`, `BrightnessOSD`, `WallpaperPicker`, IPC handlers, and `Bar`.
3. `clipboard-watch.sh` — Starts `wl-paste --type text --watch cliphist store` (idempotent; skips if already running for the current user).
4. `openrgb`, `pipewire`, `pipewire-pulse`, `wireplumber` — Starts RGB and audio stack daemons.

---

## Dynamic Theming Pipeline

Colors can change from three places:
- Selecting a wallpaper in **WallpaperPicker** (`Super + W`) or **WallpaperControl** / **WallpaperAction** inside the Control Center.
- Toggling **Dark / Light** in **ThemeModeControl** (`set-theme-mode.sh`).
- Launching Quickshell when `wallpaper.state` differs from the running `swaybg` wallpaper.

When a wallpaper or mode changes:

1. **Wallpaper switch** (`wallpaper-transition.sh`):
   - Kills any running `swaybg`, waits `0.08s`, and spawns `setsid swaybg -i "$new"` once to avoid multi-restart Wayland layer flicker.
   - Persists the path to `~/.config/quickshell/wallpaper.state` (and mode `dark`/`light` to `~/.config/quickshell/theme-mode`).
2. **Palette extraction** (`matugen image "<path>" -m "<mode>"`):
   - Uses `prefer = "saturation"` from `matugen/.config/matugen/config.toml` and renders 5 outputs from `matugen/.config/matugen/templates/`:
     - `quickshell.json` -> `~/.config/quickshell/matugen-colors.json`
     - `mango-colors.conf` -> `~/.config/mango/matugen-colors.conf`
     - `kitty.conf` -> `~/.config/kitty/current-theme.conf`
     - `fuzzel.ini` -> `~/.config/fuzzel/fuzzel.ini`
     - `nvim.lua` -> `~/.config/nvim/colors/matugen.lua`
3. **Live propagation**:
   - **Quickshell**: `PaletteLoader.reload()` parses `matugen-colors.json` via `ColorScheme.loadColors()`, updating `Theme.*` properties which smoothly animate over `500ms` (`ColorAnimation` with `Easing.InOutQuad`).
   - **Kitty**: `kitty @ set-colors --all --configured "$XDG_CONFIG_HOME/kitty/current-theme.conf"` updates all open Kitty windows (enabled by `allow_remote_control yes` in `kitty.conf`).
   - **MangoWM**: `mmsg dispatch reload_config` re-reads `config.conf` and its trailing `source=~/.config/mango/matugen-colors.conf`, updating window borders, tab bars, title message bars, and jump labels.
   - **Neovim**: `nvim/.config/nvim/lua/plugins/ui.lua` loads `colors/matugen.lua` (falling back to `onedark`), keeps floating/editor backgrounds transparent, syncs `lualine` and Telescope highlights on `ColorScheme`, and watches `colors/matugen.lua` with `vim.uv.new_fs_event()` for live reloads.
   - **Fuzzel**: Reads `~/.config/fuzzel/fuzzel.ini` on each invocation.

---

## MangoWM <-> Quickshell Integration

- **Workspaces (`Workspaces.qml`)**: Checks `MANGO_INSTANCE_SIGNATURE`, streams live JSON tag status from `mmsg watch all-tags`, and switches tags on click via `mmsg dispatch view,<tag>,0`. Shows urgent (`Theme.red`), active (`Theme.cyan`), occupied (`Theme.blue`), and empty (`Theme.muted`) tags.
- **Layouts (`LayoutWidget.qml` + `LayoutControl.qml`)**: Fetches available layouts (`mmsg get layouts`) and active tag layout symbol (`mmsg get all-tags`), and switches layouts with `mmsg dispatch setlayout,<name>`.
- **Keybinds Viewer (`KeybindsControl.qml`)**: Parses `bind=` lines directly from `~/.config/mango/config.conf` into a searchable overlay.
- **Logout (`UserProfile.qml`)**: Uses `mmsg dispatch quit`.

---

## Why `install.sh` Symlinks Sources and Seeds Generated Files

`install.sh` distinguishes between **source files** and **runtime/generated files**:

- **Symlinked** (file-level links mirroring directory trees): QML files, shell/Python scripts, `mango/config.conf`, `matugen/config.toml` and `templates/`, `kitty.conf`, Neovim `lua/` config, `~/.local/bin/powermenu`, and individual wallpapers in `~/Pictures/walls/`.
  - Preserves unrelated files in shared directories like `~/.local/bin/` and `~/Pictures/walls/`.
- **Seeded** (copied once if absent, then regenerated by `matugen`): `matugen-colors.json`, `theme-mode`, `wallpaper.state`, `profile-picture`, `mango/matugen-colors.conf`, `kitty/current-theme.conf`, `fuzzel/fuzzel.ini`, and `nvim/colors/matugen.lua`.
  - Prevents wallpaper or theme changes from creating noisy diffs in your Git working tree.
