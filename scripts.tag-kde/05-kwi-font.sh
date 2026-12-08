#!/usr/bin/env bash
# Kwi (org.kde.kwi, Flatpak): JetBrainsMono Nerd Font at 10pt, matching
# ghostty. Left alone it uses the system font.
#
# Keys rather than a symlinked kwiterminalrc, because Kwi rewrites that file
# from its own Settings page and theme-mode rewrites its ColorScheme on every
# light/dark flip; neither should land in the repo. The Catppuccin schemes
# themselves are plain files under home.tag-kde/.var/app/org.kde.kwi/.
#
# The font is visible inside the sandbox without an override, since Flatpak
# exposes ~/.local/share/fonts. kwriteconfig6 is idempotent.
set -euo pipefail

command -v kwriteconfig6 >/dev/null 2>&1 || exit 0
[[ -d "$HOME/.var/app/org.kde.kwi" ]] || exit 0

rc="$HOME/.var/app/org.kde.kwi/config/kwiterminalrc"
mkdir -p "$(dirname "$rc")"

kwriteconfig6 --file "$rc" --group Appearance --key UseSystemFont --type bool false
kwriteconfig6 --file "$rc" --group Appearance --key FontFamily "JetBrainsMono Nerd Font"
kwriteconfig6 --file "$rc" --group Appearance --key FontPointSize 10
