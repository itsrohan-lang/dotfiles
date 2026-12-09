#!/bin/sh
set -eu

mode="${1:-dark}"
case "$mode" in
    dark|light) ;;
    *) exit 2 ;;
esac

config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
state="$config_home/quickshell/wallpaper.state"
mode_file="$config_home/quickshell/theme-mode"
wallpaper=$(cat "$state" 2>/dev/null || true)
case "$wallpaper" in
    "~/"*) wallpaper="$HOME/${wallpaper#~/}" ;;
    "\$HOME/"*) wallpaper="$HOME/${wallpaper#\$HOME/}" ;;
esac
[ -n "$wallpaper" ] || exit 0
[ -f "$wallpaper" ] || exit 0

matugen_bin=$(command -v matugen || printf '%s' "$HOME/.cargo/bin/matugen")
printf '%s' "$mode" > "$mode_file"
"$matugen_bin" image "$wallpaper" -m "$mode"
if command -v gsettings >/dev/null 2>&1; then
    scheme="prefer-$mode"
    gsettings set org.gnome.desktop.interface color-scheme "$scheme" >/dev/null 2>&1 || true
fi
kitty @ set-colors --all --configured "$config_home/kitty/current-theme.conf" >/dev/null 2>&1 || true
mmsg dispatch reload_config >/dev/null 2>&1 || true
