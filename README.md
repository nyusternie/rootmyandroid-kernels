# rootmyandroid-kernels — RootMyAndroid's maintained kernel recipes

The design of record lives in the admin repo:
`rootmyandroid-admin/docs/KERNEL-PIPELINE-PLAN-2026-12-23.md`.
The owner rulings that shape this tree:

1. **RECIPES ONLY — no binaries, no kernel trees in git** (owner order
   2026-12-23: "I WILL NOT STORE FULL BINARY FILES IN OUR REPO").
   This repo (renamed from `rma-kernels` per the owner's family-consistency order 2026-12-23) carries the thin overlay: scripts, config fragments,
   patches, pins, manifests, build book. Sources are FETCHED into
   workdirs (never committed); artifacts ship via **GitHub Releases**
   (tag-linked, SHA256SUMS-attached — outside the git tree).
2. First device: **Pixel 5 (redfin)** — pre-GKI, kernel 4.19, fully
   orphaned (Google's last kernel: 4.19.278, Nov 2023; upstream 4.19.y
   EOL Dec 2024, final patch 4.19.325). We inherit the maintenance.
3. KernelSU integration on non-GKI = **v0.9.5, pinned** (their v1.0+
   dropped non-GKI support — verified against their docs 2026-12-23).

## Layout

```
devices/<device>/   per-device dossier: source pins, config fragments,
                    mkbootimg args, test logs
tools/              fetch.sh / integrate.sh / build.sh / package.sh —
                    the pipeline stages (§5 of the plan)
kernel-su/          the KernelSU pin record
docs/               the build book (feeds the public /kernels pages)
work/               (gitignored) fetched sources + build output
```

## GPL discipline

Kernel sources: GPLv2 (with Android exceptions). KernelSU: **GPL-3.0**
(repo LICENSE verified at tag v0.9.5). We ship binaries ⇒ the
corresponding source offer = this repo's recipes + the pinned
upstream tree + our patches. Every release manifest names every
ingredient (source commit, KernelSU tag, config hash, toolchain).
