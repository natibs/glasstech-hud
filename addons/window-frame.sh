#!/usr/bin/env bash
# GlassTech window frame: Aurorae SVG decoration (cyan outline, corner brackets, glow, line buttons).
# usage: window-frame.sh install|uninstall
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
say(){ printf '\033[36m[glasstech]\033[0m %s\n' "$*"; }
DEST="$HOME/.local/share/aurorae/themes/GlassTech"
SAVE="$HOME/.local/share/glasstech/frame-previous"
G=org.kde.kdecoration2
case "${1:-install}" in
install)
  . "$HERE/setup/detect.sh"
  if ! gt_has_aurorae; then
    printf '\033[33m[glasstech] %s\033[0m\n' "Window frame skipped: the Aurorae decoration engine isn't installed (package: aurorae / kwin-style-aurorae). Your current title bars stay."
    exit 0
  fi
  say "Installing the GlassTech window frame"
  mkdir -p "$DEST" && cp -f "$HERE/aurorae/GlassTech/"* "$DEST/"
  if [ ! -f "$SAVE" ]; then   # remember what was there before (first install only)
    mkdir -p "$(dirname "$SAVE")"
    { for k in library theme BorderSize ButtonsOnLeft ButtonsOnRight; do
        printf '%s=%s\n' "$k" "$(kreadconfig6 --file kwinrc --group $G --key $k)"; done
      printf 'WMFont=%s\n' "$(kreadconfig6 --file kdeglobals --group WM --key activeFont)"; } > "$SAVE"
  fi
  kwriteconfig6 --file kwinrc --group $G --key library org.kde.kwin.aurorae
  kwriteconfig6 --file kwinrc --group $G --key theme __aurorae__svg__GlassTech
  kwriteconfig6 --file kwinrc --group $G --key BorderSize Normal
  kwriteconfig6 --file kwinrc --group $G --key ButtonsOnLeft M
  kwriteconfig6 --file kwinrc --group $G --key ButtonsOnRight IAX
  # title font: Inter semibold when available
  if fc-list : family 2>/dev/null | grep -qi '^Inter'; then
    kwriteconfig6 --file kdeglobals --group WM --key activeFont "Inter,10,-1,5,600,0,0,0,0,0"
  fi
  gdbus call --session --dest org.kde.KWin --object-path /KWin --method org.kde.KWin.reconfigure >/dev/null 2>&1 || true
  ;;
uninstall)
  if [ -f "$SAVE" ]; then
    while IFS='=' read -r k v; do
      if [ "$k" = WMFont ]; then
        if [ -n "$v" ]; then kwriteconfig6 --file kdeglobals --group WM --key activeFont "$v"; else kwriteconfig6 --file kdeglobals --group WM --key activeFont --delete; fi
      elif [ -n "$v" ]; then kwriteconfig6 --file kwinrc --group $G --key "$k" "$v"
      else kwriteconfig6 --file kwinrc --group $G --key "$k" --delete; fi
    done < "$SAVE"
    rm -f "$SAVE"
  else
    for k in library theme; do kwriteconfig6 --file kwinrc --group $G --key $k --delete; done
  fi
  rm -rf "$DEST"
  gdbus call --session --dest org.kde.KWin --object-path /KWin --method org.kde.KWin.reconfigure >/dev/null 2>&1 || true
  ;;
esac
