#!/usr/bin/env bash
# GlassTech: describe this system so the wizard/installer only offer what can work here.
# Source it (defines functions + GT_* variables) or run it (prints KEY=VALUE lines).

gt_qml_dir() {
  local d
  for d in "$(qtpaths6 --query QT_INSTALL_QML 2>/dev/null)" /usr/lib64/qt6/qml /usr/lib/qt6/qml \
           /usr/lib/x86_64-linux-gnu/qt6/qml /usr/lib/aarch64-linux-gnu/qt6/qml /run/current-system/sw/lib/qt-6/qml; do
    [ -n "$d" ] && [ -d "$d/org/kde" ] && { echo "$d"; return; }
  done
}
gt_plugin_dir() {
  local d
  for d in "$(qtpaths6 --query QT_INSTALL_PLUGINS 2>/dev/null)" /usr/lib64/qt6/plugins /usr/lib/qt6/plugins \
           /usr/lib/x86_64-linux-gnu/qt6/plugins /usr/lib/aarch64-linux-gnu/qt6/plugins; do
    [ -n "$d" ] && [ -d "$d" ] && { echo "$d"; return; }
  done
}
# GT_FAKE_MISSING="milou ksysguard plasma5support aurorae" pretends those are absent (for testing the fallbacks)
gt_fake() { [[ " ${GT_FAKE_MISSING:-} " == *" $1 "* ]]; }
gt_has_qml() {                                       # e.g. gt_has_qml org/kde/milou
  case "$1" in */milou) gt_fake milou && return 1 ;; */ksysguard/*) gt_fake ksysguard && return 1 ;; */plasma5support) gt_fake plasma5support && return 1 ;; esac
  [ -d "$(gt_qml_dir)/$1" ]
}
gt_has_aurorae() { gt_fake aurorae && return 1; ls "$(gt_plugin_dir)"/org.kde.kdecoration*/org.kde.kwin.aurorae*.so >/dev/null 2>&1; }
gt_ver_ge() { [ "$(printf '%s\n%s\n' "$2" "$1" | sort -V | head -1)" = "$2" ]; }   # gt_ver_ge 6.8.3 6.4

