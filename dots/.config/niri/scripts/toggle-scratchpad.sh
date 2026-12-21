#!/usr/bin/env bash
name=$(niri msg --json workspaces | jq -r '.[] | select(.is_focused) | .name // ""' 2>/dev/null)
if [ "$name" = "scratchpad" ]; then
    niri msg action focus-workspace-previous
else
    niri msg action focus-workspace scratchpad
fi
