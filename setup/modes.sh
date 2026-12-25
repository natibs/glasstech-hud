#!/usr/bin/env bash
set -eu
root=$(cd "$(dirname "$0")/.." && pwd)
python3 "$root/setup/light.py"
themes="$HOME/.local/share/plasma/look-and-feel"
state="$HOME/.local/share/glasstech"
mkdir -p "$themes" "$state"
# Save the pre-GlassTech global package separately for upgrades from 1.3.
if [ ! -f "$state/previous-global" ]; then
    previous=$(kreadconfig6 --file kdeglobals --group KDE --key LookAndFeelPackage)
    if [ -z "$previous" ] && [ -f "$HOME/.config/kdedefaults/package" ]; then
        previous=$(cat "$HOME/.config/kdedefaults/package")
    fi
    printf '%s\n' "${previous:-org.kde.breeze.desktop}" > "$state/previous-global"
fi
for mode in light dark; do
    id="org.glasstech.$mode.desktop"
    cp -r "$root/plasma/look-and-feel/$id" "$themes/"
    kwriteconfig6 --notify --file kdeglobals --group KDE --key "Default${mode^}LookAndFeel" "$id"
done
install -Dm755 "$root/bin/glasstech-mode" "$HOME/.local/bin/glasstech-mode"
mkdir -p "$HOME/.local/share/applications" "$HOME/.config/systemd/user"
cat > "$HOME/.local/share/applications/glasstech-mode.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=GlassTech Appearance
Exec="$HOME/.local/bin/glasstech-mode"
Icon=preferences-desktop-color
Categories=Settings;DesktopSettings;
DESKTOP
cd "$HOME/.config/systemd/user"
watch_setting() {
    local unit=$1 file=$2 action=$3
    cat > "$unit.path" <<UNIT
[Unit]
Description=Follow Plasma changes in $file for GlassTech
PartOf=graphical-session.target
[Path]
PathChanged=%h/.config/$file
[Install]
WantedBy=graphical-session.target
UNIT
    cat > "$unit.service" <<UNIT
[Unit]
Description=Synchronize GlassTech appearance from $file
[Service]
Type=oneshot
# Wait for Plasma to finish updating kdeglobals, plasmarc and kdedefaults together.
ExecStartPre=/usr/bin/sleep 0.8
ExecStart=%h/.local/bin/glasstech-mode $action
UNIT
}
watch_setting glasstech-mode kdeglobals sync
watch_setting glasstech-style plasmarc sync-style
systemctl --user daemon-reload
systemctl --user enable --now glasstech-mode.path glasstech-style.path
