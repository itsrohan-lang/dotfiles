# Customization Guide

## 1. Adding Wallpapers

Drop `.png`, `.jpg`, `.jpeg`, `.webp`, or `.bmp` images into `~/Pictures/walls/` (or `wallpapers/Pictures/walls/` in this repo). `WallpaperPicker` (`Super + W`) and `WallpaperControl` scan `~/Pictures/walls/` automatically.

To change the initial fallback wallpaper used on MangoWM startup, update:
- `exec_once=swaybg -i ...` in [`mango/.config/mango/config.conf`](../mango/.config/mango/config.conf)
- `~/.config/quickshell/wallpaper.state`

---

## 2. Fonts, Sizing & Fallback Colors (`Theme.qml`)

Edit [`quickshell/.config/quickshell/components/Theme.qml`](../quickshell/.config/quickshell/components/Theme.qml):

- `fontFamily`: Default `"JetBrainsMono Nerd Font"`
- `fontSize`: Default `14`
- `barHeight`: Default `32`
- `barOpacity` / `panelOpacity`: Default `1.0`
- Color tokens (`bg`, `fg`, `surface`, `primary`, `secondary`, `tertiary`, etc.): Used as the Tokyo Night fallback before `PaletteLoader` loads `matugen-colors.json`.

---

## 3. Distro Logo & User Profile

- **Bar Logo** ([`Bar.qml`](../quickshell/.config/quickshell/components/Bar.qml)): Defaults to `/usr/share/pixmaps/artixlinux-logo.png` and automatically falls back to a Nerd Font Linux glyph (`\uf303`) on other distributions. Point `distroLogoImage.source` to your distro's icon file if you want a custom image.
- **User Card** ([`UserProfile.qml`](../quickshell/.config/quickshell/components/UserProfile.qml)): Automatically reads `$USER`, `$HOME`, and `/etc/os-release` (`PRETTY_NAME`). Click **Change picture** in the card to pick any image from `~/Pictures`.

---

## 4. Control Center Applications (`AppsControl.qml`)

[`AppsControl.qml`](../quickshell/.config/quickshell/components/AppsControl.qml) launches Flatpak apps (`com.bitwarden.desktop`, `org.localsend.localsend_app`). Edit its `model` array and `launch()` helper to add native binaries or additional Flatpaks.

---

## 5. Matugen Templates & Optional `swaylock` Integration

Matugen configuration lives in [`matugen/.config/matugen/config.toml`](../matugen/.config/matugen/config.toml).

An additional template for `swaylock` is already provided at [`matugen/.config/matugen/templates/swaylock.conf`](../matugen/.config/matugen/templates/swaylock.conf). To enable dynamic lockscreen theming:

1. Add a `[templates.swaylock]` section to `matugen/.config/matugen/config.toml`:
   ```toml
   [templates.swaylock]
   input_path = "~/.config/matugen/templates/swaylock.conf"
   output_path = "~/.config/swaylock/config"
   ```
2. Update lock commands in `mango/.config/mango/config.conf`, `bin/.local/bin/powermenu`, and `UserProfile.qml` to invoke `swaylock -f` (so `swaylock` reads `~/.config/swaylock/config`).

---

## 6. Calendar Sync (`calendar-sync.py`)

`CalendarView` supports both offline local events and remote **CalDAV** calendars (Nextcloud, Fastmail, iCloud, Google, etc.) using Basic Auth over HTTPS.

- **UI**: Expand the calendar inside **Control Center** -> click **Add event** or **Calendar accounts**.
- **CLI**:
  ```sh
  # Add a CalDAV account (stored with 0600 permissions in ~/.config/quickshell/calendar-accounts.json)
  python3 ~/.config/quickshell/calendar-sync.py add personal "https://caldav.example.com/" "user@example.com" "app-password"

  # Sync upcoming 180 days of events
  python3 ~/.config/quickshell/calendar-sync.py sync

  # Add a local event
  python3 ~/.config/quickshell/calendar-sync.py add-local-event "Dentist" "2026-12-15" "14:00" "15:00"
  ```

---

## 7. MangoWM Layouts & Visual Effects

In [`mango/.config/mango/config.conf`](../mango/.config/mango/config.conf):
- Default per-tag layouts (`1..9`) are configured via `tag_rule=id:<n>,layout_name:tile`. Supported layout names: `tile`, `scroller`, `grid`, `deck`, `monocle`, `center_tile`, `vertical_tile`, `vertical_scroller`.
- Blur (`blur=1`, `blur_layer=1`), shadows (`shadows=1`), window gaps (`gap_inner_*`, `gap_outer_*`), and slide/fade animations can all be tuned in `config.conf` and applied live with `Super + R`.
