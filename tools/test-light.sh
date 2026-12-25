#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export HOME=$(mktemp -d)
trap 'rm -rf "$HOME"' EXIT
python3 setup/light.py
python3 - <<'PY'
from pathlib import Path
import configparser, json, xml.etree.ElementTree as ET
root=Path.home()/'.local/share'
light=root/'plasma/desktoptheme/glasstechlight'
assert json.loads((light/'metadata.json').read_text())['KPlugin']['Id']=='glasstechlight'
assert (root/'aurorae/themes/GlassTechLight/GlassTechLightrc').exists()
for f in Path.home().rglob('*.svg'):
    ET.parse(f)
for f in (light/'colors', root/'color-schemes/GlassTechLight.colors'):
    colors=configparser.ConfigParser()
    colors.read(f)
    for group in ['Window','View','Button']:
        c=colors['Colors:'+group]
        assert min(map(int,c['BackgroundNormal'].split(',')[:3]))>200
        assert max(map(int,c['ForegroundNormal'].split(',')))<80
PY
python3 - <<'PY'
from pathlib import Path
import configparser, json
for mode, scheme in [('dark','GlassTech'), ('light','GlassTechLight')]:
    package = 'org.glasstech.' + mode + '.desktop'
    folder = Path('plasma/look-and-feel') / package
    metadata = json.loads((folder/'metadata.json').read_text())
    assert metadata['KPlugin']['Id'] == package
    assert metadata['KPackageStructure'] == 'Plasma/LookAndFeel'
    defaults = configparser.ConfigParser()
    defaults.read(folder/'contents/defaults')
    assert defaults['kdeglobals][General']['ColorScheme'] == scheme
    assert defaults['plasmarc][Theme']['name'] == scheme.lower()
    assert (folder/'contents/previews/preview.png').stat().st_size > 0
    assert not (folder/'contents/layouts').exists()
PY
