# Keybinds Reference

Defined in [`mango/.config/mango/config.conf`](../mango/.config/mango/config.conf) and searchable inside Quickshell via **Control Center -> Keybinds**.

---

## Shell, Launcher & Utilities

| Keybind | Action |
| :--- | :--- |
| `Alt + Return` | Spawn `kitty` |
| `Alt + Space` | Spawn `fuzzel` |
| `Super + W` | Toggle Quickshell Wallpaper Picker (`open-wallpaper-picker.sh`) |
| `Super + S` | Full-screen screenshot (`~/Pictures/Screenshots/` + clipboard, `screenshot.sh full`) |
| `Super + Shift + S` | Area screenshot (`~/Pictures/Screenshots/` + clipboard, `screenshot.sh area`) |
| `Print` | Area screenshot fallback (if keyboard has `Print`, `screenshot.sh area`) |
| `Super + L` | Lock screen (`swaylock -f -c 101119`) |
| `Super + Escape` | Open Fuzzel power menu (`~/.local/bin/powermenu`) |
| `Super + R` | Reload MangoWM configuration (`reload_config`) |
| `Super + M` | Quit MangoWM session (`quit`) |

## Media & Hardware Keys

| Keybind | Action |
| :--- | :--- |
| `XF86AudioRaiseVolume` | Increase volume by `5%` + show `VolumeOSD` |
| `XF86AudioLowerVolume` | Decrease volume by `5%` + show `VolumeOSD` |
| `XF86AudioMute` | Toggle audio mute + show `VolumeOSD` |
| `XF86MonBrightnessUp` | Increase backlight by `5%` + show `BrightnessOSD` |
| `XF86MonBrightnessDown` | Decrease backlight by `5%` + show `BrightnessOSD` |

---

## Window Management & Focus

| Keybind | Action |
| :--- | :--- |
| `Alt + Q` | Close focused window (`killclient`) |
| `Alt + Left/Right/Up/Down` | Focus window in direction (`focusdir`) |
| `Super + Shift + Left/Right/Up/Down` | Move window in direction (`move_client`) |
| `Ctrl + Shift + Left/Right/Up/Down` | Move floating window by `50px` (`movewin`) |
| `Ctrl + Alt + Left/Right/Up/Down` | Resize window by `50px` (`resizewin`) |
| `Alt + \` | Toggle floating (`togglefloating`) |
| `Alt + A` | Toggle maximize screen (`togglemaximizescreen`) |
| `Alt + F` | Toggle fullscreen (`togglefullscreen`) |
| `Alt + Shift + F` | Toggle fake fullscreen (`togglefakefullscreen`) |
| `Super + G` | Toggle global window (`toggleglobal`) |
| `Super + O` | Toggle overlay (`toggleoverlay`) |
| `Super + I` / `Super + Shift + I` | Minimize window / restore minimized |
| `Alt + Z` | Toggle scratchpad (`toggle_scratchpad`) |

---

## Tags, Monitors, Overview & Layouts

| Keybind | Action |
| :--- | :--- |
| `Ctrl + 1..9` | Switch to tag `1..9` (`view`) |
| `Alt + 1..9` | Move focused window to tag `1..9` (`tag`) |
| `Super + Left` / `Super + Right` | View previous / next tag (`viewtoleft` / `viewtoright`) |
| `Ctrl + Left` / `Ctrl + Right` | View previous / next occupied tag (`viewtoleft_have_client` / `viewtoright_have_client`) |
| `Ctrl + Super + Left` / `Right` | Send focused window to left / right tag (`tagtoleft` / `tagtoright`) |
| `Super + Tab` | Toggle workspace overview across all tags (`toggleworkspaceoverview,all`) |
| `Alt + Tab` | Cycle window switcher (`overcircle,next`) |
| `Super + N` | Switch tiling layout (`switch_layout`) |
| `Alt + E` | Set scroller proportion to `1.0` (`set_proportion,1.0`) |
| `Alt + X` | Cycle scroller proportion presets `0.5, 0.8, 1.0` (`switch_proportion_preset`) |
| `Alt + Super + Ctrl + Arrow` | Stack scroller windows (`scroller_stack`) |
| `Alt + Shift + Return` | Toggle dwindle split direction (`dwindle_toggle_split_direction`) |
| `Alt + Shift + Left` / `Right` | Focus left / right monitor (`focusmon`) |
| `Super + Alt + Left` / `Right` | Move window to left / right monitor (`tagmon`) |
| `Alt + Shift + X` / `Z` / `R` | Increase gaps / decrease gaps / toggle gaps |

---

## Mouse & Touchpad Gestures

| Input | Action |
| :--- | :--- |
| `Super + Left Click` | Move window (`moveresize,curmove`) |
| `Middle Click` | Toggle maximize (`togglemaximizescreen,0`) |
| `Super + Right Click` | Resize window (`moveresize,curresize`) |
| `Super + Scroll Up` / `Down` | Switch to previous / next occupied tag |
| 3-finger swipe (`L/R/U/D`) | Focus window in swipe direction (`focusdir`) |
| 4-finger swipe (`Left/Right`) | Switch to next / previous occupied tag |
| 4-finger swipe (`Up/Down`) | Enter / leave workspace overview |

---

## Quickshell UI Shortcuts

| Context | Key | Action |
| :--- | :--- | :--- |
| **WallpaperPicker** | `Left` / `Right` / `Up` / `Down` | Move selection across grid |
| **WallpaperPicker** | `Enter` | Apply selected wallpaper & regenerate Matugen palette |
| **WallpaperPicker** | `Escape` | Close picker |
| **Any Popup** (`ControlCenter`, `MediaPanel`, `UserProfile`, `KeybindsControl`, `ClipboardWidget`, `WifiQuickControl`, `BatteryWidget`, `LayoutWidget`, `BackgroundAppsWidget`) | `Escape` | Close active popup |
