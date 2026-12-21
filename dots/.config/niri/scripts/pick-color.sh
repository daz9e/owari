#!/usr/bin/env bash
read -r r g b < <(niri msg --json pick-color | jq -r '.rgb[] | (. * 255 | floor)' 2>/dev/null)
if [ -n "$r" ] && [ -n "$g" ] && [ -n "$b" ]; then
    printf '#%02x%02x%02x' "$r" "$g" "$b" | wl-copy
fi
