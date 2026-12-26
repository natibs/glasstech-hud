#!/usr/bin/env bash
# GlassTech desktop theme installer for KDE Plasma 6.
# Installs: color scheme, animated + still wallpapers, Kvantum glass theme, Plasma glass style.
# Safe to run again (it updates in place). Backs up your current settings first; see uninstall.sh.
set -euo pipefail
GLASS_WINDOWS=0; KEEP_PANEL=0; NO_WIDGETS=0; SYSTEM=0; NO_TRACE=0; NO_FRAME=0; KEEP_DOLPHIN=0
for a in "$@"; do case "$a" in
  --glass-windows) GLASS_WINDOWS=1 ;;
  --keep-panel) KEEP_PANEL=1 ;;
  --keep-dolphin) KEEP_DOLPHIN=1 ;;
  --no-widgets) NO_WIDGETS=1 ;;
  --system) SYSTEM=1 ;;
  --no-trace) NO_TRACE=1 ;;
  --no-frame) NO_FRAME=1 ;;
  -h|--help) echo "Usage: install.sh [--glass-windows] [--keep-panel] [--keep-dolphin] [--no-widgets] [--no-trace] [--no-frame] [--system]"
             echo "  --glass-windows  optional frosted (see-through, blurred) app windows"
             echo "  --keep-panel     keep your current taskbar layout (only restyle it)"
             echo "  --keep-dolphin   preserve Dolphin view settings"
             echo "  --no-widgets     don't place the HUD widgets (clock ring, gauges, info card) on the desktop"
             echo "  --no-frame       keep your current window title bars (skip the GlassTech frame)"
             echo "  --no-trace       keep the stock window open/close animation (skip the light trace)"
             echo "  --system         also theme the login screen and boot animation (system-wide, needs sudo)"; exit 0 ;;
  *) echo "Unknown option: $a"; exit 1 ;;
esac; done
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"
DATA="$HOME/.local/share"; CONF="$HOME/.config"
BACKUP="$DATA/glasstech/backup-original"
say(){ printf '\033[36m[glasstech]\033[0m %s\n' "$*"; }
warn(){ printf '\033[33m[glasstech] %s\033[0m\n' "$*"; }

# ---------- checks ----------
command -v plasmashell >/dev/null || { echo "KDE Plasma not found."; exit 1; }
PV=$(plasmashell --version 2>/dev/null | grep -oE '[0-9]+' | head -1 || echo 0)
[ "${PV:-0}" -ge 6 ] || { echo "Plasma 6 required (found ${PV})."; exit 1; }
KW=kwriteconfig6
. "$HERE/setup/detect.sh" 2>/dev/null || true
# pieces that depend on optional system modules (installed by the wizard when possible)
LAUNCHER=org.glasstech.launcher; SKIP=""
if declare -F gt_has_qml >/dev/null; then
  { gt_has_qml org/kde/milou && gt_has_qml org/kde/plasma/plasma5support; } || { LAUNCHER=org.kde.plasma.kickoff; warn "Plasma's search module (milou) is missing: using the standard launcher."; }
  gt_has_qml org/kde/ksysguard/sensors || { SKIP="org.glasstech.sysgauges,org.glasstech.netgraph"; warn "System sensors module missing: skipping the gauges and network widgets."; }
  gt_has_qml org/kde/plasma/plasma5support || { SKIP="${SKIP:+$SKIP,}org.glasstech.agenda"; warn "plasma5support missing: skipping the agenda widget."; }
fi
dbus_eval(){ # run a Plasma shell script
  if command -v gdbus >/dev/null; then gdbus call --session --dest org.kde.plasmashell --object-path /PlasmaShell --method org.kde.PlasmaShell.evaluateScript "$1" >/dev/null
  elif command -v qdbus6 >/dev/null; then qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$1" >/dev/null
  else qdbus-qt6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "$1" >/dev/null; fi
}

# ---------- dependencies ----------
if ! ls "$(gt_plugin_dir 2>/dev/null)"/styles/libkvantum*.so >/dev/null 2>&1 && ! command -v kvantummanager >/dev/null; then
  say "Installing Kvantum (needs sudo)..."
  if   command -v dnf    >/dev/null; then sudo dnf install -y kvantum
  elif command -v apt-get >/dev/null; then sudo apt-get install -y qt-style-kvantum || sudo apt-get install -y qt6-style-kvantum
  elif command -v pacman >/dev/null; then sudo pacman -S --needed --noconfirm kvantum
  elif command -v zypper >/dev/null; then sudo zypper -n install kvantum-qt6 kvantum-manager
  else warn "Couldn't install Kvantum automatically; install it, then re-run."; fi
fi

