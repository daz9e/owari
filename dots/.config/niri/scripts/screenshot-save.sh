#!/usr/bin/env bash
dir="$(xdg-user-dir PICTURES 2>/dev/null || echo "$HOME/Pictures")/Screenshots"
mkdir -p "$dir"
file="$dir/Screenshot_$(date '+%Y-%m-%d_%H.%M.%S').png"
monitor=$(niri msg --json focused-output | jq -r '.name // empty' 2>/dev/null)
if [ -n "$monitor" ]; then
    grim -o "$monitor" "$file" && wl-copy < "$file"
else
    grim "$file" && wl-copy < "$file"
fi