gt_detect() {
  if [ -r /etc/os-release ]; then . /etc/os-release; fi
  GT_DISTRO="${PRETTY_NAME:-${NAME:-Linux}}"
  GT_PLASMA=$(plasmashell --version 2>/dev/null | grep -oE '[0-9]+(\.[0-9]+)+' | head -1 || true)
  GT_KWIN=$( { kwin_wayland --version || kwin_x11 --version; } 2>/dev/null | grep -oE '[0-9]+(\.[0-9]+)+' | head -1 || true)
  GT_SESSION="${XDG_SESSION_TYPE:-unknown}"

  # package manager
  if command -v dnf >/dev/null; then GT_PKG=dnf; elif command -v apt-get >/dev/null; then GT_PKG=apt
  elif command -v pacman >/dev/null; then GT_PKG=pacman; elif command -v zypper >/dev/null; then GT_PKG=zypper; else GT_PKG=none; fi

  # immutable / image-based systems: /usr is read-only, packages come from images
  GT_IMMUTABLE=no; GT_IMMUTABLE_KIND=""
  if [ -e /run/ostree-booted ]; then GT_IMMUTABLE=yes; GT_IMMUTABLE_KIND="ostree (e.g. Kinoite, Bazzite, Aurora)"
  elif [ -e /etc/NIXOS ]; then GT_IMMUTABLE=yes; GT_IMMUTABLE_KIND="NixOS"
  elif [ "${ID:-}" = steamos ]; then GT_IMMUTABLE=yes; GT_IMMUTABLE_KIND="SteamOS"
  elif command -v transactional-update >/dev/null; then GT_IMMUTABLE=yes; GT_IMMUTABLE_KIND="transactional (openSUSE Aeon/Kalpa)"
  elif findmnt -no OPTIONS /usr 2>/dev/null | tr ',' '\n' | grep -qx ro; then GT_IMMUTABLE=yes; GT_IMMUTABLE_KIND="read-only /usr"; fi
  if [ "$GT_IMMUTABLE" = yes ]; then GT_CAN_INSTALL=no; else [ "$GT_PKG" = none ] && GT_CAN_INSTALL=no || GT_CAN_INSTALL=yes; fi

  # display manager actually in use
  GT_DM=""
  [ -L /etc/systemd/system/display-manager.service ] && GT_DM=$(basename "$(readlink -f /etc/systemd/system/display-manager.service)" .service)
  [ -z "$GT_DM" ] && for d in plasmalogin sddm gdm lightdm; do systemctl is-enabled "$d.service" >/dev/null 2>&1 && { GT_DM=$d; break; }; done
  GT_DM=${GT_DM:-unknown}

  # boot splash: Plymouth installed AND enabled on the kernel command line
  GT_SPLASH=no
  if command -v plymouth-set-default-theme >/dev/null && grep -qwE 'splash|rhgb' /proc/cmdline 2>/dev/null; then GT_SPLASH=yes; fi

  # what each option needs
  GT_OK_FRAME=yes; GT_WHY_FRAME=""
  if ! gt_has_aurorae && [ "$GT_CAN_INSTALL" = no ]; then GT_OK_FRAME=no; GT_WHY_FRAME="the Aurorae decoration engine isn't installed and can't be added automatically here"; fi
  GT_OK_TRACE=yes; GT_WHY_TRACE=""
  GT_OK_GLASS=yes; GT_WHY_GLASS=""
  if [ "$GT_CAN_INSTALL" = no ]; then GT_OK_GLASS=no; GT_WHY_GLASS="it compiles a KWin plugin, which needs a writable system and a package manager"; fi
  GT_OK_LOGIN=no; GT_OK_BOOT=no
  [ "$GT_DM" = plasmalogin ] && [ "$GT_IMMUTABLE" = no ] && GT_OK_LOGIN=yes
  [ "$GT_SPLASH" = yes ] && [ "$GT_IMMUTABLE" = no ] && GT_OK_BOOT=yes
  GT_OK_SYSTEM=no; GT_WHY_SYSTEM=""
  if [ "$GT_OK_LOGIN" = yes ] || [ "$GT_OK_BOOT" = yes ]; then GT_OK_SYSTEM=yes; fi
  if [ "$GT_IMMUTABLE" = yes ]; then GT_WHY_SYSTEM="system folders are read-only on this system"
  else
    [ "$GT_OK_LOGIN" = no ] && GT_WHY_SYSTEM="login screen: only Plasma Login Manager is supported (this system uses ${GT_DM})"
    [ "$GT_OK_BOOT" = no ] && GT_WHY_SYSTEM="${GT_WHY_SYSTEM:+$GT_WHY_SYSTEM; }boot animation: no Plymouth boot splash is enabled"
  fi
}

gt_detect
if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  for v in DISTRO PLASMA KWIN SESSION PKG IMMUTABLE IMMUTABLE_KIND CAN_INSTALL DM SPLASH OK_FRAME OK_TRACE OK_GLASS OK_LOGIN OK_BOOT OK_SYSTEM WHY_FRAME WHY_GLASS WHY_SYSTEM; do
    n="GT_$v"; printf '%s=%s\n' "$v" "${!n}"; done
  printf 'QML=%s\nMILOU=%s\nKSYSGUARD=%s\nP5SUPPORT=%s\nAURORAE=%s\n' "$(gt_qml_dir)" \
    "$(gt_has_qml org/kde/milou && echo yes || echo no)" "$(gt_has_qml org/kde/ksysguard/sensors && echo yes || echo no)" \
    "$(gt_has_qml org/kde/plasma/plasma5support && echo yes || echo no)" "$(gt_has_aurorae && echo yes || echo no)"
fi
