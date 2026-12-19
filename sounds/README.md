# Your sounds

Put the Windows XP shutdown sound here as `shutdown.mp3` (`.wav`, `.ogg` and
`.flac` work too). install.sh copies it to `~/.local/share/sounds/luna-xp/`
and plays it when you shut down, restart or log off while the theme is on.

Sound files here are kept out of git (see `.gitignore`): the XP sounds are
Microsoft's copyright, so the repository can't ship them. Use a copy you
have yourself.

No sound here: the theme installs without one. Turn it off with `SOUNDS=0`
in `~/.config/omarchy/luna-xp/config`.
