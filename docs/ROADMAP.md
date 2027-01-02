# Roadmap — the RMA kernel program

## The fleet queue (2027-01-01)

**In flight — the S22 family completion (Samsung, s5e9925):** the
S901B recipe extends to the S22 Ultra (SM-S908B) + the S22+
(S906B). Verified live via samloader: ALL THREE EUX models are on
the SAME OneUI-8 firmware generation (`*XXSPGZK3`) — the same
5.10.237 source pin, toolchain, ABI-gate discipline, and flash
path (Master Key). Per-device work = the stock AP tar (boot image,
ramdisk, dtb, IKCONFIG, vermagic) + the config; the build+gate+
release recipe is the S901B's unchanged.

**On deck — the Xiaomi lane, first device the 12T Pro (diting):**
the next MANUFACTURER lane. Demand-proven (a real, engaged user of
this exact model), the guides/device surfaces already live. It is
a new SoC class (MediaTek Dimensity 9000, HyperOS boot chain) — a
research pass (GPL source availability, the MTK quirks, the
Mi-Unlock ladder) precedes any build, per the S22-lane precedent.

**Parked on flash-days (built + ABI-gated, awaiting devices):**
panther (Pixel 7) + bluejay (Pixel 6a) — the owner's unlock/wipe
decisions, no build work remaining.

**Queued — the catalog adds (owner approvals 2027-01-01, from the
KernelSU unofficially-supported-devices catalog review — 106 entries
parsed; the list itself is archived/dead since KSU v1.0 dropped
non-GKI, which makes the whole segment orphaned ground):**

1. **alioth (Poco F3 / Redmi K40 / Mi 11X) + munch (Poco F4 /
   Redmi K40S) — the strongest pair on the page** (six maintainers
   each ship them — the most-demanded devices in the catalog). Both
   sm8250 / kernel 4.19 = the redfin-proven era; one research pass
   covers the pair. Brand note: Redmi and Poco are Xiaomi's sub-
   brands — Redmi K40 and Poco F3 are the SAME device (one codename,
   one kernel; Redmi = CN market name, Poco = global).
2. **vili (Mi 11T Pro, sm8350, kernel 5.4)** — the last pre-GKI
   generation; two maintainers on the page ship it.
3. **A52s 5G (a52sxq) + A52 4G (a52q) — the Samsung ascendia pair
   (sm7325/sm7125, kernel 5.4)** — queued BEHIND the S22 family
   completion; the A52 line = one of Samsung's best-selling series
   ever; the whole Samsung lane (Knox, AP-tar, Master Key) applies.

All four ride the standard entry gates: the live-source check (the
catalog is archival — linked repos may be dead), pinned sources,
research pass first (the diting Xiaomi research banks the Mi-Unlock
ladder for alioth/munch/vili too), and the Tier-B-unverified class
until each device's first on-device verification.

## Banked tools for stubborn trees (owner order 2027-01-01: "YES! DEFINITELY BANK!")

Two methods from the generic-CI review (the Apache-2.0 reference
action repos; reference-clean, method only — we mint our own):

1. **THE COCCI HOOK-INJECTION FALLBACK CLASS.** When a new tree
   resists per-tree manual-hook patch minting (the Xiaomi lane is the
   named candidate — a new SoC class), the fallback = coccinelle
   SEMANTIC patches: pattern rules that insert the `ksu_handle_*`
   manual-hook calls into any tree, whatever its local shape. The
   reference class (a community action) injects the same 7 call
   sites we hook (fs/exec.c, fs/open.c, fs/stat.c,
   drivers/input/input.c, fs/read_write.c, fs/devpts/inode.c,
   drivers/tty/pty.c) and then RUNS A BUILD-TIME ASSERTION that
   throws when a hook file carries no injected symbol — the
   did-it-land check is the part worth copying as a gate. Contract:
   the pinned per-tree patch set remains the PRIMARY recipe class
   (auditable, pristine-fetch-proven); the cocci route is the
   rescue for trees that defeat minting. We write our own .cocci
   rules — the method is the reference, not the files.

2. **CONFIG-FROM-BOOT (extract-ikconfig).** When a tree ships no
   usable in-tree defconfig, the defconfig can be EXTRACTED from a
   stock boot image (`scripts/extract-ikconfig`, present in most
   trees) — requires the stock kernel to have been built with
   CONFIG_IKCONFIG. Never needed yet (every fleet device ships an
   in-tree config: redbull, b1c1, the GKI/s901b configs); banked
   for exotic future devices — the device-scout law's harder cases.

## The manager absorption (owner ruling 2026-12-27)

**The destination:** the Root My Android mobile app eventually provides
everything we need from the KernelSU manager — module management,
superuser grants, the kernel-status/pairing display — natively. The
standalone KernelSU manager stops being a requirement in the RMA
ecosystem (deprecated for our users; the kernel keeps working, ours
or anyone's manager still pairs).

**The bridge (NOW, ruling in force):** our kernels keep reporting
engine `33306` / UAPI `5` — the numbers the official KernelSU Next
manager APK is compiled to expect. The pairing display reads
`vYY.MM.DD-<device> (33306-5)`: our date-based tag up front, the
engine numbers in parens. Changing the engine numbers before the RMA
app exists would break the official manager for every current user —
so the numbers stay until the app takes over.

**Why this is possible:** the pairing contract is just a protocol.
Our kernels implement the KernelSU supercall ABI themselves (the
manual-hook integration on redfin/crosshatch; the kprobe drop-in on
the GKI/bluejay class) — the manager is one
client of that protocol. The RMA app becomes another client: same
supercalls (version query, module install, grant management), our
own UI, our own versioning, zero dependency on the upstream app.

**The deprecation ladder:**
1. RMA mobile gains a "kernel" surface: status/pairing display,
   superuser grants, module list + install (speaking the supercall
   ABI directly).
2. Our kernels may then report whatever the RMA app expects — the
   engine numbers become RMA-internal metadata.
3. The standalone KernelSU manager = optional, then unnecessary, for
   RMA users.

**Implementation path (owner ruling 2026-12-27, SETTLED — not a
future call): CLEAN-ROOM. No GPL-3.0 code ever enters the RMA
monorepo.** We speak the supercall ABI from our own original
implementation — the ABI is a protocol boundary (and the kernel side
we already build is GPL-2.0 inside our kernel tree). Behavior may be
observed and matched; code is never copied. Same policy as everything
else we ship in the monorepo.

**Precedent in this repo:** the TIER-B unverified-class program
(docs/TIER-B-UNVERIFIED-CLASS.md) is the intake pipeline; the manager
absorption is the product-side counterpart — the RMA ecosystem owning
its whole stack, kernel to app.
