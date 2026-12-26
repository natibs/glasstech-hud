#!/usr/bin/env bash
# Save individual keys so restoring appearance never rolls back tabs or locations.
set -eu
state="$HOME/.local/share/glasstech/dolphin-previous"
action=${1:-install}
if [ "$action" = install ]; then
    mkdir -p "$state"
elif [ ! -d "$state" ]; then
    exit 0
fi

preference() {
    local group=$1 key=$2 value=$3 old file="$state/$1-$2"
    old=$(kreadconfig6 --file dolphinrc --group "$group" --key "$key")
    if [ "$action" = install ]; then
        if [ ! -f "$file" ]; then
            printf '%s' "$old" > "$file"
        fi
    else
        [ -f "$file" ] && [ "$old" = "$value" ] || return 0
        value=$(cat "$file")
    fi
    kwriteconfig6 --notify --file dolphinrc --group "$group" --key "$key" "${value:---delete}"
}

preference IconsMode IconSize 64
preference IconsMode PreviewSize 80
preference IconsMode TextWidthIndex 0
preference IconsMode MaximumTextLines 2
preference IconsMode CompactSpacing true
preference General ShowStatusBar 1
preference General ShowZoomSlider true
preference PlacesPanel IconSize 22
preference 'Toolbar mainToolBar' IconSize 22
if [ "$action" = restore ]; then rm -rf "$state"; fi
