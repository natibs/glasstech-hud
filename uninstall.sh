#!/usr/bin/env bash
# Restores the settings backed up by the last GlassTech install and removes the theme files.
set -uo pipefail
remove_glass(){
  kwriteconfig6 --file kwinrc --group Plugins --key better_blur_dxEnabled false
  kwriteconfig6 --file kwinrc --group Plugins --key blurEnabled true
  R=kwinrulesrc; list=$(kreadconfig6 --file $R --group General --key rules 2>/dev/null | tr ',' '\n' | grep -v -e '^glasstech-' -e '^$' | paste -sd, -)
  kwriteconfig6 --file $R --group General --key rules "$list"
  kwriteconfig6 --file $R --group General --key count "$(printf '%s' "$list" | tr ',' '\n' | grep -c .)"
  kwriteconfig6 --file $R --group glasstech-opaque --key Description --delete 2>/dev/null; kwriteconfig6 --file $R --group glasstech-glass --key Description --delete 2>/dev/null
  rm -f "$HOME/.config/autostart/glasstech-check-blur.desktop"
  dbus-send --session --dest=org.kde.KWin /KWin org.kde.KWin.reconfigure 2>/dev/null || true
}
if [ "${1:-}" = "--glass-windows-only" ]; then remove_glass; echo "[glasstech] Frosted windows turned off (the compiled plugin stays installed; remove with: sudo make -C ~/.local/share/glasstech/src/better-blur-dx/build uninstall)"; exit 0; fi
DATA="$HOME/.local/share"; CONF="$HOME/.config"
bash "$(dirname "$0")/setup/dolphin.sh" restore
systemctl --user disable --now glasstech-{mode,style}.path 2>/dev/null || true
systemctl --user stop glasstech-{mode,style}.service 2>/dev/null || true
rm -f "$CONF"/systemd/user/glasstech-{mode,style}.{path,service} "$HOME/.local/bin/glasstech-mode" "$DATA/applications/glasstech-mode.desktop" "$DATA/color-schemes/GlassTechLight.colors"
rm -rf "$DATA/plasma/desktoptheme/glasstechlight" "$DATA/aurorae/themes/GlassTechLight" "$CONF/Kvantum/GlassTechLight"
systemctl --user daemon-reload
previous="$DATA/glasstech/previous-global"
if [ -f "$previous" ]; then
  case "$(kreadconfig6 --file kdeglobals --group KDE --key LookAndFeelPackage)" in
    org.glasstech.*) plasma-apply-lookandfeel --apply "$(cat "$previous")" || plasma-apply-lookandfeel --apply org.kde.breeze.desktop ;;
  esac
  for mode in Light Dark; do
    key="Default${mode}LookAndFeel"
    if [ "$(kreadconfig6 --file kdeglobals --group KDE --key "$key")" = "org.glasstech.${mode,,}.desktop" ]; then
      kwriteconfig6 --notify --file kdeglobals --group KDE --key "$key" --delete
    fi
  done
  rm -f "$previous"
fi
rm -rf "$DATA"/plasma/look-and-feel/org.glasstech.{dark,light}.desktop
remove_glass
bash "$(dirname "$0")/addons/light-trace.sh" uninstall
bash "$(dirname "$0")/addons/window-frame.sh" uninstall
[ -f /var/lib/glasstech/plymouth-previous ] || [ -f /etc/plasmalogin.conf.d/90-glasstech.conf ] && bash "$(dirname "$0")/addons/system.sh" uninstall
B="$DATA/glasstech/backup-original"
say(){ printf '\033[36m[glasstech]\033[0m %s\n' "$*"; }
if [ -n "$B" ] && [ -d "$B" ]; then
  say "Restoring settings from $B"
  (cd "$B" && find . -type f) | while read -r f; do mkdir -p "$CONF/$(dirname "$f")"; cp -a "$B/$f" "$CONF/$f"; done
else
  say "No backup found; resetting to Breeze defaults"
  kwriteconfig6 --file kdeglobals --group KDE --key widgetStyle Breeze
fi
plasma-apply-colorscheme BreezeDark >/dev/null 2>&1 || true
plasma-apply-desktoptheme default >/dev/null 2>&1 || true
gdbus call --session --dest org.kde.plasmashell --object-path /PlasmaShell --method org.kde.PlasmaShell.evaluateScript \
  'var ds=desktops();for(var i=0;i<ds.length;i++){ds[i].wallpaperPlugin="org.kde.image";}' >/dev/null 2>&1 || true
kpackagetool6 -t Plasma/Wallpaper -r org.glasstech.animated >/dev/null 2>&1 || true
gdbus call --session --dest org.kde.plasmashell --object-path /PlasmaShell --method org.kde.PlasmaShell.evaluateScript \
  'var ds=desktops();for(var i=0;i<ds.length;i++){var ws=ds[i].widgets();for(var j=0;j<ws.length;j++){if(ws[j].type.indexOf("org.glasstech.")==0)ws[j].remove();}}' >/dev/null 2>&1 || true
[ -x "$HOME/.local/bin/glasstech-gcal" ] && "$HOME/.local/bin/glasstech-gcal" disconnect >/dev/null 2>&1   # revoke Google access, delete key and calendar link
rm -f "$HOME/.local/bin/glasstech-gcal" "$HOME/.config/glasstech/gcal-client.json" "$HOME/.config/glasstech/gcal-storage-file" "$HOME/.local/share/glasstech/gcal-client.default.json"
for id in org.glasstech.clockring org.glasstech.sysgauges org.glasstech.infocard org.glasstech.agenda org.glasstech.launcher org.glasstech.netgraph; do kpackagetool6 -t Plasma/Applet -r $id >/dev/null 2>&1 || true; done
rm -rf "$DATA/wallpapers/GlassTech" "$DATA/plasma/desktoptheme/glasstech" "$CONF/Kvantum/GlassTech" "$DATA/color-schemes/GlassTech.colors"
rm -rf "$DATA/icons/GlassTechDark" "$DATA/icons/GlassTechLight"
say "Removed. Log out and back in to fully reset open apps."
