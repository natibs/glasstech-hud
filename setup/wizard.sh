#!/usr/bin/env bash
# GlassTech setup wizard — installs, updates, reconfigures or removes the GlassTech HUD desktop.
# Graphical (KDE dialogs) when possible, plain terminal prompts otherwise.
#   wizard.sh              interactive
#   wizard.sh --yes        install with the default choices, no questions
#   wizard.sh --uninstall  remove GlassTech and restore your previous desktop
set -uo pipefail
VERSION="1.5.1"
SELF_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PKG="$(cd "$SELF_DIR/.." && pwd)"                       # the glasstech/ folder
STATE="$HOME/.local/share/glasstech"; mkdir -p "$STATE"
HOME_PKG="$STATE/package/glasstech"                   # where a kept copy lives (menu entry, later removal)
LOG="$STATE/setup.log"
TITLE="GlassTech Setup $VERSION"
TMP=$(mktemp -d); trap 'rm -rf "$TMP"; [ -n "${KEEPALIVE:-}" ] && kill "$KEEPALIVE" 2>/dev/null' EXIT

MODE=text
if command -v kdialog >/dev/null && { [ -n "${WAYLAND_DISPLAY:-}" ] || [ -n "${DISPLAY:-}" ]; }; then MODE=kde; fi
AUTO=0; ACTION=""
for a in "$@"; do case "$a" in --yes) AUTO=1 ;; --uninstall) ACTION=remove ;; --text) MODE=text ;; esac; done
[ $AUTO = 1 ] && MODE=text   # unattended: no dialogs

