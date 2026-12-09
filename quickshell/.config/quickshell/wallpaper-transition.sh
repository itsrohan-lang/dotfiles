#!/bin/sh
# Clean, single-restart wallpaper switch for swaybg.
# swaybg cannot replace its image in-place; restarting it per animation
# frame causes visible Wayland layer blinking, so we switch only once.
new=$2
[ -n "$new" ] || new=$1
[ -f "$new" ] || exit 1

pkill -x swaybg 2>/dev/null || true
sleep 0.08
setsid swaybg -i "$new" >/dev/null 2>&1 < /dev/null &
