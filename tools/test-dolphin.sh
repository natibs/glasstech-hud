#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
sandbox=$(mktemp -d)
trap 'rm -rf "$sandbox"' EXIT
export HOME="$sandbox" XDG_CONFIG_HOME="$sandbox/.config" XDG_DATA_HOME="$sandbox/.local/share"
export DBUS_SESSION_BUS_ADDRESS=unix:path="$sandbox/bus"
mkdir -p "$XDG_CONFIG_HOME"
python3 setup/icons.py
python3 - <<'PY'
from pathlib import Path
import xml.etree.ElementTree as ET
root = Path.home()/'.local/share/icons'
trees = []
for mode in ('Dark', 'Light'):
    folder = root/('GlassTech'+mode)
    icons = {f.relative_to(folder): f.read_bytes() for f in folder.rglob('*.svg')}
    assert len(icons) > 100 and (folder/'index.theme').exists()
    for svg in icons.values():
        ET.fromstring(svg)
    trees.append(icons)
assert trees[0].keys() == trees[1].keys() and trees[0] != trees[1]
print(len(icons), 'icons per theme')
PY
config=(--file dolphinrc --group IconsMode)
kwriteconfig6 "${config[@]}" --key IconSize 48
bash setup/dolphin.sh install
bash setup/dolphin.sh install
test "$(kreadconfig6 "${config[@]}" --key IconSize)" = 64
kwriteconfig6 "${config[@]}" --key PreviewSize 96
bash setup/dolphin.sh restore
test "$(kreadconfig6 "${config[@]}" --key IconSize)" = 48
test "$(kreadconfig6 "${config[@]}" --key PreviewSize)" = 96
test -z "$(kreadconfig6 "${config[@]}" --key MaximumTextLines)"
