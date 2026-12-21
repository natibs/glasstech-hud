# GlassTech desktop theme (KDE Plasma 6)

Sci-fi "glass-tech" look: deep navy + cyan, glass panels and window frames, animated blueprint wallpaper,
HUD widgets, a light-trace window animation and a minimal search launcher.

## Install (recommended): the setup wizard

    bash glasstech-setup-1.1.run

Run it from inside a KDE Plasma 6 session. The wizard checks the system, installs missing packages
(Fedora, Debian/Ubuntu, Arch, openSUSE), lets you pick the parts, asks for your weather city and,
optionally, a Google Calendar client file, then installs everything with a progress bar. Your current
settings are backed up first. Afterwards "GlassTech Setup" in the app menu changes parts, updates or
removes everything (restoring the backup).

    bash glasstech-setup-1.1.run --yes         install with the default parts, no questions
    bash glasstech-setup-1.1.run --uninstall   remove GlassTech and restore your previous desktop
    bash glasstech-setup-1.1.run --extract D   just unpack the package into folder D

## Compatibility

Needs **KDE Plasma 6** (GNOME, XFCE, Cinnamon etc. and Plasma 5 are not supported; the wizard says so).
The wizard checks the system first and only offers what can work there:

| | Fedora 45 | Debian 13 | Ubuntu / Kubuntu (current) | Arch | openSUSE Tumbleweed | Image-based (Kinoite, Bazzite, SteamOS, NixOS…) |
|---|---|---|---|---|---|---|
| Theme, wallpaper, taskbar, launcher, widgets | ✓ tested | ✓ | ✓ | ✓ | ✓ | ✓ if the needed KDE modules are present |
| Window frame | ✓ tested | ✓ | ✓ | ✓ | ✓ | only if Aurorae is present |
| Light-trace animation | ✓ tested | self-checked* | self-checked* | ✓ | ✓ | self-checked* |
| Frosted windows (plugin build) | ✓ tested | ✓ | ✓ | ✓ | ✓ | – (read-only system) |
| Login screen | ✓ (Plasma Login Manager) | – (SDDM) | – (SDDM) | if Plasma Login Manager is used | – (SDDM) | – |
| Boot animation | ✓ | ✓ if the Plymouth splash is on | – (Ubuntu manages themes differently) | ✓ if the splash is on | ✓ if the splash is on | – |

Package names for automatic installs were checked against each distro's own package index (Nov 2026).
Only Fedora 45 was installed and tested end to end.
\* Built for KWin 6.8; on older Plasma 6 releases the installer checks the effect actually loaded and
otherwise keeps the standard window animation.
If an optional KDE module is missing and can't be installed, the installer falls back instead of failing:
standard launcher instead of the GlassTech one, gauges/network/agenda widgets left out, default fonts.

## Install by hand (from the unpacked folder)

    bash install.sh [--glass-windows] [--keep-panel] [--no-widgets] [--no-trace] [--no-frame] [--system]
    bash uninstall.sh            restores the settings saved by the first install

Contents
- colors/GlassTech.colors                 color scheme (translucent title bars)
- wallpaper/org.glasstech.animated        animated wallpaper plugin (slow globe spin, light sweep)
- wallpaper/GlassTech                     still version of the wallpaper
- kvantum/GlassTech                       app style: translucent navy glass (based on KvFlat by Tsu Jan)
- plasma/desktoptheme/glasstech           taskbar / pop-up glass style with cyan edge, glowing task indicators
- system/plymouth/glasstech                boot animation (Plymouth two-step, 3 s seamless loop)
- addons/system.sh                         login screen (Plasma Login Manager) + boot animation installer
- layout/hud-panel.js                      floating centered HUD taskbar layout
- icons/glasstech-launcher.svg             ring launcher icon
- widgets/org.glasstech.*                  HUD widgets: clock ring, CPU/RAM/GPU gauges, weather card, network traffic,
                                           agenda, and the launcher (search + settings + power)
