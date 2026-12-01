#!/usr/bin/env bash
#
# build.sh - build Stratoshark (Linux) from the upstream Wireshark source tree.
#
# Stratoshark is a sibling of Wireshark for analyzing system calls and logs.
# Upstream only ships Windows/macOS binaries, so on Linux it must be compiled
# from source. This script pins a specific upstream tag, configures it with the
# Stratoshark options, builds it, and produces a portable tree in dist/.
#
# Tested on Arch Linux / EndeavourOS with the packages listed in README.md.
#
set -euo pipefail

# ---------------------------------------------------------------------------
# Configuration (override via environment variables)
# ---------------------------------------------------------------------------
STRATOSHARK_TAG="${STRATOSHARK_TAG:-ssv1.0.0rc2}"
WS_REPO="${WS_REPO:-https://gitlab.com/wireshark/wireshark.git}"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC_DIR="${SRC_DIR:-$ROOT_DIR/.build/wireshark}"
BUILD_DIR="${BUILD_DIR:-$ROOT_DIR/.build/build}"
DIST_DIR="${DIST_DIR:-$ROOT_DIR/dist}"
JOBS="${JOBS:-$(nproc)}"

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------
log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }

require() {
  command -v "$1" >/dev/null 2>&1 || die "missing required command: $1"
}

usage() {
  cat <<EOF
Usage: ./build.sh [options]

Options:
  -t, --tag TAG       Upstream Stratoshark tag to build (default: $STRATOSHARK_TAG)
  -j, --jobs N        Parallel build jobs (default: nproc = $JOBS)
  -c, --clean         Remove previous source and build trees before starting
  -d, --dist          Only (re)package the existing build into dist/ (no compile)
  -h, --help          Show this help

Environment overrides: SRC_DIR, BUILD_DIR, DIST_DIR, JOBS, STRATOSHARK_TAG, WS_REPO
EOF
}

CLEAN=0
DIST_ONLY=0
while [ $# -gt 0 ]; do
  case "$1" in
    -t|--tag)  STRATOSHARK_TAG="$2"; shift 2 ;;
    -j|--jobs) JOBS="$2"; shift 2 ;;
    -c|--clean) CLEAN=1; shift ;;
    -d|--dist) DIST_ONLY=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) die "unknown option: $1 (see --help)" ;;
  esac
done

# ---------------------------------------------------------------------------
# Package the built tree into dist/
# ---------------------------------------------------------------------------
package() {
  local run_dir="$BUILD_DIR/run"
  [ -x "$run_dir/stratoshark" ] || die "no build found at $run_dir (run without -d first)"

  local name="stratoshark-${STRATOSHARK_TAG}-linux-x86_64"
  local out="$DIST_DIR/$name"

  log "Packaging portable tree -> $out"
  rm -rf "$out"
  mkdir -p "$DIST_DIR"
  cp -a "$run_dir" "$out"

  # Sanity check: the binary must at least report its version from the copy.
  if QT_QPA_PLATFORM=offscreen "$out/stratoshark" --version >/dev/null 2>&1; then
    log "Verified: $(QT_QPA_PLATFORM=offscreen "$out/stratoshark" --version | head -1)"
  else
    warn "binary did not report a version from the packaged tree (Qt/display issue?)"
  fi

  ( cd "$DIST_DIR" && tar -czf "$name.tar.gz" "$name" )
  log "Tarball: $DIST_DIR/$name.tar.gz"
  du -sh "$out" "$DIST_DIR/$name.tar.gz" 2>/dev/null || true
}

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------
if [ "$DIST_ONLY" -eq 1 ]; then
  package
  exit 0
fi

require git
require cmake
require ninja

if [ "$CLEAN" -eq 1 ]; then
  log "Cleaning source and build trees"
  rm -rf "$SRC_DIR" "$BUILD_DIR"
fi

# 1. Fetch the pinned upstream tag (shallow).
if [ -d "$SRC_DIR/.git" ]; then
  log "Updating existing source in $SRC_DIR"
  git -C "$SRC_DIR" fetch --depth 1 origin "refs/tags/${STRATOSHARK_TAG}:refs/tags/${STRATOSHARK_TAG}" || true
  git -C "$SRC_DIR" checkout -q "$STRATOSHARK_TAG"
else
  log "Cloning ${WS_REPO} (tag ${STRATOSHARK_TAG})"
  mkdir -p "$(dirname "$SRC_DIR")"
  git clone --depth 1 --branch "$STRATOSHARK_TAG" "$WS_REPO" "$SRC_DIR"
fi

# 2. Configure.
log "Configuring (tag ${STRATOSHARK_TAG})"
cmake -S "$SRC_DIR" -B "$BUILD_DIR" -GNinja \
  -DCMAKE_BUILD_TYPE=Release \
  -DBUILD_stratoshark=ON \
  -DBUILD_falcodump=ON \
  -DBUILD_dumpcalls=ON

# 3. Build.
log "Building with $JOBS job(s)"
ninja -C "$BUILD_DIR" -j "$JOBS"

# 4. Package.
package

log "Done. Run it with:"
printf '    QT_QPA_PLATFORM=xcb %s/stratoshark-*.tar.gz  # extract, then ./stratoshark\n' "$DIST_DIR"
