#!/bin/bash
# Installs the Luna XP theme for Omarchy. Needs no root.
#
#   ./install.sh                 install everything and switch to the theme
#   ./install.sh --no-apply      install, but keep the current theme
#   ./install.sh --no-fonts      skip the Tahoma / Trebuchet MS download
#   ./install.sh --system-fonts  install the fonts as AUR packages instead
#                                (ttf-tahoma, ttf-ms-fonts; asks for sudo)
#
# Safe to run again: it updates an existing install in place.
set -euo pipefail

SRC=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
THEME_NAME="luna-xp"
THEME_DIR="$HOME/.config/omarchy/themes/$THEME_NAME"
PLUGIN_ID="lunaxp.taskbar"
PLUGIN_DIR="$HOME/.config/omarchy/plugins/$PLUGIN_ID"
HOOK="$HOME/.config/omarchy/hooks/theme-set.d/50-luna-xp"
HELPER="$HOME/.local/bin/omarchy-luna-xp"
CONFIG_DIR="$HOME/.config/omarchy/luna-xp"
STATE_DIR="$HOME/.local/state/lunaxp"
FONT_DIR="$HOME/.local/share/fonts/luna-xp"
EXPLORER_DIR="$HOME/.local/share/omarchy-luna-xp/explorer"
EXPLORER_BIN="$HOME/.local/bin/omarchy-luna-xp-explorer"
EXPLORER_DESKTOP="$HOME/.local/share/applications/lunaxp-explorer.desktop"
EXPLORER_ICON="$HOME/.local/share/icons/hicolor/128x128/apps/lunaxp-explorer.png"

APPLY=1
FONTS=user
FONTS_ADDED=0
for arg in "$@"; do
  case $arg in
    --no-apply) APPLY=0 ;;
    --no-fonts) FONTS=none ;;
    --system-fonts) FONTS=system ;;
    -h | --help) sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "Unknown option: $arg" >&2; exit 1 ;;
  esac
done

say() { printf '\e[1;34m::\e[0m %s\n' "$*"; }
warn() { printf '\e[1;33m!!\e[0m %s\n' "$*" >&2; }
die() { printf '\e[1;31mxx\e[0m %s\n' "$*" >&2; exit 1; }

# ------------------------------------------------------------ requirements
command -v omarchy >/dev/null || die "Omarchy was not found. This theme is for Omarchy (https://omarchy.org)."
command -v omarchy-shell >/dev/null || die "omarchy-shell was not found: this theme needs Omarchy 4.6 or newer."
command -v omarchy-bar >/dev/null || die "omarchy-bar was not found: this theme needs Omarchy 4.6 or newer."
for tool in jq curl bsdtar fc-cache sha256sum; do
  command -v "$tool" >/dev/null || die "$tool is missing. Install it with: sudo pacman -S --needed jq curl libarchive fontconfig coreutils"
done
[[ -f $SRC/colors.toml && -d $SRC/plugin/$PLUGIN_ID ]] || die "Run this from the Omarchy-Windows-XP-theme folder."
for tool in qs gio xdg-mime; do
  command -v "$tool" >/dev/null || die "$tool is missing. Install it with: sudo pacman -S --needed quickshell glib2 xdg-utils"
done
for tool in udisksctl lsblk wl-copy zenity; do
  command -v "$tool" >/dev/null || warn "$tool is missing: the Explorer works without it, minus a feature (see requirements.txt)."
done
[[ -f /usr/lib/omarchy-hyprland-titlebars/titlebars.so ]] ||
  warn "Omarchy's titlebar plugin (omarchy-hyprland-titlebars) is not installed: floating windows will have no XP titlebars."

mkdir -p "$STATE_DIR"

# Remember the theme in use, so uninstall.sh can go back to it.
if [[ ! -f $STATE_DIR/previous-theme ]]; then
  current=$(omarchy-theme-current 2>/dev/null | tr '[:upper:]' '[:lower:]' | tr ' ' '-' || true)
  [[ -n $current && $current != "$THEME_NAME" ]] && printf '%s\n' "$current" >"$STATE_DIR/previous-theme"
fi

# ------------------------------------------------------------------ theme
# Copied without .git: Omarchy treats a theme cloned from git as a stranger's
# and drops its hyprland.lua and terminal colors, which this theme needs.
say "Installing the theme to $THEME_DIR"
staging=$(mktemp -d)
trap 'rm -rf "$staging"' EXIT
for item in colors.toml shell.toml hyprland.lua kitty.conf alacritty.toml ghostty.conf foot.ini \
  preview.png LICENSE CREDITS.md; do
  [[ -e $SRC/$item ]] && cp -r "$SRC/$item" "$staging/"
