#!/usr/bin/env bash
# Gaze (face authentication) comes from its upstream COPR, gundulabs/gaze.
# Scoped to coach rather than sitting in scripts.tag-fedora/pre-01-fedora-repos.sh
# because coach is the only host that uses it: a desktop with no fingerprint
# reader, and a Logitech BRIO with an IR sensor. Upstream also publishes its
# own dnf repo at packages.gundulabs.com; it says not to enable both, and
# COPR is the one that matches how every other third-party RPM here arrives.
set -euo pipefail

case ",$HOMIE_TAGS," in *,container,*) exit 0 ;; esac

# Same check as pre-01-fedora-repos.sh: dnf5 lists enabled COPRs as
# `copr.fedorainfracloud.org/<owner>/<project>`, with no --enabled flag.
dnf copr list 2>/dev/null | grep -qE '/gundulabs/gaze$' && exit 0

sudo dnf copr enable -y gundulabs/gaze
