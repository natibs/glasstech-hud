#!/usr/bin/env bash
# GlassTech Light Trace: window open/close animation (KWin scripted effect + GLSL shader).
# usage: light-trace.sh install|uninstall
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
say(){ printf '\033[36m[glasstech]\033[0m %s\n' "$*"; }
E="--dest org.kde.KWin --object-path /Effects --method org.kde.kwin.Effects"
case "${1:-install}" in
install)
  say "Installing the light-trace window animation"
  kpackagetool6 -t KWin/Effect -u "$HERE/kwin/glasstech_trace" >/dev/null 2>&1 || kpackagetool6 -t KWin/Effect -i "$HERE/kwin/glasstech_trace" >/dev/null
  kpackagetool6 -t KWin/Script -u "$HERE/kwin/glasstech_launchspark" >/dev/null 2>&1 || kpackagetool6 -t KWin/Script -i "$HERE/kwin/glasstech_launchspark" >/dev/null
  kwriteconfig6 --file kwinrc --group Plugins --key glasstech_launchsparkEnabled true
  # it replaces the stock open/close animation (same exclusive slot in System Settings)
  kwriteconfig6 --file kwinrc --group Plugins --key glasstech_traceEnabled true
  kwriteconfig6 --file kwinrc --group Plugins --key scaleEnabled false
  kwriteconfig6 --file kwinrc --group Plugins --key glideEnabled false
  gdbus call --session --dest org.kde.KWin --object-path /KWin --method org.kde.KWin.reconfigure >/dev/null 2>&1 || true
  gdbus call --session $E.unloadEffect glasstech_trace >/dev/null 2>&1 || true
  gdbus call --session $E.loadEffect glasstech_trace >/dev/null 2>&1 || true
  S="--dest org.kde.KWin --object-path /Scripting --method org.kde.kwin.Scripting"
  gdbus call --session $S.unloadScript glasstech_launchspark >/dev/null 2>&1 || true
  gdbus call --session $S.start >/dev/null 2>&1 || true
  sleep 1
  # self-check: if KWin couldn't compile the shader (e.g. an older KWin), don't leave windows without an animation
  if [ -n "${GT_FAKE_TRACE_FAIL:-}" ] || ! gdbus call --session $E.isEffectLoaded glasstech_trace 2>/dev/null | grep -q true; then
    printf '\033[33m[glasstech] %s\033[0m\n' "Light-trace animation couldn't start on this KWin ($(kwin_wayland --version 2>/dev/null | awk '{print $2}')); keeping the standard window animation."
    kwriteconfig6 --file kwinrc --group Plugins --key glasstech_traceEnabled false
    kwriteconfig6 --file kwinrc --group Plugins --key glasstech_launchsparkEnabled false
    kwriteconfig6 --file kwinrc --group Plugins --key scaleEnabled --delete
    gdbus call --session $E.unloadEffect glasstech_trace >/dev/null 2>&1 || true
    gdbus call --session $S.unloadScript glasstech_launchspark >/dev/null 2>&1 || true
    gdbus call --session --dest org.kde.KWin --object-path /KWin --method org.kde.KWin.reconfigure >/dev/null 2>&1 || true
    gdbus call --session $E.loadEffect scale >/dev/null 2>&1 || true
  fi
  ;;
uninstall)
  gdbus call --session $E.unloadEffect glasstech_trace >/dev/null 2>&1 || true
  kwriteconfig6 --file kwinrc --group Plugins --key glasstech_traceEnabled --delete
  kwriteconfig6 --file kwinrc --group Plugins --key scaleEnabled --delete
  kwriteconfig6 --file kwinrc --group Plugins --key glideEnabled --delete
  kwriteconfig6 --file kwinrc --group Effect-glasstech_trace --key Duration --delete
  kwriteconfig6 --file kwinrc --group Effect-glasstech_trace --key CloseDuration --delete
  kpackagetool6 -t KWin/Effect -r glasstech_trace >/dev/null 2>&1 || true
  kwriteconfig6 --file kwinrc --group Plugins --key glasstech_launchsparkEnabled --delete
  kwriteconfig6 --file kwinrc --group Script-glasstech_launchspark --key Duration --delete
  gdbus call --session --dest org.kde.KWin --object-path /Scripting --method org.kde.kwin.Scripting.unloadScript glasstech_launchspark >/dev/null 2>&1 || true
  kpackagetool6 -t KWin/Script -r glasstech_launchspark >/dev/null 2>&1 || true
  gdbus call --session --dest org.kde.KWin --object-path /KWin --method org.kde.KWin.reconfigure >/dev/null 2>&1 || true
  ;;
esac
