#!/usr/bin/env bash
# Gaze face authentication on coach: lock screen, sudo and polkit, but never
# the login screen.
#
# Why not Gaze's own authselect profile: it adds pam_gaze to password-auth,
# and Fedora's /usr/lib/pam.d/plasmalogin pulls in password-auth as a substack.
# The login screen would then accept a face, and KWallet (unlocked by
# pam_kwallet from the typed password) would stay locked. So authselect stays
# on its current profile and Gaze goes only into the services that want it:
#
#   lock screen  /etc/pam.d/kde-fingerprint, written by gaze-kde on install.
#                A separate slot from login; `gaze-kde-pam status` shows it,
#                and `enable-login` is deliberately never run.
#   sudo         /etc/pam.d/sudo, edited in place (an RPM config file, not
#                authselect's).
#   polkit       /etc/pam.d/polkit-1, a copy of /usr/lib/pam.d/polkit-1 with
#                the Gaze lines added. That covers 1Password's "unlock using
#                system authentication", pkexec and Discover. The copy
#                shadows the vendor file, so polkit upgrades no longer reach
#                it; `gaze doctor` warns when the vendor file changes, and
#                then it's worth a diff.
#
# Enrollment is not here: it's one-time and needs a face at the camera.
# Run `gaze setup` after the first apply.
set -euo pipefail

case ",$HOMIE_TAGS," in *,container,*) exit 0 ;; esac

command -v gaze >/dev/null 2>&1 || { echo "gaze: not installed, skipping" >&2; exit 0; }

# The lines upstream itself writes into a service: faillock's preauth first,
# so an account locked out by failed passwords can't get in by face either.
# Both modules carry a leading `-` and are skipped if absent.
gaze_block='-auth       requisite    pam_faillock.so preauth
auth        sufficient   pam_gaze.so'

# Print $1 with the Gaze block inserted above its first auth line.
with_gaze() {
  awk -v block="$gaze_block" '
    !done && /^-?auth[[:space:]]/ { print block; done = 1 }
    { print }
  ' "$1"
}

# Write $2 from $1 plus the Gaze block, unless $2 already has pam_gaze. That
# includes a line upstream added itself, or one put there by hand.
wire() {
  local src=$1 dst=$2 tmp
  [[ -f "$dst" ]] && grep -q pam_gaze "$dst" && return 0
  tmp=$(mktemp)
  with_gaze "$src" >"$tmp"
  sudo install -m 0644 "$tmp" "$dst"
  rm -f "$tmp"
  echo "gaze: wired $dst"
}

wire /etc/pam.d/sudo /etc/pam.d/sudo

polkit_src=/etc/pam.d/polkit-1
[[ -f "$polkit_src" ]] || polkit_src=/usr/lib/pam.d/polkit-1
wire "$polkit_src" /etc/pam.d/polkit-1

if authselect current 2>/dev/null | grep -q '^Profile ID: gaze'; then
  echo "gaze: authselect profile is 'gaze', which puts face auth on the login screen;" \
       "switch back to the previous profile (it was 'local')" >&2
fi

if ! systemctl is-enabled --quiet gazed 2>/dev/null || ! systemctl is-active --quiet gazed; then
  sudo systemctl enable --now gazed
fi

# Camera and lock-screen settings, applied through the daemon one key at a
# time rather than as a whole /etc/gaze/config.toml, so that whatever
# `gaze setup` or the GUI saves alongside them is left alone.
#
# Both sources name the BRIO by USB id. Gaze resolves usb:VID:PID to the
# colour node for rgb and the mono node for ir, so renumbered /dev/video*
# nodes can't swap them. parallel_capture stays "auto": upstream knows the
# BRIO's two sensors share one UVC function and captures them one after the
# other on its own.
#
# start_delay_ms: KScreenLocker starts the scan the moment it locks, so
# without a delay, locking the screen at the desk unlocks it straight away.
# The default scope applies it to the lock screen only.
set_conf() {
  local key=$1 want=$2 have
  have=$(gaze config get "$key" 2>/dev/null | tr -d '"' || true)
  [[ "$have" == "$want" ]] && return 0
  sudo gaze config set "$key" "$want"
}

set_conf cameras.rgb usb:046d:085e
set_conf cameras.ir usb:046d:085e
set_conf auth.start_delay_ms 3000
