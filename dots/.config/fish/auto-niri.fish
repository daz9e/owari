# Auto start niri on tty1
if test -z "$WAYLAND_DISPLAY"; and test "$XDG_VTNR" -eq 1
    mkdir -p ~/.cache
    exec niri-session > ~/.cache/niri.log 2>&1
end
