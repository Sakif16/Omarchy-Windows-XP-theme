#!/bin/bash
# Rebuilds plugin/lunaxp.taskbar/assets from resources/.
#
#   resources/tango/  public-domain Tango icons (see resources/tango/COPYING)
#   resources/svg/    this project's own icons (MIT)
#
# Needs rsvg-convert (librsvg) and magick (ImageMagick). The generated assets
# are committed, so installing the theme never needs this script.
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
SRC=$ROOT/resources
OUT=$ROOT/plugin/lunaxp.taskbar/assets

command -v rsvg-convert >/dev/null || { echo "rsvg-convert is missing (pacman -S librsvg)" >&2; exit 1; }
command -v magick >/dev/null || { echo "magick is missing (pacman -S imagemagick)" >&2; exit 1; }

rm -rf "$OUT"
mkdir -p "$OUT/tango"

# Tango icons, flattened: assets/tango/<name>.svg
find "$SRC/tango" -name '*.svg' -print0 | while IFS= read -r -d '' svg; do
  cp "$svg" "$OUT/tango/$(basename "$svg")"
done

# This project's own icons.
cp "$SRC"/svg/*.svg "$OUT/"

# "My ..." folders: the Tango folder with what it holds in front, as Luna drew
# them. Rendered at 96 px, shown at 24 (and crisp at up to 4x scale).
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
rsvg-convert -w 96 -h 96 "$SRC/tango/places/folder.svg" -o "$TMP/folder-blue.png"
# Luna folders are manila: the Tango folder's shading, retinted yellow.
magick "$TMP/folder-blue.png" -alpha off -colorspace gray -sigmoidal-contrast 2x50% \
  +level-colors '#a86f00','#fff0a6' "$TMP/tint.png"
magick "$TMP/folder-blue.png" -alpha extract "$TMP/mask.png"
magick "$TMP/tint.png" "$TMP/mask.png" -alpha off -compose copyopacity -composite "$TMP/folder.png"
cp "$TMP/folder.png" "$OUT/folder.png"

compose_folder() { # output emblem-svg size x y
  rsvg-convert -w "$3" -h "$3" "$2" -o "$TMP/emblem.png"
  magick "$TMP/folder.png" "$TMP/emblem.png" -geometry "+$4+$5" -composite "$OUT/$1.png"
}
compose_folder my-documents "$SRC/tango/mimetypes/x-office-document.svg" 58 36 34
compose_folder my-pictures "$SRC/tango/mimetypes/image-x-generic.svg" 58 36 36
compose_folder my-music "$SRC/tango/mimetypes/audio-x-generic.svg" 58 36 36
compose_folder my-recent "$SRC/tango/emblems/emblem-favorite.svg" 52 42 40

# Start-button emblem, white, with the soft dark edge the button text has.
rsvg-convert -w 64 -h 64 "$SRC/svg/omarchy-mark.svg" -o "$TMP/mark.png"
magick "$TMP/mark.png" \( +clone -background '#0b3d0b' -shadow 70x2+2+2 \) +swap -background none -layers merge +repage \
  -gravity center -extent 72x72 "$OUT/start-logo.png"

# Default user picture: a square of the first wallpaper's sky and hill.
magick "$ROOT/resources/wallpapers/1-xp-reloaded.jpg" -gravity center -crop 1100x1100+0-40 +repage \
  -resize 96x96 -quality 92 "$OUT/user.jpg"

echo "assets rebuilt in $OUT"
