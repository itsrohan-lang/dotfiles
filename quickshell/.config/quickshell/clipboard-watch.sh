#!/bin/sh
command -v wl-paste >/dev/null 2>&1 || exit 0
command -v cliphist >/dev/null 2>&1 || exit 0

pgrep -u "$(id -u)" -f 'wl-paste --type text --watch cliphist store' >/dev/null 2>&1 && exit 0
exec wl-paste --type text --watch cliphist store
