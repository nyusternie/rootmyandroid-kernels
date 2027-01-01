# Root My Android's Kernel Recipes

[![CI](https://github.com/nyusternie/rootmyandroid-kernels/actions/workflows/ci.yml/badge.svg)](https://github.com/nyusternie/rootmyandroid-kernels/actions/workflows/ci.yml)
[![coverage](https://raw.githubusercontent.com/nyusternie/rootmyandroid-kernels/badges/coverage.svg)](https://github.com/nyusternie/rootmyandroid-kernels/blob/main/tests/)

Maintained, tested, turnkey kernel builds for Android devices the
industry abandoned — KernelSU-integrated, security-patched past the
vendor's last day. This repo carries the **recipes**: scripts, config
fragments, patches, pins, manifests, and the build book (`docs/`).
No binaries, no kernel trees in git — sources are fetched into
workdirs, artifacts ship via GitHub Releases (tag-linked,
SHA256SUMS-attached).

1. **RECIPES ONLY — no binaries, no kernel trees in git** (owner order
   2026-12-23: "I WILL NOT STORE FULL BINARY FILES IN OUR REPO").
   This repo (renamed from `rma-kernels` per the owner's family-consistency order 2026-12-23) carries the thin overlay. 
2. First device: **Pixel 5 (redfin)** — pre-GKI, kernel 4.19, fully
   orphaned (Google's last kernel: 4.19.278, Nov 2023; upstream 4.19.y
   EOL Dec 2024, final patch 4.19.325). We inherit the maintenance.
3. KernelSU integration on non-GKI = **v0.9.5, pinned** (their v1.0+
   dropped non-GKI support — verified against their docs 2026-12-23).

## The pipeline

```
fetch.sh <device>      source → work/<device>/src   (pin-verified)
integrate.sh <device>  KernelSU + tracked patches   (idempotent)
build.sh <device>      containerized kernel build   (Image + config hash)
package.sh <device>    boot.img compose             (validated composer)
```

One command per stage, reproducible from a clean checkout. The
composer self-validates against the stock boot image byte-identically
before it ever composes ours (`tools/mkbootimg-v3.py`).

## Device status

| Device | Source pin | Kernel | State |
|---|---|---|---|
| redfin (Pixel 5) | `android-msm-redfin-4.19-android14-release` @ `7b0944645172` | 4.19 | **v26.12.26 LIVE** — permanently rooted on our kernel (permanently-flashed, dual-reboot verified, the branded boot module). Log: `devices/redfin/BUILD-LOG.md` |
| crosshatch (Pixel 3) | `android-msm-crosshatch-4.9-android12` @ `862f51ba` | 4.9 | **v26.12.27 LIVE** — built + KSU-Next-paired + root-proven on device. Log: `devices/crosshatch/BUILD-LOG.md` |
| panther (Pixel 7) | `android13-5.10-panther` (GKI class) | 5.10 | **v26.12.31 EXPERIMENTAL LIVE** — built + ABI-gated, not yet booted on a device. Log: `devices/panther/` |
| bluejay (Pixel 6a) | `android13-5.10-bluejay` (GKI class) | 5.10 | **v26.12.31 EXPERIMENTAL LIVE** — built + ABI-gated, not yet booted on a device. Log: `devices/bluejay/` |
| s901b (Galaxy S22, Exynos) | WildKernels `SM-S908B-Oneui8` @ `55f35ada87e3` | 5.10.237 | **v27.01.01 EXPERIMENTAL LIVE** — the first Samsung lane: KSU kernel built, ABI gate PASS (333 stock modules / 17,247 import-CRCs + the formal baseline parity), boot v4 composed; released 2027-01-01, never yet booted on a device. Log: `devices/s901b/BUILD-LOG.md` |

The EXPERIMENTAL labels come off at each device's first on-device
verification. `tools/mkbootimg-v3.py` composes the Pixel boot images;
`tools/mkbootimg-v4.py` composes the Samsung v4 class (raw kernel,
byte-identical stock ramdisk, the SEANDROID/AVB tail preserved).

## Layout

```
devices/<device>/   per-device dossier: source pins, config fragments,
                    patches, build logs, test records
tools/              fetch.sh / integrate.sh / build.sh / package.sh +
                    mkbootimg-v3/v4.py — the pipeline stages (§5 of the plan)
kernel-su/          the KernelSU pin record
docs/               the build book (feeds the public /kernels pages)
work/               (gitignored) fetched sources + build output
```

## THE RECIPE-ONLY LAW (owner order 2026-12-23, verbatim:
**"WE ONLY USE RECIPES, NOTHING BY-HAND"**)

Every change to build state — source-tree fixes, host provisioning,
toolchain, config — ships as a TRACKED recipe artifact in this repo
(a patch in `devices/<device>/patches/`, a script in `tools/`, a pin,
a Dockerfile) and is applied by the pipeline, never by hand on a
workdir or host. A hand-edit is a bug: if the build needs it, it
exists as a recipe first. Enforcement is structural:
- `tools/integrate.sh` auto-applies `devices/<device>/patches/*.patch`
  (idempotent; drifted trees fail loudly instead of silently building)
- `tools/container/host-setup.sh` provisions the build host
  (swap, clone, image) — the host itself has no by-hand state
- `work/` is gitignored and DISPOSABLE: `fetch.sh` + `integrate.sh`
  must reproduce a working build tree from a clean checkout — the
  reproducibility test after every recipe change

## Testing

`tests/` holds the unit suite (the composer, anchored to the
live-parsed stock image fields); CI gates every push with the shell
syntax check on every recipe script, the python compile gate, and the
unit tests with coverage. Kernel bring-up verification (the §6
protocol of the plan) runs on hardware — see the device build logs.

## GPL discipline

Kernel sources: GPLv2 (with Android exceptions). KernelSU: **GPL-3.0**
(repo LICENSE verified at tag v0.9.5). We ship binaries ⇒ the
corresponding source offer = this repo's recipes + the pinned
upstream tree + our patches. Every release manifest names every
ingredient (source commit, KernelSU tag, config hash, toolchain).
