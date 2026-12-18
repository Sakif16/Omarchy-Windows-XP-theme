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

say "Removing the theme, plugin, hook and helper"
rm -rf "$THEME_DIR" "$PLUGIN_DIR"
rm -f "$HOOK" "$HELPER"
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
