#!/usr/bin/env bash
# Ardia browser on macOS, from upstream's Homebrew tap. A script rather than a
# [packages].macos entry because homie rejects tap-qualified names, and one bad
# spec fails the whole brew batch. Ardia updates itself after this.
set -euo pipefail

[[ -d /Applications/Ardia.app ]] && exit 0
command -v brew >/dev/null 2>&1 \
  || { echo "brew not found; skipping Ardia" >&2; exit 0; }

brew install --cask ardia-browser/tap/ardia
