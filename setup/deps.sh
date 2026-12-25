#!/usr/bin/env bash
# GlassTech: find and install what the theme needs. Detects by files (not package names), so it
# works the same across distros; package names are only used to fetch what's missing.
# usage: deps.sh check | install      (prints "MISSING <what>" lines on check)

qml_dir() {
  local d
  for d in "$(qtpaths6 --query QT_INSTALL_QML 2>/dev/null)" /usr/lib64/qt6/qml /usr/lib/qt6/qml \
           /usr/lib/x86_64-linux-gnu/qt6/qml /usr/lib/aarch64-linux-gnu/qt6/qml; do
    [ -n "$d" ] && [ -d "$d/org/kde" ] && { echo "$d"; return; }
  done
}
plugin_dir() {
  local d
  for d in "$(qtpaths6 --query QT_INSTALL_PLUGINS 2>/dev/null)" /usr/lib64/qt6/plugins /usr/lib/qt6/plugins \
           /usr/lib/x86_64-linux-gnu/qt6/plugins /usr/lib/aarch64-linux-gnu/qt6/plugins; do
    [ -n "$d" ] && [ -d "$d" ] && { echo "$d"; return; }
  done
}

# what -> how to detect it
missing() {
  local Q P; Q=$(qml_dir); P=$(plugin_dir)
  ls "$P"/styles/libkvantum*.so >/dev/null 2>&1 || echo kvantum
  ls "$P"/org.kde.kdecoration*/org.kde.kwin.aurorae*.so >/dev/null 2>&1 || echo aurorae
  [ -d "$Q/org/kde/milou" ] || echo milou
  [ -d "$Q/org/kde/ksysguard/sensors" ] || echo ksysguard
  [ -d "$Q/org/kde/plasma/plasma5support" ] || echo plasma5support
  command -v secret-tool >/dev/null || echo libsecret
  command -v python3 >/dev/null || echo python3
  python3 -c "import PyQt6.QtWidgets" 2>/dev/null || echo pyqt
  python3 -c "import dateutil" 2>/dev/null || echo dateutil      # repeating events in calendar links
  command -v curl >/dev/null || echo curl
  command -v gdbus >/dev/null || echo gdbus
  fc-list : family 2>/dev/null | grep -qi '^Inter' || echo inter
  command -v kdialog >/dev/null || echo kdialog
}

# candidate package names, first one that exists wins.
# apt names were verified against Debian 13 and Ubuntu's latest release (apt-file, Nov 2026);
# dnf against Fedora 45; pacman and zypper against Arch and openSUSE Tumbleweed file/provides indexes.
pkgnames() {   # $1 = family, $2 = item
  case "$1:$2" in
    dnf:pyqt) echo python3-pyqt6-base ;; apt:pyqt) echo python3-pyqt6 ;;
    pacman:pyqt) echo python-pyqt6 ;; zypper:pyqt) echo python3-PyQt6 ;;
    dnf:kvantum) echo kvantum ;;
    apt:kvantum) echo "qt-style-kvantum qt6-style-kvantum" ;;
    pacman:kvantum) echo kvantum ;;
    zypper:kvantum) echo "kvantum-qt6" ;;
    dnf:aurorae) echo aurorae ;;
    apt:aurorae) echo "kwin-style-aurorae kwin-common" ;;        # Ubuntu splits it out; Debian ships it in kwin-common
    pacman:aurorae) echo aurorae ;;
    zypper:aurorae) echo "aurorae6" ;;
    dnf:milou) echo plasma-milou ;;
    apt:milou) echo "qml6-module-org-kde-milou milou" ;;
    pacman:milou) echo "milou" ;;
    zypper:milou) echo "milou6" ;;
    dnf:ksysguard) echo libksysguard ;;
    apt:ksysguard) echo qml6-module-org-kde-ksysguard ;;
    pacman:ksysguard) echo "libksysguard" ;;
    zypper:ksysguard) echo "libksysguard6-imports" ;;
    dnf:plasma5support) echo plasma5support ;;
    apt:plasma5support) echo qml6-module-org-kde-plasma-plasma5support ;;
    pacman:plasma5support) echo "plasma5support" ;;
    zypper:plasma5support) echo "plasma5support6" ;;
    dnf:libsecret) echo libsecret ;;
    apt:libsecret) echo libsecret-tools ;;
    pacman:libsecret) echo "libsecret" ;;
    zypper:libsecret) echo "secret-tool" ;;
    pacman:python3) echo python ;;
    *:python3) echo python3 ;;
    *:curl) echo curl ;;
    dnf:dateutil) echo python3-dateutil ;; apt:dateutil) echo python3-dateutil ;;
    pacman:dateutil) echo python-dateutil ;; zypper:dateutil) echo "python3-python-dateutil" ;;
    dnf:gdbus) echo glib2 ;; apt:gdbus) echo libglib2.0-bin ;;
    pacman:gdbus) echo "glib2" ;; zypper:gdbus) echo "glib2-tools" ;;
    dnf:inter) echo rsms-inter-fonts ;;
    apt:inter) echo "fonts-inter fonts-inter-variable" ;;
    pacman:inter) echo inter-font ;;
    zypper:inter) echo "inter-fonts" ;;
    dnf:kdialog) echo kdialog ;; apt:kdialog) echo kdialog ;;
    pacman:kdialog) echo "kdialog" ;; zypper:kdialog) echo "kdialog" ;;
  esac
}

family() {
  if command -v dnf >/dev/null; then echo dnf; elif command -v apt-get >/dev/null; then echo apt
  elif command -v pacman >/dev/null; then echo pacman; elif command -v zypper >/dev/null; then echo zypper; else echo none; fi
}

install_missing() {
  local fam items pk
  fam=$(family); items=$(missing)
  [ -z "$items" ] && return 0
  [ "$fam" = none ] && { echo "No supported package manager found."; return 1; }
  [ "$fam" = apt ] && sudo apt-get update -qq
  for it in $items; do    # one item at a time: a name missing on this release mustn't block the rest
    ok=0
    for pk in $(pkgnames "$fam" "$it"); do
      echo "Installing $pk"
      case $fam in
        dnf) sudo dnf install -y -q "$pk" ;;
        apt) sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "$pk" ;;
        pacman) sudo pacman -S --needed --noconfirm "$pk" ;;
        zypper) sudo zypper -n -q install "$pk" ;;
      esac >/dev/null 2>&1 && { ok=1; break; }
    done
    [ $ok = 1 ] || echo "Couldn't install a package for: $it"
  done
}

case "${1:-check}" in
  check) for m in $(missing); do echo "MISSING $m"; done ;;
  install) install_missing; for m in $(missing); do echo "MISSING $m"; done ;;
esac
