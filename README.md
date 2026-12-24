# Root My Android's Kernel Recipes

[![CI](https://github.com/nyusternie/rootmyandroid-kernels/actions/workflows/ci.yml/badge.svg)](https://github.com/nyusternie/rootmyandroid-kernels/actions/workflows/ci.yml)
[![codecov](https://codecov.io/gh/nyusternie/rootmyandroid-kernels/graph/badge.svg)](https://codecov.io/gh/nyusternie/rootmyandroid-kernels)

Maintained, tested, turnkey kernel builds for Android devices the
industry abandoned — KernelSU-integrated, security-patched past the
vendor's last day. This repo carries the **recipes**: scripts, config
fragments, patches, pins, manifests, and the build book. No binaries,
no kernel trees in git — sources are fetched into workdirs, artifacts
ship via GitHub Releases (tag-linked, SHA256SUMS-attached).

The design of record lives in the admin repo:
`rootmyandroid-admin/docs/KERNEL-PIPELINE-PLAN-2026-12-23.md`.
The owner rulings that shape this tree:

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
| redfin (Pixel 5) | `android-msm-redfin-4.19-android11-qpr1` @ `11b713b` | 4.19 | **v0.1.0 attempt 1**: kernel BUILT (KernelSU v0.9.5 verified in-binary), packaged, flashed — boot bring-up in progress; stock rescue proven live. Log: `devices/redfin/BUILD-LOG.md` |

## Layout

```
devices/<device>/   per-device dossier: source pins, config fragments,
                    patches, build logs, test records
tools/              fetch.sh / integrate.sh / build.sh / package.sh +
                    mkbootimg-v3.py — the pipeline stages (§5 of the plan)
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
- `tools/container/host-setup-quasar.sh` provisions the build host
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
