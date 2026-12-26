"""Render GlassTech's two freedesktop icon themes from shared line drawings."""
from pathlib import Path

ROOT = Path.home() / '.local/share/icons'
# Paths use a 24-unit grid. Folder and file badges use the same artwork as actions.
paths = {
    'home':'M2 11L12 3l10 8M5 10v11h5v-7h4v7h5V10',
    'desktop':'M2 4h20v13H2ZM12 17v4M7 21h10',
    'download':'M12 2v13m-6-6 6 6 6-6M3 16v5h18v-5',
    'upload':'M12 16V3m-6 6 6-6 6 6M3 16v5h18v-5',
    'document':'M5 2h10l4 4v16H5ZM9 10h6m-6 4h6m-6 4h4',
    'image':'M2 4h20v16H2ZM3 18l6-7 4 4 3-3 5 5M16 8h1',
    'music':'M9 17V5l11-2v12M9 9l11-2M9 17a3 3 0 1 1-6 0 3 3 0 1 1 6 0M20 15a3 3 0 1 1-6 0 3 3 0 1 1 6 0',
    'video':'M3 4h18v16H3ZM10 8l6 4-6 4Z',
    'share':'M12 3v7M5 16v-4h14v4M2 16h6v5H2Zm14 0h6v5h-6ZM9 3h6v5H9Z',
    'star':'M12 2l3 7 7 .5-5 5 1 7-6-3.5-6 3.5 1-7-5-5L9 9Z',
    'template':'M3 3h18v18H3ZM3 9h18M10 9v12',
    'code':'M7 6l-6 6 6 6M17 6l6 6-6 6M15 3 9 21',
    'archive':'M3 4h18v5H3ZM5 9v12h14V9M10 13h4',
    'lock':'M5 10h14v11H5ZM8 10V7a4 4 0 0 1 8 0v3M12 14v3',
    'cloud':'M7 19a5 5 0 0 1-1-10 7 7 0 0 1 13 1 4.6 4.6 0 0 1-1 9Z',
    'trash':'M3 6h18M6 6l1 15h10l1-15M9 6V3h6v3M10 10v7m4-7v7',
    'recent':'M21 12a9 9 0 1 1-18 0 9 9 0 1 1 18 0M12 6v6l4 3',
    'disk':'M3 14l3-10h12l3 10v6H3ZM3 14h18M16 17h2',
    'usb':'M8 9V2h8v7M6 9h12v10l-3 3H9l-3-3ZM11 5v1m2-1v1',
    'back':'M21 12H3l7-7m-7 7 7 7',
    'next':'M3 12h18l-7-7m7 7-7 7',
    'up':'M12 21V3l-7 7m7-7 7 7',
    'refresh':'M20 9a8.5 8.5 0 1 0 0 7M20 3v6h-6',
    'find':'M16 10a6 6 0 1 1-12 0 6 6 0 1 1 12 0M15 15l6 6',
    'menu':'M3 6h18M3 12h13M3 18h18',
    'split':'M2 4h20v16H2ZM12 4v16',
    'icons':'M3 3h7v7H3ZM14 3h7v7h-7ZM3 14h7v7H3ZM14 14h7v7h-7Z',
    'list':'M3 5h2m4 0h12M3 12h2m4 0h12M3 19h2m4 0h12',
    'compact':'M3 5h7m4 0h7M3 12h7m4 0h7M3 19h7m4 0h7',
    'plus':'M3 12h18M12 3v18', 'minus':'M3 12h18',
    'close':'M5 5l14 14M19 5 5 19',
    'copy':'M8 8h13v13H8ZM4 16H3V3h13v1',
    'paste':'M8 5H4v16h16V5h-4M8 3h8v5H8ZM8 12h8m-8 4h6',
    'edit':'M4 16 17 3l4 4-13 13-5 1ZM14 6l4 4',
    'terminal':'M2 4h20v16H2ZM6 8l4 4-4 4m7 0h5',
    'table':'M3 4h18v16H3ZM3 10h18M3 15h18M9 4v16',
    'pdf':'M4 19Q12 12 12 3Q12 15 21 16Q10 13 4 19Z',
    'text':'M4 5h16M4 10h16M4 15h16M4 20h9',
    'folder':'M2 6V4h8l2 3h9v13H2V6ZM2 10h19',
    'info':'M21 12a9 9 0 1 1-18 0 9 9 0 1 1 18 0M12 11v6m0-10v.3',
}
places = {
    'home':'user-home', 'desktop':'user-desktop desktop', 'trash':'user-trash user-trash-full',
    'recent':'document-open-recent folder-recent recent folder-recent-documents folder-recent-folders', 'star':'favorites user-bookmarks',
    'share':'network-workgroup network-server network-wired', 'cloud':'folder-remote',
}
folders = {
    '':'folder folder-open inode-directory','desktop':'folder-desktop',
    'document':'folder-documents folder-text','download':'folder-download folder-downloads',
    'image':'folder-image folder-pictures folder-photos', 'music':'folder-music folder-sound',
    'video':'folder-video folder-videos', 'share':'folder-publicshare folder-public folder-network folder-shared',
    'template':'folder-templates', 'star':'folder-favorites folder-bookmark',
    'code':'folder-development folder-git folder-projects', 'cloud':'folder-cloud',
    'lock':'folder-locked folder-encrypted folder-private', 'plus':'folder-new',
}
actions = {
    'back':'go-previous go-back', 'next':'go-next go-forward','up':'go-up',
    'home':'go-home','refresh':'view-refresh reload','menu':'application-menu open-menu',
    'find':'edit-find search system-search','split':'view-split-left-right view-split-left-right-symbolic view-split',
    'icons':'view-list-icons view-grid','list':'view-list-details view-list-tree view-list-text',
    'compact':'view-list-compact','plus':'list-add zoom-in tab-new','minus':'list-remove zoom-out',
    'close':'window-close tab-close edit-clear','copy':'edit-copy','paste':'edit-paste',
    'edit':'edit-rename document-edit','trash':'edit-delete user-trash-full-symbolic',
    'terminal':'utilities-terminal','image':'view-preview','info':'document-properties dialog-information',
    'document':'document-new','folder':'document-open',
}
files = {
    'text':'text-plain text-x-generic text-markdown text-x-markdown',
    'document':'application-msword application-vnd.oasis.opendocument.text application-vnd.openxmlformats-officedocument.wordprocessingml.document',
    'pdf':'application-pdf','image':'image-x-generic image-jpeg image-png image-webp image-svg+xml image-gif',
    'music':'audio-x-generic audio-mpeg audio-flac audio-ogg','video':'video-x-generic video-mp4 video-x-matroska',
    'archive':'application-zip application-x-tar application-x-compressed-tar application-gzip application-x-7z-compressed application-x-archive',
    'code':'text-x-python text-html text-css application-json application-javascript text-x-script application-x-shellscript',
    'table':'text-csv application-vnd.oasis.opendocument.spreadsheet application-vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    'terminal':'application-x-executable',
}
devices = {'disk':'drive-harddisk drive-harddisk-root drive-harddisk-solidstate drive-removable-media',
           'usb':'drive-removable-media-usb media-flash media-removable', 'desktop':'computer video-display'}