# ---------- backup (only the first time, so uninstall always returns to your original setup) ----------
OLDEST=$(ls -d "$DATA"/glasstech/backup-2* 2>/dev/null | sort | head -1 || true)
if [ ! -d "$BACKUP" ] && [ -n "$OLDEST" ]; then mv "$OLDEST" "$BACKUP"; fi   # migrate backups from v1.0
if [ ! -d "$BACKUP" ]; then
  say "Backing up current settings to $BACKUP"
  mkdir -p "$BACKUP"
  for f in kdeglobals kwinrc kwinrulesrc plasmarc plasma-org.kde.plasma.desktop-appletsrc Kvantum/kvantum.kvconfig; do
    [ -f "$CONF/$f" ] && { mkdir -p "$BACKUP/$(dirname "$f")"; cp -a "$CONF/$f" "$BACKUP/$f"; }
  done
else
  say "Original settings already backed up ($BACKUP)"
fi
echo "$BACKUP" > "$DATA/glasstech/last-backup"

# ---------- files ----------
say "Installing color scheme"
mkdir -p "$DATA/color-schemes"; cp "$HERE/colors/GlassTech.colors" "$DATA/color-schemes/"

say "Installing wallpapers"
mkdir -p "$DATA/wallpapers"; rm -rf "$DATA/wallpapers/GlassTech"; cp -r "$HERE/wallpaper/GlassTech" "$DATA/wallpapers/"
if kpackagetool6 -t Plasma/Wallpaper -l 2>/dev/null | grep '^org.glasstech.animated$' >/dev/null; then
  kpackagetool6 -t Plasma/Wallpaper -u "$HERE/wallpaper/org.glasstech.animated" >/dev/null
else
  kpackagetool6 -t Plasma/Wallpaper -i "$HERE/wallpaper/org.glasstech.animated" >/dev/null
fi

say "Installing Kvantum glass theme"
mkdir -p "$CONF/Kvantum"; rm -rf "$CONF/Kvantum/GlassTech"; cp -r "$HERE/kvantum/GlassTech" "$CONF/Kvantum/"
$KW --file "$CONF/Kvantum/kvantum.kvconfig" --group General --key theme GlassTech

say "Installing Plasma glass style"
mkdir -p "$DATA/plasma/desktoptheme"; rm -rf "$DATA/plasma/desktoptheme/glasstech"
cp -r "$HERE/plasma/desktoptheme/glasstech" "$DATA/plasma/desktoptheme/"
rm -rf "$HOME/.cache/plasma_theme_glasstech"* "$HOME/.cache/ksvg-elements"* 2>/dev/null || true

