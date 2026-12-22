# This script is meant to be sourced.
# It's not for directly running.

# shellcheck shell=bash

#####################################################################################
# MISC (For dots/.config/* but not quickshell, not fish, not Niri, not fontconfig)
case "${SKIP_MISCCONF}" in
  true) true;;
  *)
    for i in $(find dots/.config/ -mindepth 1 -maxdepth 1 ! -name 'quickshell' ! -name 'fish' ! -name 'niri' ! -name 'fontconfig' -exec basename {} \;); do
#      i="dots/.config/$i"
      echo "[$0]: Found target: dots/.config/$i"
      if [ -d "dots/.config/$i" ];then install_dir__sync "dots/.config/$i" "$XDG_CONFIG_HOME/$i"
      elif [ -f "dots/.config/$i" ];then install_file "dots/.config/$i" "$XDG_CONFIG_HOME/$i"
      fi
    done
    install_dir "dots/.local/share/konsole" "${XDG_DATA_HOME}"/konsole
    ;;
esac

case "${SKIP_QUICKSHELL}" in
  true) true;;
  *)
     # Should overwriting the whole directory not only ~/.config/quickshell/owari/ cuz https://github.com/end-4/dots-hyprland/issues/2294#issuecomment-3448671064
    install_dir__sync dots/.config/quickshell "$XDG_CONFIG_HOME"/quickshell
    ;;
esac

case "${SKIP_FISH}" in
  true) true;;
  *)
    install_dir__sync_exclude dots/.config/fish "$XDG_CONFIG_HOME"/fish "conf.d"
    ;;
esac

case "${SKIP_FONTCONFIG}" in
  true) true;;
  *)
    case "$FONTSET_DIR_NAME" in
      "") install_dir__sync dots/.config/fontconfig "$XDG_CONFIG_HOME"/fontconfig ;;
      *) install_dir__sync dots-extra/fontsets/$FONTSET_DIR_NAME "$XDG_CONFIG_HOME"/fontconfig ;;
    esac;;
esac

# For Niri
case "${SKIP_NIRI}" in
  true) true;;
  *)
    install_dir__sync dots/.config/niri/scripts "$XDG_CONFIG_HOME"/niri/scripts
    for i in config.kdl binds.kdl swayidle.conf; do
      install_file "dots/.config/niri/$i" "$XDG_CONFIG_HOME/niri/$i"
    done
    install_file__auto_backup "dots/.config/niri/custom.kdl" "$XDG_CONFIG_HOME/niri/custom.kdl"
    if [ ! -f "$XDG_CONFIG_HOME/niri/colors.kdl" ]; then
      install_file "dots/.config/niri/colors.kdl" "$XDG_CONFIG_HOME/niri/colors.kdl"
    fi
    chmod +x "$XDG_CONFIG_HOME"/niri/scripts/*.sh "$XDG_CONFIG_HOME"/niri/scripts/*/*.sh 2>/dev/null || true
    ;;
esac

install_file "dots/.local/share/icons/illogical-impulse.svg" "${XDG_DATA_HOME}"/icons/illogical-impulse.svg
