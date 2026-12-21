#!/usr/bin/env bash
# GlassTech optional add-on: frosted (blurred, see-through) app windows.
# Uses Better Blur DX (https://github.com/xarblu/kwin-effects-better-blur-dx), compiled against the installed KWin.
# Re-run after a Plasma/KWin update if the frosted effect disappears (the login check will tell you).
set -euo pipefail
DATA="$HOME/.local/share/glasstech"; mkdir -p "$DATA"
SRC="$DATA/src/better-blur-dx"; STAMP="$DATA/bbdx-built-for-kwin"
say(){ printf '\033[36m[glasstech:glass]\033[0m %s\n' "$*"; }
warn(){ printf '\033[33m[glasstech:glass] %s\033[0m\n' "$*"; }
kwin_ver(){ (rpm -q --qf '%{VERSION}' kwin 2>/dev/null || dpkg-query -W -f='${Version}' kwin-wayland 2>/dev/null || pacman -Q kwin 2>/dev/null | awk '{print $2}' || kwin_wayland --version 2>/dev/null | awk '{print $2}') | head -1; }
PLUGIN=$(ls /usr/lib*/qt6/plugins/kwin/effects/plugins/better_blur_dx.so /usr/lib/*/qt6/plugins/kwin/effects/plugins/better_blur_dx.so 2>/dev/null | head -1 || true)
KV="$(kwin_ver)"

if [ -n "$PLUGIN" ] && [ "$(cat "$STAMP" 2>/dev/null)" = "$KV" ]; then
  say "Blur plugin already built for KWin $KV"
else
  say "Building blur plugin for KWin $KV (a few minutes; needs sudo)"
  if command -v dnf >/dev/null; then
    sudo dnf -y install git cmake extra-cmake-modules gcc-g++ kf6-kwindowsystem-devel plasma-workspace-devel libplasma-devel qt6-qtbase-private-devel qt6-qtbase-devel kwin-devel kf6-knotifications-devel kf6-kio-devel kf6-kcrash-devel kf6-ki18n-devel kf6-kguiaddons-devel libepoxy-devel kf6-kglobalaccel-devel kf6-kcmutils-devel kf6-kconfigwidgets-devel kf6-kdeclarative-devel kdecoration-devel wayland-devel libdrm-devel
  elif command -v pacman >/dev/null; then
    sudo pacman -S --needed --noconfirm base-devel git extra-cmake-modules qt6-tools kwin
  elif command -v apt >/dev/null; then
    sudo apt install -y git cmake g++ extra-cmake-modules qt6-tools-dev kwin-dev libkf6configwidgets-dev gettext libkf6crash-dev libkf6globalaccel-dev libkf6kio-dev libkf6service-dev libkf6notifications-dev libkf6kcmutils-dev libkdecorations3-dev libxcb-composite0-dev libxcb-randr0-dev libxcb-shm0-dev libxcb-res0-dev libxcb-sync-dev
  elif command -v zypper >/dev/null; then
    sudo zypper in -y git cmake-full gcc-c++ kf6-extra-cmake-modules kcoreaddons-devel kguiaddons-devel kconfigwidgets-devel kwindowsystem-devel ki18n-devel kiconthemes-devel kpackage-devel frameworkintegration-devel kcmutils-devel kirigami2-devel libepoxy-devel kwin6-devel
  else warn "Unknown distro: install KWin development packages manually, then re-run."; fi
  mkdir -p "$(dirname "$SRC")"
  if [ -d "$SRC/.git" ]; then git -C "$SRC" pull --ff-only; else git clone --depth 1 https://github.com/xarblu/kwin-effects-better-blur-dx "$SRC"; fi
  rm -rf "$SRC/build"; cmake -S "$SRC" -B "$SRC/build" -DCMAKE_INSTALL_PREFIX=/usr >/dev/null
  make -C "$SRC/build" -j"$(nproc)" >/dev/null
  sudo make -C "$SRC/build" install >/dev/null
  echo "$KV" > "$STAMP"
  say "Built and installed"
fi

say "Configuring blur (replaces the stock blur effect)"
K=kwriteconfig6
$K --file kwinrc --group Plugins --key blurEnabled false
$K --file kwinrc --group Plugins --key better_blur_dxEnabled true
G="Effect-better-blur-dx"
$K --file kwinrc --group $G --key BlurStrength 9
$K --file kwinrc --group $G --key NoiseStrength 1
$K --file kwinrc --group $G --key Saturation 120
$K --file kwinrc --group $G --key WindowClasses "$(printf 'firefox\nchromium\ngoogle-chrome\nvlc\nmpv\nsteam\nobs\nkrita\ngimp\nxwaylandvideobridge\nspectacle')"
$K --file kwinrc --group $G --key BlurMatching false
$K --file kwinrc --group $G --key BlurNonMatching true
$K --file kwinrc --group $G --key BlurDecorations true
$K --file kwinrc --group $G --key BlurMenus true
$K --file kwinrc --group $G --key BlurDocks true

say "Adding window opacity rules (active 90%, inactive 82%; browsers/media stay opaque)"
R=kwinrulesrc
OPQ=glasstech-opaque; GLS=glasstech-glass
existing=$(kreadconfig6 --file $R --group General --key rules 2>/dev/null || true)
list=$(printf '%s\n' "$existing" | tr ',' '\n' | { grep -v -e "^$OPQ\$" -e "^$GLS\$" -e '^$' || true; } | paste -sd, -)
list="$OPQ,$GLS${list:+,$list}"   # our rules first; opaque rule before glass rule
$K --file $R --group General --key rules "$list"
$K --file $R --group General --key count "$(printf '%s' "$list" | tr ',' '\n' | grep -c . || true)"
$K --file $R --group $OPQ --key Description "GlassTech: keep opaque"
$K --file $R --group $OPQ --key wmclass "firefox|chromium|chrome|vlc|mpv|steam|obs|krita|gimp|org.kde.kdenlive|vmware"
$K --file $R --group $OPQ --key wmclassmatch 3
$K --file $R --group $OPQ --key wmclasscomplete true
$K --file $R --group $OPQ --key opacityactive 100;   $K --file $R --group $OPQ --key opacityactiverule 2
$K --file $R --group $OPQ --key opacityinactive 100; $K --file $R --group $OPQ --key opacityinactiverule 2
$K --file $R --group $GLS --key Description "GlassTech: glass windows"
$K --file $R --group $GLS --key types 33            # normal windows + dialogs
# skip invisible helper windows (making them "90% opaque" would make them visible)
$K --file $R --group $GLS --key wmclass '^(?!.*(xwaylandvideobridge|plasmashell|krunner|polkit|xdg-desktop-portal|spectacle|org.kde.plasma)).*$'
$K --file $R --group $GLS --key wmclassmatch 3
$K --file $R --group $GLS --key wmclasscomplete true
$K --file $R --group $GLS --key opacityactive 90;    $K --file $R --group $GLS --key opacityactiverule 2
$K --file $R --group $GLS --key opacityinactive 82;  $K --file $R --group $GLS --key opacityinactiverule 2

say "Installing login check (notifies you if a KWin update needs a rebuild)"
mkdir -p "$HOME/.config/autostart" "$DATA"
cat > "$DATA/check-blur.sh" <<'CHK'
#!/usr/bin/env bash
v=$( (rpm -q --qf '%{VERSION}' kwin 2>/dev/null || pacman -Q kwin 2>/dev/null | awk '{print $2}' || dpkg-query -W -f='${Version}' kwin-wayland 2>/dev/null) | head -1)
[ "$v" = "$(cat "$HOME/.local/share/glasstech/bbdx-built-for-kwin" 2>/dev/null)" ] && exit 0
notify-send -a GlassTech -i preferences-desktop-theme "GlassTech: frosted windows paused" "KWin was updated to $v. Re-run: install.sh --glass-windows"
CHK
chmod +x "$DATA/check-blur.sh"
cat > "$HOME/.config/autostart/glasstech-check-blur.desktop" <<DESK
[Desktop Entry]
Type=Application
Name=GlassTech blur check
Exec=$DATA/check-blur.sh
X-KDE-autostart-phase=2
NoDisplay=true
DESK

dbus-send --session --dest=org.kde.KWin /KWin org.kde.KWin.reconfigure 2>/dev/null || true
RUNNING=$(gdbus call --session --dest org.kde.KWin --object-path /KWin --method org.kde.KWin.supportInformation 2>/dev/null | grep -oE 'KWin version: [0-9.]+' | awk '{print $3}' || true)
if [ -n "$RUNNING" ] && [ "$RUNNING" != "$KV" ]; then
  warn "The running KWin is older than the installed one: log out and back in (or reboot) to activate frosted windows."
fi
say "Frosted windows enabled. To turn them off: bash uninstall.sh --glass-windows-only"