say "Installing HUD widgets"
for w in "$HERE"/widgets/*/; do
  id=$(basename "$w")
  if kpackagetool6 -t Plasma/Applet -l 2>/dev/null | grep -x "$id" >/dev/null; then kpackagetool6 -t Plasma/Applet -u "$w" >/dev/null
  else kpackagetool6 -t Plasma/Applet -i "$w" >/dev/null; fi
done

for id in clockring sysgauges infocard agenda netgraph; do
  cp "$HERE/layout/HudLayout.qml" "$DATA/plasma/plasmoids/org.glasstech.$id/contents/ui/"
done
. "$HERE/setup/motion.sh"
gt_configure_motion "$DATA"

say "Installing Google Calendar helper (read-only; nothing connects until you choose a calendar)"
mkdir -p "$HOME/.local/bin"; cp "$HERE/bin/glasstech-gcal" "$HOME/.local/bin/"; chmod +x "$HOME/.local/bin/glasstech-gcal"
# built-in Google sign-in client (only in release packages; a plain clone offers the calendar-link option instead)
if [ -f "$HERE/bin/gcal-client.default.json" ]; then
  mkdir -p "$HOME/.local/share/glasstech"; install -m 600 "$HERE/bin/gcal-client.default.json" "$HOME/.local/share/glasstech/gcal-client.default.json"
fi
if ! command -v secret-tool >/dev/null; then
  if   command -v dnf    >/dev/null; then sudo dnf install -y libsecret >/dev/null || true
  elif command -v apt-get >/dev/null; then sudo apt-get install -y libsecret-tools >/dev/null || true
  elif command -v zypper >/dev/null; then sudo zypper -n install secret-tool >/dev/null || true
  elif command -v pacman >/dev/null; then sudo pacman -S --needed --noconfirm libsecret >/dev/null || true
  fi
fi

say "Installing icons"
python3 "$HERE/setup/icons.py"
if [ "$KEEP_DOLPHIN" = 0 ] && command -v dolphin >/dev/null; then
  say "Configuring Dolphin"
  bash "$HERE/setup/dolphin.sh" install
fi
mkdir -p "$DATA/icons/hicolor/scalable/apps"; cp "$HERE/icons/glasstech-launcher.svg" "$DATA/icons/hicolor/scalable/apps/"

# ---------- apply ----------
bash "$HERE/setup/modes.sh"
say "Applying"
"$HOME/.local/bin/glasstech-mode" dark
$KW --file kdeglobals --group KDE --key widgetStyle kvantum
$KW --file kdeglobals --group General --key AccentColor "95,227,255"
$KW --file kdeglobals --group Icons --key Theme GlassTechDark
plasma-apply-colorscheme GlassTech >/dev/null || true
plasma-apply-desktoptheme glasstech >/dev/null || true
$KW --file kscreenlockerrc --group Greeter --key WallpaperPlugin org.glasstech.animated   # lock screen
$KW --file kwinrc --group Plugins --key blurEnabled true
$KW --file kwinrc --group Plugins --key contrastEnabled true
$KW --file kwinrc --group Effect-blur --key BlurStrength 10
$KW --file kwinrc --group Effect-blur --key NoiseStrength 2
dbus_eval 'var ds=desktops();for(var i=0;i<ds.length;i++){ds[i].wallpaperPlugin="org.glasstech.animated";}' || warn "Couldn't switch wallpaper (is Plasma running?)"
dbus-send --session --dest=org.kde.KWin /KWin org.kde.KWin.reconfigure 2>/dev/null || true

if [ "$KEEP_PANEL" = 0 ]; then
  say "Setting up the floating HUD taskbar"
  MONO=$(fc-list : family 2>/dev/null | grep -oE "^(Noto Sans Mono|JetBrains Mono|DejaVu Sans Mono|Source Code Pro)$" | sed -n 1p || true); MONO=${MONO:-monospace}
  L=""; HAVE_FF=0
  for d in org.kde.dolphin org.kde.konsole org.mozilla.firefox firefox systemsettings; do
    if [ "$d" = firefox ] && [ "$HAVE_FF" = 1 ]; then continue; fi
    if [ -f "/usr/share/applications/$d.desktop" ] || [ -f "$DATA/applications/$d.desktop" ]; then
      L="${L:+$L,}applications:$d.desktop"
      case "$d" in *firefox*) HAVE_FF=1 ;; esac
    fi
  done
  JS=$(sed -e "s|%%ICON%%|$DATA/icons/hicolor/scalable/apps/glasstech-launcher.svg|" -e "s|%%MONO%%|$MONO|" -e "s|%%LAUNCHERS%%|$L|" -e "s|%%LAUNCHER%%|$LAUNCHER|" "$HERE/layout/hud-panel.js")
  dbus_eval "$JS" || warn "Couldn't rebuild the taskbar (is Plasma running?)"
fi

if [ "$NO_WIDGETS" = 0 ]; then
  say "Placing HUD widgets on the desktop"
  dbus_eval "$(sed "s|%%SKIP%%|$SKIP|" "$HERE/layout/desktop-widgets.js")" || warn "Couldn't place widgets (add them via right-click > Add Widgets > search GlassTech)"
fi

# Inter: the concept's typeface (launcher, widgets). Best effort; asks for your password if needed.
if ! fc-list : family 2>/dev/null | grep -i '^Inter' >/dev/null; then
  say "Installing the Inter font"
  if command -v dnf >/dev/null; then sudo dnf install -y -q rsms-inter-fonts >/dev/null 2>&1
  elif command -v apt-get >/dev/null; then sudo apt-get install -y -qq fonts-inter >/dev/null 2>&1
  elif command -v pacman >/dev/null; then sudo pacman -S --noconfirm --needed inter-font >/dev/null 2>&1
  elif command -v zypper >/dev/null; then sudo zypper -n in google-inter-fonts >/dev/null 2>&1; fi || warn "Couldn't install Inter; the default font will be used"
fi
if [ "$NO_FRAME" = 0 ]; then bash "$HERE/addons/window-frame.sh" install || warn "Window frame step failed; your title bars are unchanged."; fi
if [ "$NO_TRACE" = 0 ]; then bash "$HERE/addons/light-trace.sh" install || warn "Light-trace step failed; the standard window animation stays."; fi
if [ "$GLASS_WINDOWS" = 1 ]; then bash "$HERE/addons/glass-windows.sh" || warn "Frosted windows couldn't be set up (see the messages above); everything else is installed."; fi
if [ "$SYSTEM" = 1 ]; then bash "$HERE/addons/system.sh" install || warn "The login screen / boot animation step failed (see above); everything else is installed."; fi

say "Restarting the Plasma shell so the new graphics load"
rm -rf "$HOME/.cache/plasma_theme_"* "$HOME/.cache/ksvg-elements"* 2>/dev/null || true
systemctl --user restart plasma-plasmashell.service 2>/dev/null || { kquitapp6 plasmashell 2>/dev/null; (setsid kstart plasmashell >/dev/null 2>&1 &); }

say "Done. Open apps pick up the new window style after you restart them (or log out and back in)."
if [ -n "${GLASSTECH_WIZARD:-}" ]; then say "To change or undo: open \"GlassTech Setup\" from the app menu"; else say "To undo: bash \"$HERE/uninstall.sh\""; fi
