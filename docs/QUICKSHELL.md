# Quickshell Components, IPC & Scripts Reference

Entry point: [`quickshell/.config/quickshell/shell.qml`](../quickshell/.config/quickshell/shell.qml)

---

## Singletons (`components/qmldir`)

| Singleton | File | Purpose |
| :--- | :--- | :--- |
| `Theme` | `Theme.qml` | Design tokens (`fontFamily`, `fontSize: 14`, `barHeight: 32`, `barOpacity`, `panelOpacity`, animation durations), animated semantic colors (Tokyo Night fallback), single-panel state (`activePanel`, `togglePanel()`, `closePanels()`, `anchoredPopupX()`), and portable XDG/home path helpers (`homeDir`, `xdgConfigDir`, `quickshellDir`, `mangoConfigFile`, `calendarSyncScript`, `expandHome()`). |
| `ColorScheme` | `ColorScheme.qml` | Parses `matugen-colors.json` and maps Material tokens (`background`, `surface`, `surfaceHigh`, `primary`, `secondary`, `tertiary`, `error`, etc.) onto `Theme` properties. |
| `PaletteLoader` | `PaletteLoader.qml` | Runs `cat` on `~/.config/quickshell/matugen-colors.json` on startup and whenever `reload()` is called. |
| `Notify` | `Notify.qml` | In-memory notification store (`maxItems: 50`), toast queue, and Do Not Disturb (`dnd`) toggle. |
| `Wallpaper` | `Wallpaper.qml` | Scans `~/Pictures/walls` (`.png`, `.jpg`, `.jpeg`, `.webp`, `.bmp`), detects running `swaybg`, persists `wallpaper.state`, triggers `wallpaper-transition.sh` and `matugen`, reloads PaletteLoader, Kitty, and MangoWM. |

---

## Bar Layout (`Bar.qml`)

Top-anchored `PanelWindow` (`32px` tall, `exclusiveZone: 32`). Every bar popup uses the shared [`BarPopup.qml`](../quickshell/.config/quickshell/components/BarPopup.qml) (`WlrLayer.Overlay`, `WlrKeyboardFocus.Exclusive`, `y: 4`, click-outside dismissal) bound to `Theme.activePanel` so only one panel is open at a time:

| Position | Component | Details |
| :--- | :--- | :--- |
| Left | Distro logo (`distroLogo`) | Displays `/usr/share/pixmaps/artixlinux-logo.png` (or fallback Nerd Font icon) tinted `Theme.cyan`; click opens `UserProfile`. |
| Left | `Workspaces` | Tags `1..9` synced to `root.screen.name` via `mmsg watch all-tags`. |
| Center | `MediaPlayer` | Appears when an MPRIS player is active; displays track/artist and previous, play/pause, next buttons. Clicking the title toggles `MediaPanel`. |
| Right | `SystemStats` | Polls `/proc/stat`, `/proc/meminfo`, and `ps` every `2s`. Shows CPU% and RAM%; clicking opens per-core CPU grid or Swap + top-RAM process popup. |
| Right | `LayoutWidget` | Displays active MangoWM layout symbol/name; clicking opens `LayoutControl` popup. |
| Right | `BackgroundAppsWidget` | Polls user processes via `ps` every `5s` (`quickshell`, `mango`, `qs` excluded); displays count and popup with CPU%/MEM% and **Kill** action. |
| Right | `ClipboardWidget` | Searchable `cliphist list` popup with click-to-copy (`wl-copy`), item delete (`cliphist delete-query`), and `Delete all` (`cliphist wipe`). |
| Right | `WifiQuickControl` | Polls `connmanctl technologies` and `connmanctl services` every `5s`; popup toggles Wi-Fi power, connects/disconnects networks, and prompts for passphrases. |
| Right | `BatteryWidget` | Visible when `/sys/class/power_supply/BAT*` exists. Polls every `30s`, estimates time remaining, sends low-battery D-Bus notification (`<= 15%`), and opens a popup listing top CPU consumers. |
| Right | DND indicator | Appears in `Theme.yellow` when `Notify.dnd` is active; click opens `ControlCenter`. |
| Right | `ClockWidget` | Displays `ddd, dd  HH:mm`; click toggles `ControlCenter`. |

---

## Popups, Overlays & OSDs

### `ControlCenter.qml` (`400px` wide, max `640px` tall)
Scrollable popup anchored below `ClockWidget`, containing:
1. **`NotificationList`** — Tracked desktop notifications with dismiss, action invocation, and **Clear all**.
2. **`CalendarView`** — Collapsed 7-day strip or expandable month view with local and CalDAV events (`CalendarEventForm` modal for adding events).
3. **`CalendarAccountsControl`** — Add, list, sync, and remove CalDAV accounts via `calendar-sync.py` (auto-syncs every 15 minutes when accounts exist).
4. **`ThemeModeControl`** — Switches `dark` / `light` theme via `set-theme-mode.sh`.
5. **`AppsControl`** — Quick launchers for `com.bitwarden.desktop` and `org.localsend.localsend_app` via `flatpak run`.
6. **`VolumeControl`** — PipeWire default sink slider & mute toggle (`Quickshell.Services.Pipewire`).
7. **`BrightnessControl`** — Shown automatically when a backlight exists; uses `brightnessctl` or `/sys/class/backlight/*`.
8. **`BluetoothControl`** — Adapter power toggle and paired/connected device list with battery percentages (`Quickshell.Bluetooth`).
9. **`DndControl`** — Toggles `Notify.setDnd()`.
10. **`WallpaperAction`** — One-click random wallpaper button (`Wallpaper.apply()`).
11. **`PowerProfileControl`** — Switches `performance`, `balanced`, `power-saver` via `powerprofilesctl`.
12. **`ScreenshotControl`** — Checks for `grim` and `slurp`; closes the Control Center and captures either a **Full** screen or selected **Area** after `250ms` via `screenshot.sh`.
13. **`KeybindsControl`** — Opens a `620x620` searchable overlay parsing `bind=` entries from `~/.config/mango/config.conf`.

