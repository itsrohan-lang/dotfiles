#!/bin/sh
mkdir -p "$HOME/Pictures/Screenshots"
geometry=$(slurp -b '#00000020' -c '#ffffff' -s '#ffffff18' -w 2 -d) || exit 0
[ -n "$geometry" ] || exit 0
grim -g "$geometry" "$HOME/Pictures/Screenshots/$(date +%Y-%m-%d_%H-%M-%S).png"
