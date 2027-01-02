#!/usr/bin/env bash
# tools/fetch.sh — stage 1 of the rootmyandroid-kernels pipeline (plan §5).
# Fetches the PINNED upstream source into work/<device>/ (gitignored).
# Never commits the tree; the pin lives in devices/<device>/source.pin.
# Run on the build host inside the build container or with its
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

# Companion overlays (the multi-repo kernel truth: Pixel-era qcom trees
# split the techpacks + module dirs into their own pinned repos — the
# kernel MANIFEST overlays them into the tree; the in-tree stub only
# carries the Image-only build. The modules build needs the real ones.
# devices/$DEVICE/techpacks.pin, one row per repo: relpath|url|branch|commit).
TP="$HERE/devices/$DEVICE/techpacks.pin"
if [ -f "$TP" ]; then
  while IFS='|' read -r REL URL BRANCH COMMIT; do
    case "$REL" in ''|'#'*) continue;; esac
    if [ -d "$WORK/src/$REL/.git" ]; then
      ( cd "$WORK/src/$REL" && [ "$(git rev-parse HEAD)" = "$COMMIT" ] ) \
        || { echo "!! companion $REL drifted from pin $COMMIT" >&2; exit 1; }
    else
      echo ">> cloning companion $REL (branch $BRANCH, pin $COMMIT)"
      git clone --depth 1 --single-branch --branch "$BRANCH" \
        "$URL" "$WORK/src/$REL"
      ( cd "$WORK/src/$REL" && [ "$(git rev-parse HEAD)" = "$COMMIT" ] ) \
        || { echo "!! companion $REL head != pin $COMMIT — repin deliberately" >&2; exit 1; }
    fi
    echo ">> companion $REL at pinned commit $COMMIT ✓"
  done < "$TP"
fi