*(Note: `NetworkControl.qml` and `WallpaperControl.qml` are also included in `components/` as reusable Control Center modules for combined Ethernet/Wi-Fi management and a 3-column inline wallpaper grid.)*

### `UserProfile.qml` & `ProfilePicturePicker.qml`
- Shows avatar (saved in `~/.config/quickshell/profile-picture`), username (`$USER`), OS name (`/etc/os-release`), session uptime (`/proc/uptime`), home disk usage (`df -h /home`), and `$HOME`.
- **Change picture** opens `ProfilePicturePicker`, scanning `~/Pictures` for images.
- Power grid:
  - **Shutdown**: `loginctl poweroff`
  - **Reboot**: `loginctl reboot`
  - **Logout**: `mmsg dispatch quit`
  - **Lock**: `swaylock -f -c 000000`

### `MediaPanel.qml`
- Displays album art (`190x190`), title, artist/album, seekable progress bar, shuffle, previous, play/pause, next, loop mode (`None` -> `Playlist` -> `Track`), and player identity.

### `WallpaperPicker.qml`
- Full-screen `WlrLayer.Overlay` with exclusive keyboard focus:
  - Search input (`Query` filters filenames live).
  - Selected wallpaper preview + live 9-swatch Matugen `--dry-run` palette preview.
  - **Random** button, **Apply** button, and responsive thumbnail grid.
  - Keyboard: `Arrow keys` navigate, `Enter` applies, `Escape` closes.

### `VolumeOSD.qml` & `BrightnessOSD.qml`
- Bottom-centered `WlrLayer.Overlay` bars (`280x42`, `1400ms` auto-hide).
- `VolumeOSD` reacts both to `Pipewire.defaultAudioSink` changes (polled every `100ms`) and `qs ipc call volume show`.
- `BrightnessOSD` refreshes via `brightnessctl` (or `/sys/class/backlight`) on `qs ipc call brightness show`.

### `Notifications.qml` & `NotificationToasts.qml`
- Implements `org.freedesktop.Notifications` (`keepOnReload: true`, `persistenceSupported: true`, markup, hyperlinks, images, and actions).
- Displays top-right toast popups (`340px` wide) below the bar unless `Notify.dnd` is enabled.

---

## IPC Handlers (`shell.qml`)

| Command | Effect |
| :--- | :--- |
| `qs ipc call volume show` | Queries `wpctl get-volume @DEFAULT_AUDIO_SINK@` and shows `VolumeOSD` |
| `qs ipc call brightness show` | Queries `brightnessctl` / `/sys/class/backlight` and shows `BrightnessOSD` |
| `qs ipc call wallpaper toggle` | Toggles `WallpaperPicker` |
| `qs ipc call wallpaper open` | Opens `WallpaperPicker` |
| `qs ipc call wallpaper close` | Closes `WallpaperPicker` and clears search |

---

## Helper Scripts (`quickshell/.config/quickshell/`)

| Script | Purpose |
| :--- | :--- |
| `volume-control.sh [up\|down\|mute]` | Adjusts `@DEFAULT_AUDIO_SINK@` by `5%` or toggles mute via `wpctl`, then invokes `qs ipc call volume show`. |
| `brightness-control.sh [up\|down]` | Adjusts backlight by `5%` via `brightnessctl` (or `/sys/class/backlight/*/brightness`), then invokes `qs ipc call brightness show`. |
| `open-wallpaper-picker.sh` | Runs `qs ipc call wallpaper toggle`. |
| `wallpaper-transition.sh [old] <new>` | Single-restart `swaybg` switch to avoid layer flicker. |
| `set-theme-mode.sh [dark\|light]` | Writes `theme-mode`, runs `matugen` with the current wallpaper, updates `gsettings` (`org.gnome.desktop.interface color-scheme`), reloads Kitty colors, and reloads MangoWM. |
| `screenshot.sh [full\|area]` | Captures full screen or `slurp` area via `grim`, saves PNG to `~/Pictures/Screenshots/YYYY-MM-DD_HH-MM-SS.png`, copies to clipboard (`wl-copy`), and sends a notification (`gdbus`). |
| `screenshot-area.sh` | Compatibility wrapper calling `screenshot.sh area`. |
| `clipboard-watch.sh` | Ensures `wl-paste --type text --watch cliphist store` is running once per user. |
| `calendar-sync.py` | CLI helper for `list`, `add`, `remove`, `sync`, `events`, `add-local-event`, `delete-local-event`, and `add-event` (CalDAV Basic Auth + local JSON cache with `0600` file permissions). |