done

# Wallpapers: your own from backgrounds/ (kept out of git), or else the
# freely licensed ones that ship in resources/wallpapers/.
mkdir -p "$staging/backgrounds"
wallpapers=()
shopt -s nullglob nocaseglob
for image in "$SRC"/backgrounds/*.{jpg,jpeg,png,webp}; do wallpapers+=("$image"); done
if ((${#wallpapers[@]} == 0)); then
  for image in "$SRC"/resources/wallpapers/*.{jpg,jpeg,png,webp}; do wallpapers+=("$image"); done
fi
shopt -u nullglob nocaseglob
((${#wallpapers[@]} > 0)) || die "No wallpapers found in backgrounds/ or resources/wallpapers/."
cp "${wallpapers[@]}" "$staging/backgrounds/"
if [[ -L $THEME_DIR || -e $THEME_DIR ]]; then
  if [[ -d $THEME_DIR/.git ]]; then
    warn "$THEME_DIR was a git clone; replacing it with a plain copy (your checkout at $SRC is untouched)."
  fi
  rm -rf "$THEME_DIR"
fi
mkdir -p "$(dirname "$THEME_DIR")"
cp -r "$staging" "$THEME_DIR"
chmod 755 "$THEME_DIR"

# ----------------------------------------------------------------- plugin
say "Installing the Luna taskbar plugin to $PLUGIN_DIR"
rm -rf "$PLUGIN_DIR"
mkdir -p "$(dirname "$PLUGIN_DIR")"
cp -r "$SRC/plugin/$PLUGIN_ID" "$PLUGIN_DIR"
omarchy-plugin-validate "$PLUGIN_DIR" >/dev/null || die "The plugin failed Omarchy's validation."

# --------------------------------------------------------------- explorer
say "Installing the XP Explorer to $EXPLORER_DIR"
qs kill -p "$EXPLORER_DIR" >/dev/null 2>&1 || true
rm -rf "$EXPLORER_DIR"
mkdir -p "$(dirname "$EXPLORER_DIR")"
cp -r "$SRC/explorer" "$EXPLORER_DIR"
install -Dm755 "$SRC/bin/omarchy-luna-xp-explorer" "$EXPLORER_BIN"
install -Dm644 "$SRC/explorer/lunaxp-explorer.desktop" "$EXPLORER_DESKTOP"
install -Dm644 "$SRC/explorer/assets/explorer.png" "$EXPLORER_ICON"
command -v update-desktop-database >/dev/null && update-desktop-database "$(dirname "$EXPLORER_DESKTOP")" >/dev/null 2>&1 || true
command -v gtk-update-icon-cache >/dev/null && gtk-update-icon-cache -q -t "$HOME/.local/share/icons/hicolor" >/dev/null 2>&1 || true

# ------------------------------------------------------- helper and hook
say "Installing the omarchy-luna-xp helper and the theme-set hook"
install -Dm755 "$SRC/bin/omarchy-luna-xp" "$HELPER"
install -Dm755 "$SRC/hooks/50-luna-xp" "$HOOK"

# ----------------------------------------------------------------- config
if [[ ! -f $CONFIG_DIR/config ]]; then
  mkdir -p "$CONFIG_DIR"
  cat >"$CONFIG_DIR/config" <<'EOF'
# Luna XP settings. Changes apply the next time the theme is set
# (omarchy theme set "Luna Xp").

# Replace the Omarchy bar with the Luna taskbar and Start menu (1 or 0).
TASKBAR=1
# Make new workspaces floating, with XP titlebars on every window (1 or 0).
FLOATING=1
# Icon set while the theme is on: original (each app's own icon), or keep.
ICONS=original
# Force XP window chrome: 3 px Luna frame, square corners, opaque windows,
# no blur (1), or keep your own look'n'feel (0).
STRICT_LOOK=1
# Ctrl + Esc opens the Start menu, Super + R the Run box (1 or 0).
KEYBINDS=1
# Open folders, Super + E and Super + Shift + F in the XP Explorer (1),
# or keep your own file manager (0).
EXPLORER=1
EOF
elif ! grep -q '^EXPLORER=' "$CONFIG_DIR/config"; then
  # An older install's settings: add the Explorer's, on.
  cat >>"$CONFIG_DIR/config" <<'EOF'
# Open folders, Super + E and Super + Shift + F in the XP Explorer (1),
# or keep your own file manager (0).
EXPLORER=1
EOF
fi

# ------------------------------------------------------------------ fonts
have_font() { fc-list : family 2>/dev/null | grep -i "^$1\(,\|$\)" >/dev/null; }

install_user_fonts() {
  local tmp
  tmp=$(mktemp -d)
  mkdir -p "$FONT_DIR"

  if ! have_font "Tahoma"; then
    say "Downloading Tahoma (Wine's metric-compatible version, LGPL)"
    curl -fsSL -o "$tmp/tahoma.ttf" "https://gitlab.winehq.org/wine/wine/-/raw/wine-9.0/fonts/tahoma.ttf"
    curl -fsSL -o "$tmp/tahomabd.ttf" "https://gitlab.winehq.org/wine/wine/-/raw/wine-9.0/fonts/tahomabd.ttf"
    (cd "$tmp" && sha256sum -c --quiet <<'SUMS'
90f1abad4da0ce03da5d2277ee75a9600ce812d37c90eab76e0838ffa7937e55  tahoma.ttf
c29342ba99a04f983193756f01eb6de946fd4d33ba0bb7061aff11e70871b6f2  tahomabd.ttf
SUMS
    ) || die "Tahoma did not match its checksum; nothing was installed."
    cp "$tmp/tahoma.ttf" "$tmp/tahomabd.ttf" "$FONT_DIR/"
    FONTS_ADDED=1
  fi

  if ! have_font "Trebuchet MS"; then
    say "Downloading Trebuchet MS (Microsoft core fonts for the web, from SourceForge)"
    curl -fsSL -o "$tmp/trebuc32.exe" "https://downloads.sourceforge.net/project/corefonts/the%20fonts/final/trebuc32.exe"
    (cd "$tmp" && sha256sum -c --quiet <<'SUMS'
5a690d9bb8510be1b8b4fe49f1f2319651fe51bbe54775ddddd8ef0bd07fdac9  trebuc32.exe
SUMS
    ) || die "Trebuchet MS did not match its checksum; nothing was installed."
    mkdir -p "$tmp/trebuc"
    bsdtar -xf "$tmp/trebuc32.exe" -C "$tmp/trebuc"
    find "$tmp/trebuc" -iname 'trebuc*.ttf' -exec cp {} "$FONT_DIR/" \;
    FONTS_ADDED=1
  fi

  rm -rf "$tmp"
  fc-cache -f "$FONT_DIR" >/dev/null
}

case $FONTS in
  user) install_user_fonts ;;
  system)
    command -v yay >/dev/null || die "--system-fonts needs yay."
    yay -S --needed ttf-tahoma ttf-ms-fonts
    FONTS_ADDED=1
    ;;
  none) say "Skipping fonts" ;;
esac
have_font "Tahoma" || warn "Tahoma is not installed: menus and labels will use a fallback font."
have_font "Trebuchet MS" || warn "Trebuchet MS is not installed: titles and the Start button will use a fallback font."

# Let a running shell see the new plugin.
omarchy-shell shell reloadPlugins >/dev/null 2>&1 || true

# Already on the theme: set it again, so the copy Omarchy generates from it
# (which Hyprland and the apps read) picks up the new files.
in_use=$(omarchy-theme-current 2>/dev/null | tr '[:upper:]' '[:lower:]' | tr ' ' '-' || true)
[[ $in_use == "$THEME_NAME" ]] && APPLY=1

# ------------------------------------------------------------------ apply
if [[ $APPLY == 1 ]]; then
  say "Switching to the Luna XP theme"
  omarchy-theme-set "$THEME_NAME"
else
  say "Installed. Switch to it with: omarchy theme set \"Luna Xp\""
fi

cat <<EOF

Luna XP is installed.
  Start menu .......... click start, or Ctrl + Esc
  Run box ............. Super + R
  Settings ............ $CONFIG_DIR/config
  Start menu pins ..... $CONFIG_DIR/start-menu.json (optional, see README)
  Explorer ............ Super + E, Super + Shift + F, or My Computer
  Remove it ........... $SRC/uninstall.sh
EOF

if [[ $FONTS_ADDED == 1 ]]; then
  echo
  warn "New fonts were installed. Log out and back in once: Hyprland loads fonts at"
  warn "startup, so window titles use Trebuchet MS only after it restarts."
fi
