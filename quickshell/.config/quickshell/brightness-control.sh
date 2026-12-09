#!/bin/sh

set_value() {
    if command -v brightnessctl >/dev/null 2>&1; then
        brightnessctl -q set "$1" >/dev/null 2>&1
        return $?
    fi
    device=$(find /sys/class/backlight -mindepth 1 -maxdepth 1 -type l -print -quit 2>/dev/null)
    [ -n "$device" ] || return 1
    max=$(cat "$device/max_brightness") || return 1
    current=$(cat "$device/brightness") || return 1
    step=$((max / 20))
    [ "$step" -gt 0 ] || step=1
    case "$1" in
        +*) current=$((current + step)) ;;
        -*) current=$((current - step)) ;;
        *) current=$1 ;;
    esac
    [ "$current" -lt 0 ] && current=0
    [ "$current" -gt "$max" ] && current="$max"
    printf '%s' "$current" > "$device/brightness"
}

case "${1:-}" in
    up) set_value "+5%" ;;
    down) set_value "5%-" ;;
    *) exit 2 ;;
esac

qs ipc call brightness show >/dev/null 2>&1 || true