def render(kind, key, light):
    edge, ink, base = ('#95651f','#563809','#f9f3e7') if light else ('#54d9f1','#c4f6ff','#0d3043')
    body = ''
    transform = ''
    if kind == 'folder':
        body = f'''<path fill="{base}" d="M2 20V5l1-1h7l2 2h8l2 2v11l-1 1Z"/>
<path d="M2 10l2-2h16M5 17h2m-2-2h1"/>
<path fill="{edge}" stroke="none" d="M12 6h8l2 2H10Z" opacity=".45"/>'''
        transform = 'translate(9.5 8.8) scale(.44)'
    elif kind == 'file':
        body = f'<path fill="{base}" d="M4 2h11l5 5v15H4ZM15 2v5h5"/>'
        transform = 'translate(6 8) scale(.5)'
    if key:
        attrs = f'transform="{transform}" stroke="{ink}" stroke-width="2.5"' if transform else 'stroke-width="1.65"'
        body += f'<path {attrs} d="{paths[key]}"/>'
    return f'''<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24"
 fill="none" stroke="{edge}" stroke-width="1.15" stroke-linejoin="round" stroke-linecap="round">
{body}
</svg>'''

def install(light):
    mode = 'Light' if light else 'Dark'
    theme = ROOT / ('GlassTech'+mode)
    fallback = 'breeze' if light else 'breeze-dark'
    sections = {}
    for context,kind,aliases in [('Places','line',places),('Places','folder',folders),
                                 ('Actions','line',actions),('Devices','line',devices),('MimeTypes','file',files)]:
        folder = 'scalable/'+context.lower()
        directory = theme/folder
        directory.mkdir(exist_ok=True,parents=True)
        sections[folder] = f'[{folder}]\nSize=24\nType=Scalable\nMinSize=12\nMaxSize=512\nContext={context}\n'
        for key,names in aliases.items():
            svg = render(kind,key,light)
            for name in names.split():
                (directory/(name+'.svg')).write_text(svg)
                if not name.endswith('-symbolic') and context!='MimeTypes':
                    (directory/(name+'-symbolic.svg')).write_text(svg)
    # Keep the file manager recognizable at taskbar and title-bar sizes.
    app = theme/'scalable/apps'
    app.mkdir(exist_ok=True)
    sections['scalable/apps'] = '[scalable/apps]\nSize=32\nType=Scalable\nMinSize=12\nMaxSize=512\nContext=Applications\n'
    for name in ('org.kde.dolphin', 'system-file-manager', 'dolphin'):
        (app/(name+'.svg')).write_text(render('folder','icons',light))
    index = f'[Icon Theme]\nName=GlassTech {mode}\nInherits={fallback},hicolor\nDirectories={",".join(sections)}\n'
    (theme/'index.theme').write_text(index+'\n'+'\n'.join(sections.values()))

if __name__ == '__main__':
    install(False)
    install(True)
