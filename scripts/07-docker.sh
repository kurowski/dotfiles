#!/usr/bin/env bash
# Enable the docker daemon, add the current user to the docker group,
# then point Docker's GHCR auth at gh's existing token (needed for
# private org images like ghcr.io/uceap/*).
set -euo pipefail

# Devcontainers ship docker on PATH but expose the host's daemon via a
# bind-mounted socket — there's no service to enable and no group to
# join. Same convention used by 01-rust-toolchain.sh and 17-devcontainer-cli.sh.
case ",$HOMIE_TAGS," in *,container,*) exit 0 ;; esac

command -v docker >/dev/null 2>&1 || exit 0

# Docker Desktop on macOS self-manages its daemon and runs as the GUI
# user — no systemctl service, no docker group. Skip both steps; GHCR
# login below is still useful.
case ",$HOMIE_TAGS," in *,macos,*) ;; *)
  if ! systemctl is-enabled docker >/dev/null 2>&1; then
    sudo systemctl enable --now docker
  fi

  if ! id -nG "$USER" | grep -qw docker; then
    sudo usermod -aG docker "$USER"
    echo "added $USER to docker group (takes effect on next login)"
  fi
;; esac

# GHCR auth comes from gh on demand via ~/.local/bin/docker-credential-gh,
# rather than `docker login`, which would park the token unencrypted in
# config.json. The config itself isn't symlinked from the repo: docker
# writes other registries' logins into it, and those must stay out of git.
cfg="$HOME/.docker/config.json"
if [[ ! -s "$cfg" ]]; then
  mkdir -p "$(dirname "$cfg")"
  ( umask 077; printf '{\n  "credHelpers": {\n    "ghcr.io": "gh"\n  }\n}\n' >"$cfg" )
elif ! command -v jq >/dev/null 2>&1; then
  echo "jq not found; add \"credHelpers\": {\"ghcr.io\": \"gh\"} to $cfg by hand" >&2
elif [[ "$(jq -r '.credHelpers["ghcr.io"] // empty' "$cfg")" != gh ]] \
  || jq -e '.auths["ghcr.io"]' "$cfg" >/dev/null; then
  # Also drop any token a previous `docker login ghcr.io` stored.
  tmp=$(mktemp "$cfg.XXXXXX")
  jq '.credHelpers["ghcr.io"] = "gh" | del(.auths["ghcr.io"])' "$cfg" >"$tmp"
  chmod 600 "$tmp"
  mv "$tmp" "$cfg"
fi
