# AGENTS.md: installing Luna XP for Omarchy

Instructions for an AI agent (or a person) installing, verifying, configuring
or removing this theme. Each step has a command and a check. Run the commands
from the repository root. None of them needs root, except
`./install.sh --system-fonts`.

## 0. Preconditions

Check all of these before installing. If one fails, stop and tell the user.

```bash
omarchy version                               # must print 4.6 or newer
command -v omarchy-shell omarchy-bar          # both must print a path
command -v jq curl bsdtar fc-cache sha256sum  # all five must print a path
test -f /usr/lib/omarchy-hyprland-titlebars/titlebars.so && echo titlebars-ok
```

- Missing tools: `sudo pacman -S --needed jq curl libarchive fontconfig coreutils`
  (ask the user first: it needs their password).
- No `titlebars-ok`: the theme still works, but windows will have no XP
  titlebars. Tell the user.
- Not Omarchy (no `omarchy` command): this theme doesn't apply. Stop.

## 1. Install

```bash
./install.sh
```

- Do **not** use `omarchy theme install <url>` for this theme. It drops
  `hyprland.lua` and the terminal configs, and doesn't install the taskbar
  plugin.
- The installer downloads two fonts over HTTPS (Wine's Tahoma from
  gitlab.winehq.org, Trebuchet MS from sourceforge.net) and verifies their
  SHA-256 checksums. With no network, use `./install.sh --no-fonts`; the
  theme then falls back to other fonts.
- It switches to the theme at the end. That reloads Hyprland and replaces
  the bar, so the screen will change. Use `--no-apply` if the user wants to
  switch later.
- It is safe to run again (to update or repair).
- Wallpapers: images in `backgrounds/` (ignored by git) replace the bundled
  Creative Commons ones in `resources/wallpapers/`. If the user has the
  original XP "Bliss" photo, copy it to `backgrounds/1-bliss.jpg` before
  installing. Never download it for them or commit it: it is Microsoft's
  copyright.
- Cursors and shutdown sound: same rule. If the user has the XP cursor zip
  or the shutdown sound, copy them to `cursors/` and `sounds/shutdown.mp3`
  before installing (see the README in each folder). Never download them
  for the user or commit them. Without them the install skips both.

Success ends with the line `Luna XP is installed.`

## 2. Verify

All of these should hold after step 1:

```bash
omarchy-theme-current                                   # Luna Xp
jq -r '.bar.id' ~/.config/omarchy/shell.json            # lunaxp.taskbar
omarchy-luna-xp status                                  # on
omarchy-hyprland-workspace-layout-default               # floating
hyprctl getoption general:border_size -j | jq .int      # 3
hyprctl getoption decoration:rounding -j | jq .int      # 0
hyprctl configerrors                                    # prints nothing
fc-list : family | grep -xE 'Tahoma|Trebuchet MS'       # both names
omarchy plugin validate ~/.config/omarchy/plugins/lunaxp.taskbar
xdg-mime query default inode/directory                  # lunaxp-explorer.desktop
# only if cursors/ and sounds/ had files:
gsettings get org.gnome.desktop.interface cursor-theme  # 'WindowsXP'
systemctl --user is-active lunaxp-shutdown-sound        # active
```

To check the Explorer:

```bash
omarchy-luna-xp-explorer computer:///   # a "My Computer" window opens
qs -p ~/.local/share/omarchy-luna-xp/explorer ipc call explorer open "$HOME" ""   # another window, same process
```

To check the Start menu without touching the mouse:

```bash
omarchy-shell lunaxp.taskbar start   # opens it; run again to close
```

After the **first** install, tell the user to log out and back in once:
Hyprland loads fonts only at startup, so window titles switch to
Trebuchet MS after that.

## 3. Configure (only if the user asks)

Settings file: `~/.config/omarchy/luna-xp/config` (shell `KEY=value`).
After editing it, apply with `omarchy theme set "Luna Xp"`.

| Key | Values | Default | Effect |
|---|---|---|---|
| `TASKBAR` | `1` / `0` | `1` | Luna taskbar and Start menu instead of Omarchy's bar |
| `FLOATING` | `1` / `0` | `1` | Floating workspaces, so every window has an XP titlebar |
| `ICONS` | `original` / `keep` | `original` | Use each app's own icons while the theme is on |
| `STRICT_LOOK` | `1` / `0` | `1` | Force the 3 px frame, square corners, opacity 1, no blur |
| `KEYBINDS` | `1` / `0` | `1` | `Ctrl + Esc` Start menu, `Super + R` Run |
| `EXPLORER` | `1` / `0` | `1` | XP Explorer as the folder handler and on Omarchy's file manager keys; `0` puts the previous file manager back |
| `CURSOR` | `1` / `0` | `1` | XP cursors (built from `cursors/`); `0` puts the previous cursor back |
| `SOUNDS` | `1` / `0` | `1` | XP shutdown sound (from `sounds/`) on shut down, restart and log off |

Start menu contents: `~/.config/omarchy/luna-xp/start-menu.json`, read live
with no reload needed:

```json
{ "pinned": ["brave-browser", "HEY"], "hidden": ["avahi-discover"] }
```

The ids are desktop-file names without `.desktop`. List them with:

```bash
ls /usr/share/applications ~/.local/share/applications | sed -n 's/\.desktop$//p'
```

