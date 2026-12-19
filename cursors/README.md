# Your cursors

Put the "Windows XP Classic Complete Edition" cursor set here, either the
zip as downloaded (`windows-xp-complete-edition.zip`) or its `.cur` files
(`default_arrow.cur`, `default_beam.cur`, ...). It's on rw-designer.com:
http://www.rw-designer.com/cursor-set/windows-xp-complete-edition

install.sh converts them (with `tools/xp-cursors.py`) into a Linux cursor
theme, `~/.local/share/icons/WindowsXP`, used while Luna XP is the theme.

Files here are kept out of git (see `.gitignore`): the set is licensed for
personal, noncommercial use only, so the repository can't ship it.

No cursors here: the theme installs without them and keeps your cursor.
Turn them off with `CURSOR=0` in `~/.config/omarchy/luna-xp/config`.
