# Auto start niri on tty1
if [ -z "$WAYLAND_DISPLAY" ] && [ "$XDG_VTNR" -eq 1 ]; then
  mkdir -p ~/.cache
  exec niri-session > ~/.cache/niri.log 2>&1
fi
