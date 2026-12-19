# Luna XP for Omarchy

A Windows XP–style desktop for [Omarchy](https://omarchy.org): the blue Luna
taskbar with a green **start** button, a two-column Start menu filled with
the apps you actually have installed, XP window frames and titlebars,
Tahoma everywhere, and a light XP palette for the shell and your apps.

![Luna XP on Omarchy](preview.png)

> Not affiliated with or endorsed by Microsoft. "Windows" and "Windows XP"
> are Microsoft trademarks, used here only to describe the look. This
> repository contains no Microsoft artwork: the Start button carries the
> Omarchy mark, the wallpapers are Creative Commons photos, and the icons
> come from the public-domain Tango set. See [CREDITS.md](CREDITS.md). The
> screenshots show the author's own copy of the XP "Bliss" wallpaper, which
> is not included (see [Using the original XP wallpaper](#using-the-original-xp-wallpaper)).

## What you get

| Part | What it does |
|---|---|
| **Taskbar** | 30 px Luna gradient. Buttons for every open window (click to focus, click again to minimize, right-click for Restore / Minimize / Maximize / Close). Notification area with your tray apps, volume, network, battery and clock. |
| **Start menu** | Your picture and name in the header. **Internet** and **E-mail** pinned at the top, following your default browser and mail app (e.g. Brave and HEY). Below them, your six most-used programs, learned as you launch them. **All Programs** opens cascading folders (Accessories, Games, Internet, Office, ...) built from your installed apps. On the right: My Documents, My Recent Documents (your real recent files), My Pictures, My Music, My Computer, Control Panel, Connect To, Printers and Faxes, Help and Support, Search, Run... At the bottom: **Log Off** and **Turn Off Computer**. |
| **Dialogs** | "Turn off computer" (Stand By / Turn Off / Restart) and "Log Off" (Switch User / Log Off), shown over a screen that fades to grey. A Run box that opens programs, folders, files and web addresses, and remembers what you typed. A volume slider with Mute. |
| **Explorer** | An XP-style file manager that becomes your default one. It has XP's menu bar (File, Edit, View, Favorites, Tools, Help) and toolbar (Back and Forward with history, Up, Search, Folders, Views). The Address bar has a drop-down and Go. The blue task pane on the left has File and Folder Tasks, Other Places and Details, with a picture preview. Five views: Thumbnails, Tiles, Icons, List and Details, with sortable, resizable columns. **My Computer** lists your drives (double-click an unmounted drive to mount it) and **Recycle Bin** lists your real trash, with Restore and Empty. You also get the Folders tree, the Search pane, Properties with a disk-usage pie chart, and XP's confirmation boxes. It handles Cut / Copy / Paste ("Copy of ..."), rename in place (F2 or a slow second click), New Folder, rubber-band selection, type-ahead and XP's keyboard shortcuts. Opens with `Super + E`, `Super + Shift + F`, My Computer and My Documents in the Start menu, and any "open folder" from other apps. |
| **Windows** | Workspaces become floating, so every window gets an XP titlebar: blue caption, app icon, bold white title, and minimize / maximize / red close buttons. A 3 px Luna-blue frame, square corners and a soft drop shadow. Inactive windows turn pale blue, as in XP. |
| **Fonts** | Tahoma for the interface, Trebuchet MS for titles and the Start button. Both are downloaded at install time (see below). |
| **Colors** | A light XP palette (white, #ECE9D8 beige, #316AC5 selection blue) for Omarchy's menus, launcher, notifications, lock screen and every themed app. Terminals get the classic black console with its 16 colors. |
| **Wallpapers** | Your own XP wallpaper, if you put it in `backgrounds/` (see below). Otherwise three Creative Commons photos of green hills under blue skies. |
| **Cursors and sound** | XP's own mouse pointers, and the XP shutdown sound when you shut down, restart or log off. Both come from copies you supply in `cursors/` and `sounds/` (see below). Without them the theme keeps your cursor and stays silent. |
| **Shortcuts** | `Ctrl + Esc` opens the Start menu, `Super + R` the Run box. Omarchy's own shortcuts keep working. |

## Install

You need Omarchy 4.6 or newer. Everything else is listed in
[requirements.txt](requirements.txt), and the installer checks for it.

```bash
git clone https://github.com/<you>/Omarchy-Windows-XP-theme.git
cd Omarchy-Windows-XP-theme
./install.sh
```

That's all. The installer:

1. copies the theme to `~/.config/omarchy/themes/luna-xp`,
2. copies the taskbar plugin to `~/.config/omarchy/plugins/lunaxp.taskbar`,
3. adds a small helper (`~/.local/bin/omarchy-luna-xp`) and a theme-set hook,
4. downloads Tahoma (Wine's open-source version) and Trebuchet MS
   (Microsoft's free core-fonts installer) into `~/.local/share/fonts/luna-xp`,
   checking each against a pinned SHA-256 checksum,
5. switches to the theme.

It needs no root and is safe to run again to update.

**Log out and back in once after the first install.** Hyprland reads fonts
only when it starts, so window titles switch to Trebuchet MS after a
restart. Everything else updates right away.

Installer options:

| Option | Effect |
|---|---|
| `--no-apply` | Install, but keep your current theme. Switch later with `omarchy theme set "Luna Xp"`. |
| `--no-fonts` | Don't download any fonts. |
| `--system-fonts` | Install the fonts as AUR packages (`ttf-tahoma`, `ttf-ms-fonts`) with yay instead. Asks for sudo. |

### Using the original XP wallpaper

The repository doesn't include the "Bliss" photo, because it's Microsoft's
copyright. If you have a copy, save it as `backgrounds/1-bliss.jpg` before
running `./install.sh`. Any images in `backgrounds/` replace the bundled
wallpapers, and `.gitignore` keeps them out of your commits, so they stay
on your machine. Then switch to it with `Super + Ctrl + Space` or
`omarchy theme bg set ~/.config/omarchy/themes/luna-xp/backgrounds/1-bliss.jpg`.

### Adding the XP cursors and shutdown sound

These are Microsoft's too, so you supply your own copies, as with the
wallpaper:

- **Cursors:** download the "Windows XP Classic Complete Edition" set from
  [rw-designer.com](http://www.rw-designer.com/cursor-set/windows-xp-complete-edition)
  and put the zip (or its `.cur` files) in `cursors/`. The installer turns
  them into a Linux cursor theme called `WindowsXP`, with a double-size
  copy for scaled screens.
- **Shutdown sound:** save it as `sounds/shutdown.mp3` (`.wav`, `.ogg` or
  `.flac` work too). It plays when you shut down, restart or log off while
  Luna XP is the theme. It plays for 8 seconds at most, so it can't hold
  up a shutdown.

Then run `./install.sh` again. `.gitignore` keeps both folders' files out
of your commits. To hear the sound without shutting down, run
`omarchy-luna-xp-shutdown-sound`.

> **Install it with `install.sh`, not `omarchy theme install`.**
> Omarchy deliberately drops a cloned theme's `hyprland.lua` and terminal
> configs, and doesn't install bar plugins, so a theme installed that way
> keeps only the colors and wallpapers.

## Switching themes

Choosing any other theme (`Super + Ctrl + Shift + Space`, or
`omarchy theme set <name>`) puts back the bar, window layout, icon set and
cursor you had before, and the shutdown sound stops playing. Choosing Luna XP
again brings the taskbar, floating windows and XP cursors back. A hook does this automatically.

## Uninstall

```bash
./uninstall.sh          # keeps your settings in ~/.config/omarchy/luna-xp
./uninstall.sh --purge  # removes those too
```

This puts back your previous theme, bar, window layout and icon set, then
removes the theme, plugin, hook, helper, fonts, cursors, shutdown
sound and state files.

## Settings

`~/.config/omarchy/luna-xp/config` (changes apply the next time the theme
is set: `omarchy theme set "Luna Xp"`):

| Key | Default | Meaning |
|---|---|---|
| `TASKBAR` | `1` | Replace Omarchy's bar with the Luna taskbar and Start menu. |
| `FLOATING` | `1` | Make workspaces floating so every window gets an XP titlebar. `0` keeps Omarchy's tiling layout (titlebars then appear only on floating windows). |
| `ICONS` | `original` | Icon set while the theme is on: `original` shows each app's own icon (closest to XP), `keep` leaves your icon set alone. |
| `STRICT_LOOK` | `1` | Force XP window chrome: 3 px frame, square corners, opaque windows, no blur, no dimming. `0` keeps your own look'n'feel settings. |
| `KEYBINDS` | `1` | `Ctrl + Esc` for the Start menu and `Super + R` for Run. |
| `EXPLORER` | `1` | Make the XP Explorer the file manager: folders open in it, and so do Omarchy's file manager shortcuts. Your previous file manager comes back when you switch themes, uninstall, or set `0`. |
| `CURSOR` | `1` | Use the XP cursors (if you added them in `cursors/`). `0` puts your previous cursor back. Apps that are already open switch after you log out and back in. |
| `SOUNDS` | `1` | Play the XP shutdown sound (if you added it in `sounds/`). `0` turns it off. |

### The Explorer

| Thumbnails, with a picture preview in Details | Details view | My Computer |
|---|---|---|
| ![Explorer in Thumbnails view](screenshots/explorer-thumbnails.png) | ![Explorer in Details view](screenshots/explorer-details.png) | ![My Computer](screenshots/explorer-my-computer.png) |

Its keyboard follows XP:

| Keys | Action |
|---|---|
| `Enter` / `Alt + Enter` | Open / Properties |
| `Backspace`, `Alt + Up` | Up one level |
| `Alt + Left` / `Alt + Right` (or the mouse's back and forward buttons) | Back / Forward |
| `F2` | Rename |
| `Delete` / `Shift + Delete` | Send to the Recycle Bin / delete permanently |
| `Ctrl + C`, `Ctrl + X`, `Ctrl + V`, `Ctrl + A` | Copy, Cut, Paste, Select All |
| `Ctrl + Shift + N` | New Folder |
| `F3` or `Ctrl + E` | Search pane |
| `F4`, `Alt + D` | Address drop-down, Address bar |
| `F5` | Refresh |
| `Ctrl + N` / `Ctrl + W` | New window / close window |

Its view choices, the status bar, hidden files and "Hide extensions for
known file types" are remembered in `~/.local/state/lunaxp/explorer.json`.
Favorites are your GTK bookmarks (`~/.config/gtk-3.0/bookmarks`), the same
list Files and the file pickers use. Files copied in other apps paste into
it, and files copied in it paste into them.

### Customizing the Start menu

Create `~/.config/omarchy/luna-xp/start-menu.json`. It's read live, so
there's no need to restart anything:

```json
{
  "pinned": ["brave-browser", "HEY", "org.gnome.Calculator"],
  "hidden": ["avahi-discover", "bvnc"]
}
```

- `pinned` replaces the Internet / E-mail pair at the top of the left
  column with the apps you list.
- `hidden` removes apps from the Start menu and All Programs.

Both take desktop-file ids: the file name in `/usr/share/applications` or
`~/.local/share/applications`, without `.desktop`.

Your picture in the header is `~/.face` if you have one. The most-used list
is stored in `~/.local/state/lunaxp/usage.json`, and the Run box's history
in `~/.local/state/lunaxp/run-history`. Delete them to start fresh.

### Changing the Start button emblem

Replace `~/.config/omarchy/plugins/lunaxp.taskbar/assets/start-logo.png`
with any square, transparent PNG of about 72 px. A reinstall overwrites it,
so keep your own copy.

## Commands

```bash
omarchy-shell lunaxp.taskbar start     # open or close the Start menu
omarchy-shell lunaxp.taskbar run       # open the Run box
omarchy-shell lunaxp.taskbar turnOff   # "Turn off computer" dialog
omarchy-shell lunaxp.taskbar logOff    # "Log Off" dialog
omarchy-luna-xp-explorer [folder|file] # open the Explorer (a file opens its folder, selected)
omarchy-luna-xp-explorer computer:///  # My Computer (trash:/// for the Recycle Bin)
omarchy-luna-xp status                 # on / off
omarchy-luna-xp enable | disable       # the taskbar + floating windows, by hand
```

## What isn't like XP, and why

The goal is to be as close as Omarchy allows. These are the limits:

- **No Microsoft artwork.** No Windows flag, no Bliss photo, no XP icon set,
  no XP sounds or cursors in the repository. They're copyrighted and
  trademarked, and this repository is meant to be shared. You can add your
  own copies of the wallpaper, cursors and shutdown sound (see Install). The Start button has the Omarchy mark, the icons are
  Tango (from the same era and similar in style), and the wallpapers are
  CC-licensed photos.
- **The inside of apps keeps its own style.** Brave, Files, LibreOffice and
  so on draw their own buttons and menus (GTK, libadwaita, Chromium). The
  theme can color them through Omarchy, but it can't turn them into XP
  controls.
- **Titlebars are a flat Luna blue**, not XP's vertical gradient. Hyprland's
  titlebar plugin draws only solid colors. The window frame and buttons
  follow XP's colors and layout.
- **Explorer windows are all titled "Windows Explorer".** Omarchy's
  titlebar plugin shows each app's name, not its window title, so the
  caption doesn't change to the folder's name as in XP. The address bar
  and the taskbar button do show the folder.
- **No Network Places, Control Panel applets or shell extensions.** The
  Explorer's links to system information, programs and settings open
  Omarchy's own About screen and Setup and Install menus.
- **Window corners are square.** XP rounds the top two corners only, and
  Hyprland can round all four or none.
- **Omarchy's bar widgets aren't shown.** The Luna taskbar replaces the
  whole bar, so widgets like the workspace switcher are gone while it's on.
  Their shortcuts still work (`Super + 1..9`, and so on), and the tray,
  volume, network, battery and clock are on the taskbar.

Note that the Turn Off and Log Off dialogs are real: their buttons call
Omarchy's own suspend, shutdown, restart, lock and logout commands. Cancel
or `Esc` closes them.

## Repository layout

```
colors.toml, shell.toml        palette and shell surfaces (Omarchy theme)
hyprland.lua                   XP window frame, titlebars, shortcuts
kitty.conf, alacritty.toml,
ghostty.conf, foot.ini         black console with the 16 classic colors
backgrounds/                   your own wallpapers (kept out of git)
cursors/, sounds/              your own XP cursors and shutdown sound (kept out of git)
preview.png                    screenshot of the desktop
screenshots/                   screenshots of the Explorer
plugin/lunaxp.taskbar/         the taskbar, Start menu and dialogs (Quickshell QML)
  assets/                      icons, built by tools/build-assets.sh
explorer/                      the XP Explorer (a Quickshell app; shell.qml is its root)
  assets/                      icons, built by tools/build-assets.sh
bin/omarchy-luna-xp-explorer   opens a folder in it, starting it if needed
resources/                     icon sources (Tango SVGs, our own SVGs) and
                               the bundled wallpapers (resources/wallpapers/)
bin/omarchy-luna-xp            turns the taskbar and floating windows on and off
hooks/50-luna-xp               runs it when the theme changes
bin/omarchy-luna-xp-shutdown-sound,
systemd/lunaxp-shutdown-sound.service   play the shutdown sound when the session ends
tools/build-assets.sh          rebuilds the plugin's and Explorer's assets from resources/
tools/xp-cursors.py            converts Windows .cur files into a Linux cursor theme
install.sh, uninstall.sh
requirements.txt               what it needs
AGENTS.md                      step-by-step instructions for AI agents
CREDITS.md, LICENSE
```

## License

Code and documentation: MIT ([LICENSE](LICENSE)). Wallpapers and icons keep
their own licenses ([CREDITS.md](CREDITS.md)).
