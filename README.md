# GlassTech — a Raylight-style HUD desktop for KDE Plasma 6

Choose the original navy and cyan Dark mode or marble and gold Light mode. Both include an animated
blueprint wallpaper, a floating HUD taskbar, live HUD widgets, a light-trace window animation, a glass
window frame with corner brackets and a minimal search launcher. One self-installing wizard sets it all up.

![GlassTech desktop](docs/desktop.jpg)

▶ **[Watch the 1-minute demo](docs/demo.mp4)**

| Windows with the GlassTech frame | Launcher: search, settings, power |
|---|---|
| ![Window frame](docs/window.jpg) | ![Launcher](docs/launcher.jpg) |

## Dolphin and icons in 1.5

GlassTech adds cyan and gold icons for folders, files and common actions across KDE.
Other icons come from Breeze. Dolphin uses a compact grid, two-line labels and matching
Places and toolbar sizes. Clear the Dolphin option in setup or run `bash install.sh --keep-dolphin`
to keep your view preferences. Uninstall restores settings you have not changed since setup.
Reopen applications if they cache the old icons.

In 1.5.1, desktop icons stay above GlassTech widgets and respond to clicks even where they
overlap. Empty areas still reach the widgets. The launcher power menu adds **Log off**.

## Appearance

Open **GlassTech Appearance** after setup, or run `~/.local/bin/glasstech-mode light` or
`~/.local/bin/glasstech-mode dark`. The graphical installer offers a live preview.
In **System Settings → Quick Settings**, choose **GlassTech Light**, **GlassTech Dark** or
**Automatic** on supported Plasma versions. Automatic uses Plasma's day/night schedule
and idle preferences. Both packages also appear under **Global Theme**. They contain
appearance defaults only, so switching does not reset the panel or desktop layout.

Selecting either GlassTech variant in **Colors** or **Plasma Style** also switches the
desktop. While a GlassTech global theme is active, BreezeLight and BreezeDark color
schemes select the corresponding variant. To disable synchronization, run
`systemctl --user disable --now glasstech-mode.path glasstech-style.path`.
Light uses Breeze with the GlassTech palette and Dark uses Kvantum. Apps with their own
themes may ignore system colors. Boot and system login artwork stay dark.

The Light wallpaper uses [JPL approximate planetary elements](https://ssd.jpl.nasa.gov/planets/approx_pos.html)
to estimate heliocentric longitudes locally once per minute. Orbits are projected onto a plane,
with fixed eccentricities and perihelia, stylized distances and sizes, and decorative moving lights.
The eight planets follow the actual date. No location or network service is needed.
The HUD rearranges itself on each desktop during startup, rotation, resizing and scale changes.
Leave space for the widgets when adding other applets. Very small logical screens may not
fit all five widgets. The layout targets Plasma 6 desktop containments.

## Features

- **Light-trace window animation** — a spark flies from the pointer to the new window, corner brackets flash,
  a beam runs around the outline and a scan line materialises the window; closing plays it in reverse.
- **Window frame** (Aurorae) — cyan outline, corner brackets, glow and line-style buttons.
- **Launcher** — bare search field with live, animated results, a settings button and a power menu
  (restart, shut down, hibernate). It stretches to the taskbar's width.
- **HUD widgets** — clock ring, CPU/RAM/GPU gauges, weather card (Open-Meteo, no account),
  live network traffic and a view-only calendar agenda (Google sign-in or any iCal link).
- **Animated wallpaper**, glass taskbar and pop-ups, Kvantum app style, colour scheme,
  plus an optional login screen and boot animation.
- **Setup wizard** — detects the distro, installs missing packages, offers only the parts that work on
  your system, backs up your current desktop and can restore it later.

## Install

Download `glasstech-setup-<version>.run` from [Releases](../../releases), then, inside a KDE Plasma 6 session:

    bash glasstech-setup-1.5.1.run

On software renderers such as llvmpipe, setup freezes the wallpaper on its first frame
and skips transitions on the clock, gauges and network bars. Live data still updates.
On VirGL, setup keeps the globe moving at four frames per second and skips those
widget transitions. Window effects keep their normal timing.
To override detection, prefix the install command with `GLASSTECH_REDUCED_MOTION=1`
for reduced motion or `GLASSTECH_REDUCED_MOTION=0` for full motion. Run setup again
after changing the graphics backend. For VM acceleration, the host must provide
a 3D-capable virtual GPU such as VirGL. Setup leaves host settings unchanged.

From a clone you can run the wizard directly with `bash setup/wizard.sh`, or build the installer yourself:

    bash tools/make-installer.sh        # writes dist/glasstech-setup-<version>.run

Wizard options:

    bash glasstech-setup-1.5.1.run --yes         install with the default parts, no questions
    bash glasstech-setup-1.5.1.run --uninstall   remove GlassTech and restore your previous desktop
    bash glasstech-setup-1.5.1.run --extract D   just unpack the package into folder D

Afterwards "GlassTech Setup" in the app menu changes parts, updates or removes everything.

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

## Install by hand (from a clone or the unpacked folder)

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
- widgets/org.glasstech.agenda + bin/glasstech-gcal   view-only calendar agenda (see below)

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

## Calendar in the Agenda widget (view only)

The widget never changes your calendar. Pick one of two ways, in the setup wizard or from the widget itself:

- **Sign in with Google** — click *Connect Google Calendar*, approve in the browser, done. GlassTech asks for exactly
  one permission, `calendar.readonly`. Sign-in runs directly between your computer and Google; nothing passes
  through any GlassTech server (there is none). The sign-in key is kept in your KDE wallet.
- **Paste a calendar link** — no sign-in at all, and it works with Google, Outlook/Microsoft 365, Apple iCloud,
  Nextcloud and anything else that publishes an iCal (`.ics`) address. The link is kept in your KDE wallet.
  - Google: Calendar → Settings → your calendar → *Integrate calendar* → *Secret address in iCal format*
  - Outlook: Settings → Calendar → *Shared calendars* → *Publish a calendar* → ICS link

Switch or disconnect: right-click the widget → *Disconnect calendar*. From a terminal:

    glasstech-gcal status        # what is connected
    glasstech-gcal disconnect    # revoke Google access and delete the stored key and link

If your computer logs in automatically, the KDE wallet stays locked and the calendar looks disconnected after every
restart. To keep only the calendar sign-in in a private file instead (readable by your user, not encrypted), unlock the
wallet once and run `glasstech-gcal storage file`. `glasstech-gcal storage wallet` moves it back.

Privacy policy: [docs/privacy.md](docs/privacy.md).

<details><summary>Advanced: use your own Google OAuth client</summary>

Builds from a plain clone don't include the built-in Google client, so they offer the calendar link only. To use
Google sign-in there (or to use your own quota), create a client in Google Cloud: enable the Google Calendar API,
set up the consent screen (scope `.../auth/calendar.readonly`), create an OAuth client of type *Desktop app*,
download the JSON, then run `glasstech-gcal import-client ~/Downloads/client_secret_XXXX.json`.

To build a release that includes a client, put the JSON at `tools/gcal-client.json` (gitignored) and run
`bash tools/make-installer.sh`.
</details>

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


## License

[MIT](LICENSE) © 2026 Netanel Ben-Shalom, except the Kvantum style in `kvantum/GlassTech`, which is based on
KvFlat from [Kvantum](https://github.com/tsujan/Kvantum) and stays under GPL-3.0 — see [THIRD-PARTY.md](THIRD-PARTY.md).
