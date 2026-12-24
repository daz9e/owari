#!/usr/bin/env bash
# Scratchpad on top of niri's dynamic workspaces.
#
# The workspace is only named while it is in use and is kept after the regular
# ones, so it does not take an index away from Super+1..0.
#
#   toggle-scratchpad.sh        show or leave the scratchpad
#   toggle-scratchpad.sh send   move the focused window to it
name="scratchpad"

query() { niri msg --json workspaces | jq -r --arg name "$name" "$1"; }
action() { niri msg action "$@"; }
exists() { [ "$(query 'any(.[]; .name == $name)')" = "true" ]; }
focused() { [ "$(query '.[] | select(.is_focused) | .name // ""')" = "$name" ]; }

# Place the scratchpad after the regular workspaces: just before the empty one
# niri always keeps last, or after it when that is the one in use.
move_to_end() {
    local index target
    read -r index target < <(query '
        (.[] | select(.name == $name)) as $s
        | [.[] | select(.output == $s.output)] | sort_by(.idx)
        | "\($s.idx) \(if last.is_active then length else length - 1 end)"')
    [ "$index" -ge "$target" ] || action move-workspace-to-index --reference "$name" "$target"
}

ensure_scratchpad() {
    if exists; then
        move_to_end
    else
        # Turn the empty last workspace into the scratchpad; niri adds a new one.
        action set-workspace-name "$name" --workspace \
            "$(query '(.[] | select(.is_focused)) as $f | [.[] | select(.output == $f.output) | .idx] | max')"
    fi
}

if [ "$1" = "send" ]; then
    [ "$(niri msg --json focused-window)" = "null" ] && exit
    focused && exit
    ensure_scratchpad
    action move-window-to-workspace "$name" --focus false
elif focused; then
    action focus-workspace-previous
    # niri removes empty workspaces, so there may be nothing to go back to.
    focused && action focus-workspace-down
    if [ "$(query '.[] | select(.name == $name) | .active_window_id')" = "null" ]; then
        # Give an empty scratchpad back to niri, which then removes it.
        action unset-workspace-name "$name"
    else
        move_to_end
    fi
else
    ensure_scratchpad
    action focus-workspace "$name"
fi