`pinned` replaces the default Internet / E-mail pair, which follows the
default browser and mail app. `hidden` hides apps everywhere in the menu.
Write valid JSON: if it doesn't parse, the menu falls back to the defaults.

## 4. Switching themes and uninstalling

- Switching to another theme restores the user's previous bar, window
  layout, icon set, file manager and cursor automatically (through the hook
  `~/.config/omarchy/hooks/theme-set.d/50-luna-xp`). Nothing to do by hand.
- To remove everything:

  ```bash
  ./uninstall.sh            # keeps ~/.config/omarchy/luna-xp
  ./uninstall.sh --purge    # removes it too
  ```

  It switches back to the theme used before the install (or Tokyo Night),
  then removes the theme, plugin, Explorer, helpers, hook, fonts, cursors,
  shutdown sound and state.

## 5. Troubleshooting

| Symptom | Check / fix |
|---|---|
| Omarchy's normal bar shows instead of the taskbar | `omarchy-luna-xp status`; `grep TASKBAR ~/.config/omarchy/luna-xp/config`; then `omarchy-luna-xp enable` |
| Taskbar missing entirely | `omarchy-shell shell reloadPlugins`; look for QML errors with `qs log -p /usr/share/omarchy/shell 2>&1 \| grep -i lunaxp` |
| Windows have no titlebars | Titlebars appear only on floating windows: `omarchy-hyprland-workspace-layout-default` should print `floating`. Check that the titlebars plugin file exists (step 0). |
| Rounded corners or see-through windows | `STRICT_LOOK=1` in the config, then `omarchy theme set "Luna Xp"` |
| Fonts look wrong in titlebars only | The user hasn't logged out since the first install |
| Start menu app missing | It must have a `.desktop` file with `NoDisplay` unset; check `hidden` in `start-menu.json` |
| Folders still open in Files (Folio) | `xdg-mime query default inode/directory` should print `lunaxp-explorer.desktop`; check `EXPLORER=1`, then `omarchy theme set "Luna Xp"` |
| `Super + E` still opens Files | The key must be bound to Omarchy's launcher (`{ omarchy = "files" }`) in `~/.config/hypr/bindings.lua`; the theme redirects that launcher. After installing, the theme must be set again (install.sh does it) |
| Explorer doesn't open, or shows errors | `qs log -p ~/.local/share/omarchy-luna-xp/explorer`; run `qs -p ~/.local/share/omarchy-luna-xp/explorer` in a terminal to see QML errors |
| Old cursor still shows | Only in apps opened before the install: log out and back in. Everywhere: check `CURSOR=1` and that `~/.local/share/icons/WindowsXP/cursors/left_ptr` exists, then `omarchy theme set "Luna Xp"` |
| No shutdown sound | `systemctl --user is-active lunaxp-shutdown-sound` should print `active`; test it with `omarchy-luna-xp-shutdown-sound` (silent unless the theme is on and `SOUNDS=1`) |
| `Ctrl + Esc` / `Super + R` do nothing | `KEYBINDS=1`, then `omarchy theme set "Luna Xp"`. Another binding of the user's may take the key: `hyprctl binds -j \| jq '.[] \| select(.key=="ESCAPE")'` |

## Files this installs

| Path | What |
|---|---|
| `~/.config/omarchy/themes/luna-xp/` | the theme (colors, shell, Hyprland, terminals, wallpapers) |
| `~/.config/omarchy/plugins/lunaxp.taskbar/` | the taskbar plugin |
| `~/.config/omarchy/hooks/theme-set.d/50-luna-xp` | theme-switch hook |
| `~/.local/bin/omarchy-luna-xp` | on/off helper |
| `~/.local/share/omarchy-luna-xp/explorer/` | the XP Explorer (Quickshell app) |
| `~/.local/bin/omarchy-luna-xp-explorer` | opens a folder in it |
| `~/.local/share/applications/lunaxp-explorer.desktop` | its launcher entry ("Windows Explorer"), the folder handler |
| `~/.local/share/icons/hicolor/128x128/apps/lunaxp-explorer.png` | its icon |
| `~/.config/omarchy/luna-xp/config` | settings |
| `~/.local/share/fonts/luna-xp/` | Tahoma, Trebuchet MS |
| `~/.local/share/icons/WindowsXP/` | the XP cursors (only if `cursors/` had them) |
| `~/.local/share/sounds/luna-xp/` | the shutdown sound (only if `sounds/` had it) |
| `~/.local/bin/omarchy-luna-xp-shutdown-sound` | plays it |
| `~/.config/systemd/user/lunaxp-shutdown-sound.service` | runs it when the session ends |
| `~/.config/uwsm/env.d/30-luna-xp-cursor` | sets the cursor for every app at login, while the theme is on |
| `~/.local/state/lunaxp/` | saved previous settings, usage counts, Run history, Explorer settings |

It also changes, and restores on switch or uninstall: `bar.id` in
`~/.config/omarchy/shell.json`, the default workspace layout, the icon
set, the default handler for folders (`inode/directory`), and the cursor
theme and size (GNOME `cursor-theme` / `cursor-size`).

## Rules for agents

- Don't edit files under `/usr/share/omarchy`. Everything here lives in the
  user's home.
- Don't commit or publish the user's `~/.config` files.
- Ask before `--system-fonts` (needs sudo) and before `uninstall.sh --purge`
  (deletes the user's settings).
