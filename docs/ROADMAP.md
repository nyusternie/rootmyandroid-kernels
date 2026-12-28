# Roadmap — the RMA kernel program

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