- aurorae/GlassTech                        window frame (cyan outline, corner brackets, glow, line buttons)
- kwin/glasstech_trace + glasstech_launchspark   light-trace window open/close animation + flying spark
- setup/                                   setup wizard + dependency installer
  (weather: Open-Meteo, no account; set your city in the card's settings)
- widgets/org.glasstech.agenda + bin/glasstech-gcal   view-only Google Calendar agenda (see below)

Optional: frosted (see-through, blurred) app windows
  bash install.sh --glass-windows
Compiles the Better Blur DX KWin plugin against your installed KWin (needs sudo, a few minutes), switches it in
for the stock blur, and sets windows to 90% opacity (82% when inactive). Browsers, video players and games stay opaque.
After a Plasma update a login notification may ask you to re-run this command.
Turn off only the frosted windows: bash uninstall.sh --glass-windows-only

Troubleshooting
- A black rectangle in the middle of the screen (Plasma 6.8.3, seen in VMware): that's the system helper
  "xwaylandvideobridge", not the theme. It's only needed to screen-share old X11 apps. To hide it:
    cp /etc/xdg/autostart/org.kde.xwaylandvideobridge.desktop ~/.config/autostart/ && echo Hidden=true >> ~/.config/autostart/org.kde.xwaylandvideobridge.desktop && pkill -x xwaylandvideobr
- Frosted windows disappeared after an update: re-run  bash install.sh --glass-windows
- Window see-through amount: edit opacityactive / opacityinactive in ~/.config/kwinrulesrc (group glasstech-glass)

Google Calendar agenda (view only)
----------------------------------
The agenda widget only ever asks Google for ONE permission: calendar.readonly
("See and download any calendar you can access"). It can't create, change or delete anything.
The sign-in key is stored in KDE's wallet (Secret Service). Nothing connects until you click
"Connect Google Calendar" in the widget.

One-time setup (about 5 minutes, free) - you need your own Google "OAuth client":
 1. Open https://console.cloud.google.com/ and create a project (any name, e.g. "GlassTech").
 2. APIs & Services > Library > search "Google Calendar API" > Enable.
 3. Google Auth Platform (OAuth consent screen) > Get started:
      app name "GlassTech", your email as support + developer contact, Audience: External.
    Data access > Add scope: .../auth/calendar.readonly  (optional, but documents what you ask for).
    Audience > Test users > add your own Google address.
    Optional: Audience > "Publish app". In "Testing" mode Google expires the sign-in after 7 days,
    so you'd have to click Connect again weekly. Publishing a personal app is allowed without review;
    Google will show an "unverified app" notice on the consent page - that's expected, it's your own app.
 4. Clients > Create client > Application type "Desktop app" > Create > Download JSON.
 5. Import it:   glasstech-gcal import-client ~/Downloads/client_secret_XXXX.json
 6. Click "Connect Google Calendar" in the widget, approve in the browser. Done.
Disconnect any time:  glasstech-gcal disconnect   (revokes access at Google and deletes the key)
The widget shows calendars that are ticked in Google Calendar's sidebar, for the next 7 days.

## Light-trace window animation

Windows open with a light trace from the concept: a spark flies from the pointer to the window's corner, corner brackets flash, a beam runs around the
outline, and a scan line materialises the window (it shows as a faint hologram, then turns solid).
Closing plays it in reverse, faster. It is a KWin effect (`kwin/glasstech_trace`) that replaces the
stock open/close animation; you can switch back in System Settings > Window Management > Desktop Effects,
or install with `--no-trace`.

Tuning (milliseconds), then toggle the effect off/on or log out and in:

    kwriteconfig6 --file kwinrc --group Effect-glasstech_trace --key Duration 1100
    kwriteconfig6 --file kwinrc --group Script-glasstech_launchspark --key Duration 1100   # keep equal to the line above
    kwriteconfig6 --file kwinrc --group Effect-glasstech_trace --key CloseDuration 480
