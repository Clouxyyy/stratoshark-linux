#!/usr/bin/env bash
#
# setup-capture.sh - enable live system-call capture for Stratoshark as a
# normal user (without running the whole GUI as root).
#
# Why this is needed:
#   The `dumpcalls` extcap helper talks to the `scap` kernel module, which
#   requires elevated capabilities. Granting file capabilities to the binary
#   puts the dynamic loader in "secure execution" mode, where $ORIGIN in the
#   RUNPATH is ignored -- so we also pin an ABSOLUTE RUNPATH to the build tree.
#   If you move or rebuild the dist/ directory, re-run this script.
#
# Usage:
#   ./setup-capture.sh [DIST_DIR]
#
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DIST_DIR="${1:-$(ls -d "$ROOT_DIR"/dist/stratoshark-*linux-x86_64 2>/dev/null | head -1)}"

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }

[ -n "${DIST_DIR:-}" ] || die "no dist/ build found; run ./build.sh first"
DUMPCALLS="$DIST_DIR/extcap/stratoshark/dumpcalls"
[ -x "$DUMPCALLS" ] || die "missing $DUMPCALLS"

command -v setcap >/dev/null || die "setcap not found (install libcap)"
command -v patchelf >/dev/null || die "patchelf not found (sudo pacman -S patchelf)"

CAPS='cap_sys_admin,cap_sys_resource,cap_sys_ptrace,cap_dac_read_search,cap_dac_override,cap_bpf,cap_perfmon+ep'

log "Pinning absolute RUNPATH -> $DIST_DIR"
sudo patchelf --set-rpath "$DIST_DIR" "$DUMPCALLS"

log "Granting capture capabilities to dumpcalls"
sudo setcap "$CAPS" "$DUMPCALLS"
getcap "$DUMPCALLS"

log "Loading the scap kernel module (if not already loaded)"
sudo modprobe scap 2>/dev/null || true

# Make the module load on boot.
if [ ! -f /etc/modules-load.d/scap.conf ]; then
  log "Persisting scap module at boot (/etc/modules-load.d/scap.conf)"
  echo scap | sudo tee /etc/modules-load.d/scap.conf >/dev/null
fi

log "Verifying: available capture interfaces"
if QT_QPA_PLATFORM=offscreen "$DUMPCALLS" --extcap-interfaces 2>/dev/null | grep -q '^interface'; then
  QT_QPA_PLATFORM=offscreen "$DUMPCALLS" --extcap-interfaces 2>/dev/null
  log "OK - open Stratoshark and pick an interface to start capturing."
else
  die "still no interfaces; is the scap module loaded? (sudo modprobe scap)"
fi
