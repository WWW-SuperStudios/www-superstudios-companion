#!/bin/sh
set -eu
artwork=$(mktemp -d .build/artwork.XXXXXXXX)
"$1" --artwork "$artwork"
iconutil -c icns "$artwork/Companion.iconset" -o "$2"
printf 'Offscreen artwork in %s\n' "$artwork"
