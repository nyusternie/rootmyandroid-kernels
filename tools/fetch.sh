#!/usr/bin/env bash
# tools/fetch.sh — stage 1 of the rootmyandroid-kernels pipeline (plan §5).
# Fetches the PINNED upstream source into work/<device>/ (gitignored).
# Never commits the tree; the pin lives in devices/<device>/source.pin.
# Run on the build host (quasar) inside the build container or with its
# toolchain present. Idempotent: an existing fetch at the pinned commit
# is reused.
set -euo pipefail

DEVICE="${1:?usage: fetch.sh <device>}"
HERE="$(cd "$(dirname "$0")/.." && pwd)"
PIN="$HERE/devices/$DEVICE/source.pin"
WORK="$HERE/work/$DEVICE"

# shellcheck disable=SC1090
source "$PIN"

[ -d "$WORK/src/.git" ] || {
  echo ">> cloning $UPSTREAM_URL (branch $UPSTREAM_BRANCH, depth 1)"
  git clone --depth 1 --single-branch \
    --branch "$UPSTREAM_BRANCH" "$UPSTREAM_URL" "$WORK/src"
}

cd "$WORK/src"
ACTUAL="$(git rev-parse HEAD)"
if [ "$ACTUAL" != "$UPSTREAM_COMMIT" ]; then
  echo "!! source.pin expects $UPSTREAM_COMMIT but worktree is at $ACTUAL" >&2
  echo "!! upstream moved or the fetch is stale — repin deliberately" >&2
  exit 1
fi
echo ">> $DEVICE source at pinned commit $UPSTREAM_COMMIT ✓"
