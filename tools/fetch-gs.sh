#!/usr/bin/env bash
# tools/fetch-gs.sh — stage 1 for the GSI/GKI-class devices (bluejay-
# class: manifest-driven workspaces). The old fetch.sh (single-repo
# msm clones) does NOT apply to these.
#
# Usage:  fetch-gs.sh <device>        # e.g. bluejay
# Run on the BUILD HOST (repo + git needed). Idempotent-ish: an
# existing initialized workspace is re-synced; the manifest commit
# is verified against the pin after sync.
set -euo pipefail

DEVICE="${1:?usage: fetch-gs.sh <device>}"
HERE="$(cd "$(dirname "$0")/.." && pwd)"
PIN="$HERE/devices/$DEVICE/source.pin"
WORK="$HERE/work/$DEVICE"

# shellcheck disable=SC1090
source "$PIN"

[ -d "$WORK/kernel" ] || mkdir -p "$WORK/kernel"
cd "$WORK/kernel"

if [ ! -d ".repo" ]; then
  echo ">> repo init -u $MANIFEST_URL -b $MANIFEST_BRANCH"
  # --depth=1: the full-history gs-class sync = 40G+ (the quasar
  # ENOSPC lesson, 2026-12-27); shallow = ~1/3 the size.
  repo init -u "$MANIFEST_URL" -b "$MANIFEST_BRANCH" --depth=1
fi

echo ">> repo sync (82-project class; this is the long step)"
repo sync -c --no-tags -j4

ACTUAL="$(cd .repo/manifests && git rev-parse HEAD)"
if [ -z "$MANIFEST_COMMIT" ]; then
  echo ">> RECORD MODE (the pin is empty by design — pin post-sync):"
  echo ">>   MANIFEST_COMMIT=$ACTUAL"
  echo ">> write it into devices/$DEVICE/source.pin, then re-run to verify."
elif [ "$ACTUAL" != "$MANIFEST_COMMIT" ]; then
  echo "!! source.pin expects manifest $MANIFEST_COMMIT" >&2
  echo "!! but the synced manifest is $ACTUAL — the branch moved." >&2
  echo "!! repin deliberately (the record: $MANIFEST_BRANCH)." >&2
  exit 1
fi
echo ">> $DEVICE workspace at pinned manifest $MANIFEST_COMMIT ✓"

# The device-repo tip check (the belt-and-suspenders per-project pin).
DEV_TIP="$(cd private/devices/google/"$DEVICE" 2>/dev/null && git rev-parse HEAD || true)"
if [ -n "$DEV_TIP" ] && [ -n "$DEVICE_REPO_COMMIT" ] && [ "$DEV_TIP" != "$DEVICE_REPO_COMMIT" ]; then
  echo "!! device repo tip $DEV_TIP != pin $DEVICE_REPO_COMMIT" >&2
  echo "!! (the branch moved past the pin — repin deliberately)" >&2
  exit 1
fi
echo ">> device repo at $DEVICE_REPO_COMMIT ✓"
echo ">> build entry: $BUILD_ENTRY (run it at the workspace root)"
