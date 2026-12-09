#!/bin/sh
set -eu

mode="${1:-area}"
dir="$HOME/Pictures/Screenshots"
mkdir -p "$dir"
file="$dir/$(date +%Y-%m-%d_%H-%M-%S).png"

case "$mode" in
    full)
        grim "$file"
        label="Full screen saved"
        ;;
    area)
        geometry=$(slurp -b '#00000020' -c '#ffffff' -s '#ffffff18' -w 2 -d) || exit 0
        [ -n "$geometry" ] || exit 0
        grim -g "$geometry" "$file"
        label="Area screenshot saved"
        ;;
    *)
        printf 'Usage: %s [full|area]\n' "$0" >&2
        exit 2
        ;;
esac

body="$file"
if command -v wl-copy >/dev/null 2>&1; then
    if wl-copy --type image/png < "$file" >/dev/null 2>&1; then
        body="$file (copied to clipboard)"
    fi
fi

if command -v gdbus >/dev/null 2>&1; then
    gdbus call --session \
        --dest org.freedesktop.Notifications \
        --object-path /org/freedesktop/Notifications \
        --method org.freedesktop.Notifications.Notify \
        "Screenshot" 0 "camera-photo" "$label" \
        "$body" "[]" "{'category': <'transfer.complete'>}" 4000 >/dev/null 2>&1 || true
fi