# ------------------------------------------------------------------ UI helpers
msg()   { if [ $MODE = kde ]; then kdialog --title "$TITLE" --msgbox "$1"; else printf '\n%s\n' "$1"; fi; }
err()   { if [ $MODE = kde ]; then kdialog --title "$TITLE" --error "$1"; else printf '\nERROR: %s\n' "$1" >&2; fi; }
yesno() { # $1 text  -> 0 yes / 1 no
  [ $AUTO = 1 ] && return 0
  if [ $MODE = kde ]; then kdialog --title "$TITLE" --yesno "$1"; return; fi
  local r; printf '\n%s [Y/n] ' "$1"; read -r r; [ -z "$r" ] || [[ $r =~ ^[Yy] ]]
}
input() { # $1 text $2 default
  [ $AUTO = 1 ] && { echo "$2"; return; }
  if [ $MODE = kde ]; then kdialog --title "$TITLE" --inputbox "$1" "$2"; return; fi
  local r; printf '\n%s [%s] ' "$1" "$2" >&2; read -r r; echo "${r:-$2}"
}
pickfile() {
  if [ $MODE = kde ]; then kdialog --title "$TITLE" --getopenfilename "$HOME" "JSON files (*.json)"; return; fi
  local r; printf '\nPath to the client .json file: ' >&2; read -r r; echo "$r"
}
# checklist: lines "tag|label|on/off" on stdin -> chosen tags on stdout (space separated)
checklist() {
  local text="$1" items=() tag label st
  while IFS='|' read -r tag label st; do items+=("$tag" "$label" "$st"); done
  if [ $AUTO = 1 ]; then local i; for ((i=0;i<${#items[@]};i+=3)); do [ "${items[i+2]}" = on ] && printf '%s ' "${items[i]}"; done; return 0; fi
  if [ $MODE = kde ]; then kdialog --title "$TITLE" --geometry 640x420 --checklist "$text" "${items[@]}" | tr -d '"'; return; fi
  printf '\n%s\n' "$text" >&2
  local i out=""
  for ((i=0;i<${#items[@]};i+=3)); do
    local def=${items[i+2]} r; printf '  %s? [%s] ' "${items[i+1]}" "$([ $def = on ] && echo Y/n || echo y/N)" >&2; read -r r
    if [ -z "$r" ]; then [ $def = on ] && out+="${items[i]} "; elif [[ $r =~ ^[Yy] ]]; then out+="${items[i]} "; fi
  done; echo "$out"
}
# progress bar
P_SVC=""; P_PATH=""; P_VAL=0
p_start() {
  if [ $MODE = kde ] && [ $AUTO = 0 ]; then
    read -r P_SVC P_PATH < <(kdialog --title "$TITLE" --progressbar "$1" 100)
  else echo "== $1"; fi
}
p_set() { # $1 percent  $2 label
  P_VAL=$1
  if [ -n "$P_SVC" ]; then
    gdbus call --session --dest "$P_SVC" --object-path "$P_PATH" --method org.freedesktop.DBus.Properties.Set \
      org.kde.kdialog.ProgressDialog value "<int32 $1>" >/dev/null 2>&1
    [ -n "${2:-}" ] && gdbus call --session --dest "$P_SVC" --object-path "$P_PATH" \
      --method org.kde.kdialog.ProgressDialog.setLabelText "$2" >/dev/null 2>&1
  else [ -n "${2:-}" ] && echo "   [$1%] $2"; fi
}
p_end() { [ -n "$P_SVC" ] && gdbus call --session --dest "$P_SVC" --object-path "$P_PATH" --method org.kde.kdialog.ProgressDialog.close >/dev/null 2>&1; P_SVC=""; }
# run a step, log it, map its "[glasstech] ..." lines to the progress bar between $1 and $2
run_step() { # from to cmd...
  local from=$1 to=$2; shift 2
  local n=0 line
  { "$@" 2>&1; echo "__RC__ $?"; } | while IFS= read -r line; do
    echo "$line" >> "$LOG"
    case "$line" in
      "__RC__ "*) echo "${line#__RC__ }" > "$TMP/rc" ;;
      *"[glasstech"*|"Installing "*)
        n=$((n+1)); local v=$(( from + (to - from) * n / (n + 4) ))
        p_set "$v" "$(echo "$line" | sed -e 's/\x1b\[[0-9;]*m//g' -e 's/^\[glasstech[^]]*\] *//')" ;;
    esac
  done
  p_set "$to"
  return "$(cat "$TMP/rc" 2>/dev/null || echo 1)"
}

# ------------------------------------------------------------------ sudo (graphical password prompt)
SUDO_READY=0
need_sudo() {
  [ $SUDO_READY = 1 ] && return 0
  if [ $MODE = kde ]; then
    mkdir -p "$TMP/bin"
    cat > "$TMP/askpass" <<A
#!/bin/sh
exec kdialog --title "$TITLE" --password "GlassTech needs your password to install packages and system parts."
A
    printf '#!/bin/sh\nexec /usr/bin/sudo -A "$@"\n' > "$TMP/bin/sudo"
    chmod +x "$TMP/askpass" "$TMP/bin/sudo"
    export SUDO_ASKPASS="$TMP/askpass" PATH="$TMP/bin:$PATH"
  fi
  sudo -v || return 1
  SUDO_READY=1
  ( while sleep 45; do sudo -n -v 2>/dev/null || exit; done ) & KEEPALIVE=$!
}

# ------------------------------------------------------------------ checks
echo "=== GlassTech setup $(date) ===" >> "$LOG"
if ! command -v plasmashell >/dev/null; then
  err "GlassTech is a theme for KDE Plasma 6, and Plasma isn't installed here.

Install the KDE Plasma desktop first (for example Fedora KDE, Kubuntu, KDE neon, or the 'plasma' group on Arch), log into a Plasma session, then run this setup again."
  exit 1
fi
PV=$(plasmashell --version 2>/dev/null | grep -oE '[0-9]+' | head -1)
if [ "${PV:-0}" -lt 6 ]; then err "GlassTech needs KDE Plasma 6 (this system has Plasma ${PV:-?})."; exit 1; fi
if ! gdbus call --session --dest org.kde.plasmashell --object-path /PlasmaShell --method org.freedesktop.DBus.Peer.Ping >/dev/null 2>&1; then
  err "Please run this from inside your KDE Plasma session (log in to Plasma, then start the setup again)."; exit 1
fi

. "$SELF_DIR/detect.sh"
{ echo "detected: $GT_DISTRO | Plasma $GT_PLASMA | KWin $GT_KWIN | $GT_SESSION | pkg=$GT_PKG immutable=$GT_IMMUTABLE | dm=$GT_DM splash=$GT_SPLASH"; } >> "$LOG"
INSTALLED=0; [ -d "$STATE/backup-original" ] && INSTALLED=1

# ------------------------------------------------------------------ choose action
if [ -z "$ACTION" ]; then
  if [ $INSTALLED = 1 ] && [ $AUTO = 0 ]; then
    if [ $MODE = kde ]; then
      ACTION=$(kdialog --title "$TITLE" --radiolist "GlassTech is already installed. What would you like to do?" \
        install "Update / change which parts are installed" on  remove "Remove GlassTech and restore my previous desktop" off) || exit 0
    else
      printf '\nGlassTech is already installed.\n  1) Update / change parts\n  2) Remove it\nChoice [1]: '; read -r c
      [ "$c" = 2 ] && ACTION=remove || ACTION=install
    fi
  else ACTION=install; fi
fi

# keep a copy of the package so the menu entry (and later removal) work after the download is gone
keep_copy() {
  [ "$PKG" = "$HOME_PKG" ] && return
  rm -rf "$STATE/package.new"; mkdir -p "$STATE/package.new"; cp -a "$PKG" "$STATE/package.new/"
  rm -rf "$STATE/package"; mv "$STATE/package.new" "$STATE/package"
}
menu_entry() {
  mkdir -p "$HOME/.local/share/applications"
  cat > "$HOME/.local/share/applications/glasstech-setup.desktop" <<D
[Desktop Entry]
Type=Application
Name=GlassTech Setup
Comment=Change, update or remove the GlassTech HUD desktop
Exec=bash "$HOME_PKG/setup/wizard.sh"
Icon=$HOME/.local/share/icons/hicolor/scalable/apps/glasstech-launcher.svg
Categories=Settings;DesktopSettings;
D
}

# ------------------------------------------------------------------ remove
if [ "$ACTION" = remove ]; then
  yesno "Remove GlassTech?

Your previous colors, panel, window style and wallpaper are restored from the backup made at install time. If the login screen / boot animation were installed, your password is needed to undo them." || exit 0
  if [ -f /etc/plasmalogin.conf.d/90-glasstech.conf ] || [ -f /var/lib/glasstech/plymouth-previous ]; then need_sudo || { err "Password needed to undo the login screen and boot animation."; exit 1; }; fi
  p_start "Removing GlassTech…"
  run_step 5 95 bash "$PKG/uninstall.sh"; rc=$?
  rm -f "$HOME/.local/share/applications/glasstech-setup.desktop"
  p_set 100 "Done"; p_end
  if [ $rc = 0 ]; then msg "GlassTech was removed and your previous desktop restored.

Log out and back in to finish resetting open apps."
  else err "Removal finished with errors. Details are in:
$LOG"; fi
  # remove the kept copy last (this script may be running from it)
  ( sleep 3; rm -rf "$STATE/package" ) >/dev/null 2>&1 &
  exit $rc
fi

# ------------------------------------------------------------------ install / update
if [ $INSTALLED = 0 ]; then
  yesno "Welcome to GlassTech $VERSION — a sci-fi \"glass HUD\" look for KDE Plasma 6.

It changes colors, the Plasma style, wallpaper, taskbar, launcher, window frames and animations, and adds desktop widgets. Your current settings are backed up first, and \"GlassTech Setup\" in the app menu can remove everything later.

Detected: $GT_DISTRO · Plasma $GT_PLASMA · ${GT_SESSION^} session$( [ "$GT_IMMUTABLE" = yes ] && printf '\n(Image-based system: %s. Only the parts that live in your home folder can be installed.)' "$GT_IMMUTABLE_KIND")

Continue?" || exit 0
fi

opt() { # tag label ok why default
  if [ "$3" = yes ]; then echo "$1|$2|$5"; else echo "$1|$2  — not available: $4|off"; fi
}
SYSLABEL="Login screen + boot animation (system-wide, asks for your password)"
[ "$GT_OK_SYSTEM" = yes ] && [ "$GT_OK_LOGIN" = no ] && SYSLABEL="Boot animation (system-wide; login screen theme not available: this system uses ${GT_DM})"
[ "$GT_OK_SYSTEM" = yes ] && [ "$GT_OK_BOOT" = no ] && SYSLABEL="Login screen (system-wide; boot animation not available: no Plymouth splash enabled)"
CHOICE=$( {
  opt taskbar "HUD taskbar + launcher (replaces your bottom panel)" yes "" on
  opt widgets "Desktop widgets: clock, system gauges, weather, agenda, network" yes "" on
  opt dolphin "Dolphin: larger icons, sidebar, toolbar and status bar" yes "" on
  opt frame "Window frame: cyan outline, corner brackets, glow" "$GT_OK_FRAME" "$GT_WHY_FRAME" on
  opt trace "Light-trace animation when windows open and close" "$GT_OK_TRACE" "$GT_WHY_TRACE" on
  opt glass "Frosted see-through windows (builds a KWin plugin, takes ~5 min)" "$GT_OK_GLASS" "$GT_WHY_GLASS" off
  opt system "$SYSLABEL" "$GT_OK_SYSTEM" "$GT_WHY_SYSTEM" off
} \
  | checklist "This system: $GT_DISTRO · Plasma $GT_PLASMA · ${GT_SESSION^} session
The core theme (colors, glass style, animated wallpaper, lock screen) is always installed. Choose the extras:") || exit 0
# drop anything that isn't available here, even if it was ticked
for t in frame:GT_OK_FRAME trace:GT_OK_TRACE glass:GT_OK_GLASS system:GT_OK_SYSTEM; do
  n=${t#*:}; [ "${!n}" = yes ] || CHOICE=$(echo " $CHOICE " | sed "s/ ${t%%:*} / /")
done
has() { [[ " $CHOICE " == *" $1 "* ]]; }

# weather location
CITY=""; LAT=""; LON=""
if has widgets; then
  tz=$(timedatectl show -p Timezone --value 2>/dev/null | awk -F/ '{print $NF}' | tr '_' ' ')
  CITY=$(input "Weather widget — which city?" "${tz:-Zurich}") || CITY=""
  if [ -n "$CITY" ]; then
    q=$(python3 -c 'import urllib.parse,sys; print(urllib.parse.quote(sys.argv[1]))' "$CITY")
    geo=$(curl -fsS --max-time 8 "https://geocoding-api.open-meteo.com/v1/search?name=$q&count=1&format=json" 2>/dev/null)
    read -r CNAME LAT LON < <(python3 -c '
import json,sys
try:
  r=json.loads(sys.stdin.read())["results"][0]; print(r["name"].replace(" ","_"), r["latitude"], r["longitude"])
except Exception: print("", "", "")' <<<"$geo")
    if [ -n "$LAT" ]; then CITY=${CNAME//_/ }; else
      msg "Couldn't look up \"$CITY\" (offline or unknown name). The weather widget keeps its default; you can change it later in the widget's settings."; CITY=""; fi
  fi
fi

# confirm
summary="Ready to install GlassTech $VERSION:
  • Core theme"
for t in taskbar widgets dolphin frame trace glass system; do has $t && case $t in
  taskbar) summary+=$'\n  • HUD taskbar + launcher' ;; widgets) summary+=$'\n  • Desktop widgets'"${CITY:+ (weather: $CITY)}" ;;
  dolphin) summary+=$'\n  • Dolphin layout and toolbar' ;;
  frame) summary+=$'\n  • Window frame' ;; trace) summary+=$'\n  • Light-trace animation' ;;
  glass) summary+=$'\n  • Frosted windows (plugin build)' ;; system) summary+=$'\n  • Login screen + boot animation' ;; esac; done
yesno "$summary

Install now?" || exit 0

# password only if something needs it
MISSING=$(bash "$PKG/setup/deps.sh" check | awk '{print $2}' | tr '\n' ' ')
if [ -n "$MISSING" ] && [ "$GT_CAN_INSTALL" = no ]; then
  msg "Some optional pieces aren't installed and can't be added automatically on this system: $MISSING

GlassTech installs anyway and skips or replaces what needs them (for example the standard launcher instead of the GlassTech one, or default fonts instead of Inter). Install them through your system's own tools to get the full experience."
  echo "missing, not installable here: $MISSING" >> "$LOG"; MISSING=""
fi
if [ -n "$MISSING" ] || has glass || has system; then
  need_sudo || { err "Your password is needed to install packages${MISSING:+ ($MISSING)} and the selected system parts."; exit 1; }
fi

p_start "Installing GlassTech…"
keep_copy
if [ -n "$MISSING" ]; then
  p_set 3 "Installing required packages: $MISSING"
  run_step 3 20 bash "$PKG/setup/deps.sh" install
  still=$(bash "$PKG/setup/deps.sh" check | awk '{print $2}' | tr '\n' ' ')
  [ -n "$still" ] && echo "Still missing after install: $still" >> "$LOG"
fi

FLAGS=()
has taskbar || FLAGS+=(--keep-panel)
has widgets || FLAGS+=(--no-widgets)
has dolphin || FLAGS+=(--keep-dolphin)
has frame   || FLAGS+=(--no-frame)
has trace   || FLAGS+=(--no-trace)
has glass   && FLAGS+=(--glass-windows)
has system  && FLAGS+=(--system)
GLASSTECH_WIZARD=1 run_step 20 90 bash "$PKG/install.sh" "${FLAGS[@]}"; rc=$?

p_set 92 "Finishing up"
if [ $rc = 0 ] && [ -n "$LAT" ]; then
  gdbus call --session --dest org.kde.plasmashell --object-path /PlasmaShell --method org.kde.PlasmaShell.evaluateScript \
    "var ds=desktops();for(var i=0;i<ds.length;i++){var ws=ds[i].widgets();for(var j=0;j<ws.length;j++)if(ws[j].type=='org.glasstech.infocard'){ws[j].currentConfigGroup=['General'];ws[j].writeConfig('city','$(printf %s "$CITY" | sed "s/'/\\\\'/g")');ws[j].writeConfig('latitude','$LAT');ws[j].writeConfig('longitude','$LON');}}" >/dev/null 2>&1
fi
menu_entry
p_set 100 "Done"; p_end

# Agenda widget: connect a calendar now (optional, read-only)
GCAL="$HOME/.local/bin/glasstech-gcal"
if [ $rc = 0 ] && has widgets && [ $AUTO = 0 ] && [ -x "$GCAL" ] && \
   ! "$GCAL" status 2>/dev/null | grep -q '"google_connected": true\|"link": true'; then
  GOOGLE_OK=$("$GCAL" status 2>/dev/null | grep -q '"google_available": true' && echo 1 || echo 0)
  CAL=""
  if [ $MODE = kde ]; then
    if [ "$GOOGLE_OK" = 1 ]; then
      CAL=$(kdialog --title "$TITLE" --radiolist "Show your calendar in the Agenda widget? (read-only: it can never change anything)" \
        google "Sign in with Google (opens your browser)" on \
        link "Paste a calendar link (Google, Outlook, Apple, Nextcloud…)" off \
        later "Not now (you can connect from the widget later)" off) || CAL=later
    else
      CAL=$(kdialog --title "$TITLE" --radiolist "Show your calendar in the Agenda widget? (read-only)" \
        link "Paste a calendar link (Google, Outlook, Apple, Nextcloud…)" on \
        later "Not now (you can connect from the widget later)" off) || CAL=later
    fi
  else
    printf '\nShow your calendar in the Agenda widget (read-only)?\n' >&2
    [ "$GOOGLE_OK" = 1 ] && printf '  g) Sign in with Google\n' >&2
    printf '  l) Paste a calendar link (iCal)\n  n) Not now\nChoice [n]: ' >&2
    read -r r; case "$r" in g|G) [ "$GOOGLE_OK" = 1 ] && CAL=google ;; l|L) CAL=link ;; *) CAL=later ;; esac
  fi
  case "$CAL" in
    google) "$GCAL" connect >> "$LOG" 2>&1 || true ;;
    link) if [ $MODE = kde ]; then "$GCAL" link-dialog >> "$LOG" 2>&1 || true
          else printf 'Paste the private iCal link and press Enter: ' >&2; "$GCAL" link-set | tee -a "$LOG" || true; fi ;;
  esac
fi

if [ $rc != 0 ]; then
  err "Installation stopped with an error. Details are in:
$LOG

Your original settings are safe in the backup; \"GlassTech Setup\" in the app menu can remove what was installed."
  exit $rc
fi
done_text="GlassTech is installed.

Log out and back in once so every app picks up the new style.${GCAL_FILE:+

Agenda: click Connect in the widget to sign in to Google (read-only).}

Change parts, update or remove GlassTech any time from \"GlassTech Setup\" in the app menu."
if [ $MODE = kde ] && [ $AUTO = 0 ]; then
  "$HOME/.local/bin/glasstech-mode" || true
  if kdialog --title "$TITLE" --yes-label "Log out now" --no-label "Later" --yesno "$done_text"; then
    gdbus call --session --dest org.kde.Shutdown --object-path /Shutdown --method org.kde.Shutdown.logout >/dev/null 2>&1 || true
  fi
else msg "$done_text"; fi
