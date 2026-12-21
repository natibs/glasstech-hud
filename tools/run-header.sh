#!/usr/bin/env bash
# GlassTech HUD desktop for KDE Plasma 6 — self-extracting installer.
#   bash glasstech-setup.run              open the setup wizard
#   bash glasstech-setup.run --yes        install with default choices, no questions
#   bash glasstech-setup.run --uninstall  remove GlassTech, restore your previous desktop
#   bash glasstech-setup.run --extract D  just unpack the package into folder D
set -eu
LINE=$(awk '/^__GLASSTECH_PAYLOAD__$/ { print NR + 1; exit }' "$0")
if [ "${1:-}" = "--extract" ]; then mkdir -p "${2:-glasstech-package}"; tail -n +"$LINE" "$0" | tar xz -C "${2:-glasstech-package}"; echo "Unpacked to ${2:-glasstech-package}/glasstech"; exit 0; fi
W=$(mktemp -d /tmp/glasstech-setup.XXXXXX)
tail -n +"$LINE" "$0" | tar xz -C "$W"
rc=0; bash "$W/glasstech/setup/wizard.sh" "$@" || rc=$?
rm -rf "$W"
exit $rc
__GLASSTECH_PAYLOAD__
