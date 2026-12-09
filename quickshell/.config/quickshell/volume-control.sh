#!/bin/sh

case "${1:-}" in
    up) wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+ ;;
    down) wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%- ;;
    mute) wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle ;;
    *) exit 2 ;;
esac

state=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null) || exit 0
percent=$(printf '%s\n' "$state" | awk '{printf "%d", $2 * 100}')
muted=false
if printf '%s\n' "$state" | grep -q MUTED; then
    muted=true
fi

qs ipc call volume show >/dev/null 2>&1 || true
