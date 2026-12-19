# Credits and licenses

Everything in this repository is either made for it (MIT, see `LICENSE`) or
used under the license named below. Nothing here is taken from Windows XP:
no Microsoft icons, wallpapers, logos, sounds, cursors or fonts are in this
repository. The XP cursors and shutdown sound are optional, and you supply
your own copies in `cursors/` and `sounds/` (kept out of git).

## Wallpapers (`resources/wallpapers/`)

Each was cropped to 16:9 and resized. The adapted images keep their
original licenses: credit the photographers when you share them, and share
adaptations of the CC BY-SA ones under CC BY-SA.

Images you put in `backgrounds/` are your own and are not part of the
repository (`.gitignore` excludes them).

| File | Photo | Author | License | Source |
|---|---|---|---|---|
| `1-xp-reloaded.jpg` | "Xp Reloaded" | Marco Rosanova | CC BY 3.0 | https://commons.wikimedia.org/wiki/File:Xp_Reloaded_(67866923).jpeg |
| `2-etyek-hill.jpg` | "Hungary, Etyek, Windows XP, Bliss, 3": the hill near Etyek, Hungary, where a famous 1996 photo was taken, as it looks today | Random photos 1989 | CC BY-SA 4.0 | https://commons.wikimedia.org/wiki/File:Hungary,_Etyek,_Windows_XP,_Bliss,_3.jpg |
| `3-ballon-d-alsace.jpg` | "Le Ballon d'Alsace depuis le col du Ballon d'Alsace" | Rémih | CC BY-SA 4.0 | https://commons.wikimedia.org/wiki/File:Ballon_d%27Alsace_@_Col_du_Ballon_d%27Alsace.jpg |

## Icons

- **Tango Desktop Project icons** (`resources/tango/`, and the copies in
  `plugin/lunaxp.taskbar/assets/tango/`): public domain. See
  `resources/tango/COPYING`. Source: https://tango.freedesktop.org/ (release 0.8.90).
- **"My Documents", "My Pictures", "My Music", "My Recent Documents" and the
  manila folder**: Tango icons, retinted and combined by `tools/build-assets.sh`.
- **Start button emblem** (`resources/svg/omarchy-mark.svg`, `start-logo.png`):
  the Omarchy mark, from Omarchy (MIT, https://github.com/basecamp/omarchy).
  Put your own `start-logo.png` in `plugin/lunaxp.taskbar/assets/` to change it.
- **Dialog and footer buttons, All Programs arrow, menu arrows, and the
  Explorer's Back / Forward / Go / Views buttons, task-pane chevrons, check
  marks and combo arrows** (`resources/svg/`): drawn for this project, MIT.
- **The Explorer's icons** (`explorer/assets/`): Tango icons (public domain),
  copied and combined (Up One Level, My Videos, the Explorer icon) by
  `tools/build-assets.sh`.

## Cursors and sounds (your own, not in this repository)

- **XP cursors**: the "Windows XP Classic Complete Edition" set by Cursor
  Mania on rw-designer.com
  (http://www.rw-designer.com/cursor-set/windows-xp-complete-edition),
  licensed for personal, noncommercial use only. You download it yourself.
  `tools/xp-cursors.py` (MIT) converts it on your machine and copies its
  license note into the cursor theme.
- **XP shutdown sound**: Microsoft's. Use your own copy.

## Fonts (downloaded at install time, not in this repository)

- **Tahoma**: Wine's metric-compatible Tahoma, LGPL-2.1-or-later,
  from https://gitlab.winehq.org/wine/wine (wine-9.0 tag). Checksums are pinned in `install.sh`.
- **Trebuchet MS**: Microsoft's "core fonts for the web" installer
  `trebuc32.exe`, from https://sourceforge.net/projects/corefonts/, unpacked
  on your machine. Its license allows free download and use, not
  redistribution, which is why the installer downloads it instead of the
  repository shipping it.

## Look and measurements

The Luna colors, gradient stops and sizes (30 px taskbar, 21 px caption
buttons, Tahoma 8 pt, #316AC5 highlight, #ECE9D8 face) were matched by hand
from screenshots and from the values published by open-source recreations
of the XP interface. No code or images from those projects are included.

## Code

All QML, Lua, shell scripts and documentation: MIT, see `LICENSE`.
