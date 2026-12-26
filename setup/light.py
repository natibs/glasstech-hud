"""Create matching light variants using the same geometry as the dark artwork."""
import re
from pathlib import Path

home = Path.home()
data = home / '.local/share'
src = Path(__file__).resolve().parents[1]
gold = '835916'
ink = '302d29'
colors = {
    '0b1e2d':'eee7da','14647f':'865e20',
    '081420':'f5f3ee','04101c':'fffdf8','06101b':'fffefa','0a1826':'ece9e3',
    '0e2234':'ebe7de','0c1c2c':'ebe7df','12283c':'e3ded4','050f19':'faf8f3',
    '5fe3ff':gold,'e8fbff':ink,'def6ff':ink,'80a8bc':'665f54','6f8fa0':'776f63',
    '2296ba':'90631c','1c80a0':'775016','1a6f8a':'816339','96c8ff':'674067',
    'ff606e':'ab3439','ffb547':'965300','5ae6aa':'266348','d2f0fa':'fff4df',
    '96c8dc':'675d4c','ffffff':'ffffff','000000':'000000'
}

def rgb(h):
    return ','.join(str(x) for x in bytes.fromhex(h))

def tint(m):
    h = m[1].lower()
    r,g,b = bytes.fromhex(h)
    if h in colors:
        return '#' + colors[h]
    if b > r and g > 120:
        return '#' + gold
    if b > r:
        v = max(163, 255 - g)
        return f'#{v:02x}{v-3:02x}{v-10:02x}'
    return m[0]

def generate(source, target):
    target.parent.mkdir(parents=True, exist_ok=True)
    s = source.read_text()
    if source.suffix in ('.colors','') or source.name == 'GlassTechrc':
        palette = {rgb(k):rgb(v) for k,v in colors.items()}
        s = re.sub(r'(?<==)\d+,\d+,\d+', lambda m:palette.get(m[0],m[0]),s)
        s = s.replace('Name=GlassTech','Name=GlassTech Light').replace('ColorScheme=GlassTech','ColorScheme=GlassTechLight')
    if source.suffix in ('.svg','.kvconfig'):
        s = re.sub(r'#([a-fA-F0-9]{6})\b',tint,s)
        s = s.replace('=white','=#302d29').replace('highlight.text.color=#302d29','highlight.text.color=#ffffff')
    if source.name in ('metadata.json','metadata.desktop'):
        s = s.replace('"glasstech"', '"glasstechlight"').replace('GlassTech','GlassTechLight').replace('cyan','gold').replace('navy','ivory')
    target.write_text(s)

generate(src/'colors/GlassTech.colors',data/'color-schemes/GlassTechLight.colors')
for folder, parent in [('plasma/desktoptheme/glasstech',data/'plasma/desktoptheme'),
                       ('aurorae/GlassTech',data/'aurorae/themes'),
                       ('kvantum/GlassTech',home/'.config/Kvantum')]:
    base = src/folder
    variant = 'glasstechlight' if base.name=='glasstech' else 'GlassTechLight'
    for f in base.rglob('*'):
        if f.is_file():
            generate(f,parent/variant/str(f.relative_to(base)).replace('GlassTech',variant))
