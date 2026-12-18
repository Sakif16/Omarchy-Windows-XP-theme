#!/bin/bash
# Rebuilds plugin/lunaxp.taskbar/assets and explorer/assets from resources/.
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
EXPLORER_OUT=$ROOT/explorer/assets

command -v rsvg-convert >/dev/null || { echo "rsvg-convert is missing (pacman -S librsvg)" >&2; exit 1; }
command -v magick >/dev/null || { echo "magick is missing (pacman -S imagemagick)" >&2; exit 1; }

# Icons only the Explorer uses: they go to explorer/assets, not the taskbar.
# Add an icon here when only the Explorer needs it.
EXPLORER_ONLY=" accessories-text-editor application-certificate arrow-down arrow-up-green
  bullet bullet-white check check-white collapse collapse-hover combo dialog-error
  dialog-warning document-properties drive-harddisk drive-optical drive-removable-media
  edit-copy edit-cut edit-delete edit-find edit-paste edit-select-all edit-undo expand
  expand-hover folder-new folder-saved-search font-x-generic go go-jump go-previous go-up
  image-missing media-flash media-floppy media-optical nav-back nav-back-disabled
  nav-forward nav-forward-disabled network-server package-x-generic system-file-manager
  system-installer system-software-update text-html text-x-generic-template text-x-script
  user-trash user-trash-full utilities-system-monitor video-x-generic view-refresh views
  x-office-address-book x-office-calendar x-office-drawing x-office-presentation
  x-office-spreadsheet "
EXPLORER_ONLY=$(echo $EXPLORER_ONLY)  # one space between names
explorer_only() { [[ " $EXPLORER_ONLY " == *" $(basename "$1" .svg) "* ]]; }

rm -rf "$OUT"
mkdir -p "$OUT/tango"

# Tango icons, flattened: assets/tango/<name>.svg
find "$SRC/tango" -name '*.svg' -print0 | while IFS= read -r -d '' svg; do
  explorer_only "$svg" || cp "$svg" "$OUT/tango/$(basename "$svg")"
done

# This project's own icons.
for svg in "$SRC"/svg/*.svg; do
  explorer_only "$svg" || cp "$svg" "$OUT/"
done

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

# ------------------------------------------------------------- explorer
# The Explorer window uses the same icons, plus a few of its own.
rm -rf "$EXPLORER_OUT"
mkdir -p "$EXPLORER_OUT"
mkdir -p "$EXPLORER_OUT/tango"
find "$SRC/tango" -name '*.svg' -print0 | while IFS= read -r -d '' svg; do
  cp "$svg" "$EXPLORER_OUT/tango/$(basename "$svg")"
done
cp "$SRC"/svg/*.svg "$EXPLORER_OUT/"
cp "$OUT"/folder.png "$OUT"/my-documents.png "$OUT"/my-pictures.png "$OUT"/my-music.png "$EXPLORER_OUT/"
compose_folder my-videos "$SRC/tango/mimetypes/video-x-generic.svg" 58 36 36
mv "$OUT/my-videos.png" "$EXPLORER_OUT/"

# The menu bar's logo box is white, so the mark goes dark blue there.
sed 's/fill="#ffffff"/fill="#1C3F94"/' "$SRC/svg/omarchy-mark.svg" > "$EXPLORER_OUT/omarchy-mark-dark.svg"

# Toolbar "Up": a folder with a green arrow rising from it.
rsvg-convert -w 50 -h 50 "$SRC/svg/arrow-up-green.svg" -o "$TMP/up-arrow.png"
magick "$TMP/folder.png" "$TMP/up-arrow.png" -geometry +44+2 -composite "$EXPLORER_OUT/folder-up.png"

# The Explorer's own icon: a folder with a magnifying glass.
rsvg-convert -w 64 -h 64 "$SRC/tango/actions/system-search.svg" -o "$TMP/lens.png"
magick "$TMP/folder.png" "$TMP/lens.png" -geometry +32+30 -composite -resize 128x128 "$EXPLORER_OUT/explorer.png"

echo "assets rebuilt in $OUT and $EXPLORER_OUT"
