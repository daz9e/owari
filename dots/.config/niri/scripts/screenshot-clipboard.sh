#!/usr/bin/env bash
monitor=$(niri msg --json focused-output | jq -r '.name // empty' 2>/dev/null)
if [ -n "$monitor" ]; then
    grim -o "$monitor" - | wl-copy
else
    grim - | wl-copy
fi
