#!/usr/bin/env bash
# Keep AstroNvim and its plugins moving with neovim. 14-neovim.sh tracks
# upstream neovim on every apply, but lazy-lock.json would otherwise
# leave plugins frozen at first install until something breaks (a
# 0.13 bump once left startup hung after the dashboard).
#
# This is the headless form of :AstroUpdate. With `version = "^6"` in
# lazy_setup.lua, AstroNvim pins plugins to the snapshot it tested for
# that release, so this moves to a known-good set, not every plugin's
# HEAD. Mason tools are left to update on demand.
#
# The previous lockfile is kept as lazy-lock.json.prev. To roll back:
#   cp ~/.config/nvim/lazy-lock.json{.prev,} && nvim "+Lazy restore"
set -euo pipefail

case ",$HOMIE_TAGS," in *,container,*) exit 0 ;; esac

cfg="$HOME/.config/nvim"
[[ -f "$cfg/lua/lazy_setup.lua" ]] || exit 0
command -v nvim >/dev/null 2>&1 || exit 0

[[ -f "$cfg/lazy-lock.json" ]] && cp "$cfg/lazy-lock.json" "$cfg/lazy-lock.json.prev"

astro_commit() { jq -r '.AstroNvim.commit // empty' "$cfg/lazy-lock.json" 2>/dev/null || true; }

update() {
  # Lazy logs every fetched commit; only show that if the update fails.
  local out
  if ! out=$(timeout 300 nvim --headless "+Lazy! update" +qa 2>&1); then
    printf '%s\n' "$out" | tail -20 >&2
    echo "AstroNvim plugin update failed; previous lockfile kept as lazy-lock.json.prev" >&2
    exit 1
  fi
}

# The pin snapshot comes from the AstroNvim loaded at startup, so when
# AstroNvim itself moves, a second pass is what applies its new pins.
before=$(astro_commit)
update
[[ "$(astro_commit)" == "$before" ]] || update

if [[ -f "$cfg/lazy-lock.json.prev" ]] && ! cmp -s "$cfg/lazy-lock.json"{.prev,}; then
  echo "AstroNvim plugins updated (previous lockfile: lazy-lock.json.prev)"
fi
