#!/bin/bash
# Removes the Luna XP theme and puts back what it changed.
#
#   ./uninstall.sh           remove it, keep ~/.config/omarchy/luna-xp
#   ./uninstall.sh --purge   also remove those settings
set -euo pipefail

THEME_NAME="luna-xp"
THEME_DIR="$HOME/.config/omarchy/themes/$THEME_NAME"
PLUGIN_DIR="$HOME/.config/omarchy/plugins/lunaxp.taskbar"
HOOK="$HOME/.config/omarchy/hooks/theme-set.d/50-luna-xp"
HELPER="$HOME/.local/bin/omarchy-luna-xp"
CONFIG_DIR="$HOME/.config/omarchy/luna-xp"
STATE_DIR="$HOME/.local/state/lunaxp"
FONT_DIR="$HOME/.local/share/fonts/luna-xp"
EXPLORER_DIR="$HOME/.local/share/omarchy-luna-xp"
EXPLORER_BIN="$HOME/.local/bin/omarchy-luna-xp-explorer"
EXPLORER_DESKTOP="$HOME/.local/share/applications/lunaxp-explorer.desktop"
EXPLORER_ICON="$HOME/.local/share/icons/hicolor/128x128/apps/lunaxp-explorer.png"
SOUND_DIR="$HOME/.local/share/sounds/luna-xp"
SOUND_BIN="$HOME/.local/bin/omarchy-luna-xp-shutdown-sound"
SOUND_SERVICE="$HOME/.config/systemd/user/lunaxp-shutdown-sound.service"
CURSOR_DIR="$HOME/.local/share/icons/WindowsXP"

PURGE=0
[[ ${1:-} == "--purge" ]] && PURGE=1

say() { printf '\e[1;34m::\e[0m %s\n' "$*"; }

# Put back the bar, window layout and icon set from before.
[[ -x $HELPER ]] && "$HELPER" disable || true

# Leave the theme if it is the one in use.
current=$(omarchy-theme-current 2>/dev/null | tr '[:upper:]' '[:lower:]' | tr ' ' '-' || true)
if [[ $current == "$THEME_NAME" ]]; then
  previous=$(cat "$STATE_DIR/previous-theme" 2>/dev/null || true)
  [[ -n $previous && -n $(omarchy-theme-list 2>/dev/null | tr '[:upper:]' '[:lower:]' | tr ' ' '-' | grep -x -- "$previous") ]] || previous="tokyo-night"
  say "Switching back to $previous"
  rm -f "$HOOK"
  omarchy-theme-set "$previous" || true
fi

say "Removing the theme, plugin, Explorer, sound, cursors, hook and helper"
# 'disable' above already put the cursor back and silenced the sound, so
# stopping the service here plays nothing.
if [[ -f $SOUND_SERVICE ]]; then
  systemctl --user disable --now lunaxp-shutdown-sound.service >/dev/null 2>&1 || true
  rm -f "$SOUND_SERVICE"
  systemctl --user daemon-reload >/dev/null 2>&1 || true
fi
qs kill -p "$EXPLORER_DIR/explorer" >/dev/null 2>&1 || true
# The Explorer stays the folder handler only while its desktop file exists.
if [[ $(xdg-mime query default inode/directory 2>/dev/null) == lunaxp-explorer.desktop ]]; then
  previous=$(cat "$STATE_DIR/previous-file-manager" 2>/dev/null || true)
  [[ -z $previous || $previous == lunaxp-explorer.desktop ]] && previous=folio.desktop
  xdg-mime default "$previous" inode/directory || true
fi
rm -rf "$THEME_DIR" "$PLUGIN_DIR" "$EXPLORER_DIR" "$SOUND_DIR" "$CURSOR_DIR"
rm -f "$HOOK" "$HELPER" "$EXPLORER_BIN" "$EXPLORER_DESKTOP" "$EXPLORER_ICON" "$SOUND_BIN"
command -v update-desktop-database >/dev/null && update-desktop-database "$(dirname "$EXPLORER_DESKTOP")" >/dev/null 2>&1 || true
omarchy-shell shell reloadPlugins >/dev/null 2>&1 || true

if [[ -d $FONT_DIR ]]; then
  say "Removing the fonts it installed"
  rm -rf "$FONT_DIR"
  fc-cache -f >/dev/null 2>&1 || true
fi

rm -rf "$STATE_DIR"
if [[ $PURGE == 1 ]]; then
  rm -rf "$CONFIG_DIR"
else
  [[ -d $CONFIG_DIR ]] && say "Kept your settings in $CONFIG_DIR (--purge removes them)"
fi

say "Luna XP is removed."
