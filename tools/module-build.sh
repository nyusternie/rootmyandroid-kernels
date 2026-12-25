#!/usr/bin/env bash
# Assemble the RMA boot-animation KSU module zip from repo sources.
# Usage: tools/module-build.sh <bootanimation-asset.zip> <output.zip>
# The 9.7MB animation asset lives in the media repo (binaries never in
# this repo); the release zip goes to GitHub Releases only.
set -euo pipefail
ASSET="${1:?usage: module-build.sh <asset.zip> <out.zip>}"
OUT="${2:?usage: module-build.sh <asset.zip> <out.zip>}"
DIR="$(cd "$(dirname "$0")/.." && pwd)/devices/redfin/module"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
install -m 644 "$ASSET" "$TMP/bootanimation.zip"
install -m 644 "$DIR/module.prop" "$TMP/module.prop"
install -m 755 "$DIR/post-fs-data.sh" "$TMP/post-fs-data.sh"
(cd "$TMP" && zip -q -r -X "$OLDPWD/.module-build.zip" module.prop post-fs-data.sh bootanimation.zip)
mv .module-build.zip "$OUT"
echo ">> assembled $OUT (asset $(stat -c %s "$ASSET") bytes)"
