#!/usr/bin/env bash
# GlassTech system-wide part (needs sudo): login screen + boot animation.
# Usage: system.sh install|uninstall
set -euo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
say(){ printf '\033[36m[glasstech:system]\033[0m %s\n' "$*"; }
warn(){ printf '\033[33m[glasstech:system] %s\033[0m\n' "$*"; }
STATE=/var/lib/glasstech; PLH=/var/lib/plasmalogin/.config

install_all(){
  . "$HERE/setup/detect.sh"
  if [ "$GT_IMMUTABLE" = yes ]; then warn "System folders are read-only here ($GT_IMMUTABLE_KIND); skipping the login screen and boot animation."; return 0; fi
  sudo mkdir -p "$STATE"
  say "Installing wallpaper, colors and Plasma style system-wide (so the login screen can use them)"
  if kpackagetool6 -g -t Plasma/Wallpaper -l 2>/dev/null | grep -qx org.glasstech.animated; then
    sudo kpackagetool6 -g -t Plasma/Wallpaper -u "$HERE/wallpaper/org.glasstech.animated" >/dev/null
  else sudo kpackagetool6 -g -t Plasma/Wallpaper -i "$HERE/wallpaper/org.glasstech.animated" >/dev/null; fi
  sudo install -Dm644 "$HERE/colors/GlassTech.colors" /usr/share/color-schemes/GlassTech.colors
  sudo rm -rf /usr/share/plasma/desktoptheme/glasstech; sudo cp -r "$HERE/plasma/desktoptheme/glasstech" /usr/share/plasma/desktoptheme/

  if [ "$GT_DM" = plasmalogin ] && { [ -d /etc/plasmalogin.conf.d ] || [ -f /etc/plasmalogin.conf ]; }; then
    say "Login screen (Plasma Login Manager): animated wallpaper + GlassTech colors"
    sudo mkdir -p /etc/plasmalogin.conf.d
    printf '[Greeter]\nWallpaperPluginId=org.glasstech.animated\n' | sudo tee /etc/plasmalogin.conf.d/90-glasstech.conf >/dev/null
    if sudo test -d "$PLH"; then
      for f in kdeglobals plasmarc; do
        sudo test -f "$PLH/$f" && ! sudo test -f "$STATE/plasmalogin-$f.bak" && sudo cp -a "$PLH/$f" "$STATE/plasmalogin-$f.bak"
      done
      # color scheme = the scheme's color groups written into the login account's kdeglobals
      { grep -v -E '^(Name|ColorScheme)=' "$HERE/colors/GlassTech.colors" | sed '/^\[General\]/a ColorScheme=GlassTech'; } | sudo tee "$PLH/kdeglobals" >/dev/null
      printf '[Theme]\nname=glasstech\n' | sudo tee "$PLH/plasmarc" >/dev/null
      sudo chown plasmalogin:plasmalogin "$PLH/kdeglobals" "$PLH/plasmarc" 2>/dev/null || true
      sudo chmod 600 "$PLH/kdeglobals" "$PLH/plasmarc"
    fi
  else
    warn "Login screen skipped: this system uses ${GT_DM}, and GlassTech themes Plasma Login Manager only (for now)."
  fi

  if [ "$GT_SPLASH" = yes ]; then
    say "Boot animation (Plymouth) - rebuilding the boot image, this takes a minute"
    sudo test -f "$STATE/plymouth-previous" || plymouth-set-default-theme | sudo tee "$STATE/plymouth-previous" >/dev/null
    T=/usr/share/plymouth/themes/glasstech
    sudo rm -rf "$T"; sudo cp -r "$HERE/system/plymouth/glasstech" "$T"
    for f in entry.png bullet.png lock.png capslock.png keyboard.png keymap-render.png; do   # password-prompt images
      for src in /usr/share/plymouth/themes/spinner/$f /usr/share/plymouth/themes/bgrt/$f; do [ -f "$src" ] && { sudo cp "$src" "$T/"; break; }; done
    done
    sudo plymouth-set-default-theme -R glasstech
  else
    warn "Boot animation skipped: no Plymouth boot splash is enabled on this system."
  fi
  say "Done. You'll see the boot animation and login screen at the next restart."
}

uninstall_all(){
  say "Reverting login screen and boot animation"
  sudo rm -f /etc/plasmalogin.conf.d/90-glasstech.conf
  for f in kdeglobals plasmarc; do
    if sudo test -f "$STATE/plasmalogin-$f.bak"; then sudo cp -a "$STATE/plasmalogin-$f.bak" "$PLH/$f"; else sudo rm -f "$PLH/$f"; fi
  done
  if sudo test -f "$STATE/plymouth-previous" && command -v plymouth-set-default-theme >/dev/null; then
    sudo plymouth-set-default-theme -R "$(sudo cat "$STATE/plymouth-previous")"
  fi
  sudo rm -rf /usr/share/plymouth/themes/glasstech /usr/share/plasma/desktoptheme/glasstech /usr/share/color-schemes/GlassTech.colors "$STATE"
  sudo kpackagetool6 -g -t Plasma/Wallpaper -r org.glasstech.animated >/dev/null 2>&1 || true
  say "Reverted."
}
case "${1:-install}" in install) install_all ;; uninstall) uninstall_all ;; *) echo "usage: $0 install|uninstall"; exit 1 ;; esac
