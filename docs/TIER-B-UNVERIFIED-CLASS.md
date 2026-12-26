# The Tier B "Built-Unverified" Release Class — the fleet expansion contract

**Status: design of record, 2026-12-26.** Owner-approved direction: the
kernel pipeline scales beyond devices we physically own. This document
defines the two release classes, the entry prerequisites, the honesty
rules, and the promotion path. It is the public contract — the community
reads this to know exactly what an "unverified" release means and what
they owe back.

---

## 1. The two classes

| | **Tier A — hardware-verified** | **Tier B — built-unverified** |
|---|---|---|
| Physical device in our hands | Yes | No |
| Build provenance | Full recipe (source pin + config + patches) | Identical recipe discipline |
| Boot verified on hardware | Yes — by us, owner-eyeballed | **No** — by design |
| Vendor modules verified | Yes (e.g. wlan loads) | Community reports |
| KernelSU pairing verified | Yes (manager shows Working) | Community reports |
| Release label | `tested-on-hardware` | **`UNVERIFIED` — prominent, first line |
| Rescue path | Our staged stock image | Published stock-reimage recipe |

Both tiers share the same pipeline, the same recipe-only law (every
build reproducible from the tracked recipe, nothing hand-carried), and
the same compose tooling.

## 2. Entry prerequisites for a Tier B device

A device may enter the queue only when ALL of these hold:

1. **Public kernel sources** — an AOSP `android-msm-<board>` tag, or the
   OEM's GPL source release, fetchable at a pinned commit (the recipe's
   `source.pin`). No pinned source = no entry, no exceptions.
2. **Public stock boot/dtbo artifacts** — official factory images or
   full OTAs (the OEM's own distribution; archive mirrors of official
   images are acceptable provenance). The stock boot image is required
   for: the kernel banner (the vermagic string), the ramdisk, the dtb,
   and the boot-header format our composer must replicate.
3. **Boot-header format support** — our compose tooling supports the
   image format the device ships (currently: v0/v1 (legacy), v2
   (crosshatch class), v3 (redfin class)). A new header class = a new
   composer, verified by a byte-identical roundtrip against the stock
   image BEFORE any of our kernels are composed through it.
4. **A written recipe** — `devices/<device>/` carrying `source.pin`,
   `device.md` (quirks, toolchain, invocation of record), the config
   fragments, and the patches. The recipe is the product; the binary is
   its output.

## 3. Release requirements for Tier B artifacts

Every UNVERIFIED release must carry, visibly, before any download link:

1. **The label**: "UNVERIFIED — built from the pinned recipe; never
   booted on hardware by us. Flash only if you can rescue."
2. **The rescue recipe**: how to return to full stock (fastboot reflash
   of the stock boot image, the A/B slot note, and the
   never-relock-with-a-custom-kernel warning).
3. **The prerequisites**: unlocked bootloader (and the fact that
   unlocking wipes), the exact firmware version the recipe was built
   against (the vermagic match matters — vendor module compatibility is
   string-typed).
4. **The report-back ask**: booted? wlan/modules loaded? KSU manager
   status? One paragraph in the release issue. Reports are how an
   UNVERIFIED release earns promotion.

We never present Tier B artifacts as tested. We never label them with
language that implies verification we did not do. No future-tense
claims about support status.

## 4. The promotion path (Tier B → Tier A)

An UNVERIFIED release is promoted to tested-on-hardware when:

- A credible community report confirms boot + basic hardware (display,
  USB, wlan), **or** we acquire the device and verify ourselves; and
- the KSU pairing is confirmed (manager shows Working); and
- the confirmation is recorded in the device's BUILD-LOG.

The promotion is a label change plus a re-release note — the artifact
itself does not change, only the evidence attached to it.

## 5. The queue intake

The queue is the repo's **GitHub issues**. Any community member may
open one; our Resident Guru agent (The Elder) files them from demand
analysis. The issue template:

```
Device: <marketing name> (codename, board)
Kernel: <version, e.g. 4.9.270> — pre-GKI? EOL status
Sources: <AOSP tag or OEM release URL + commit>
Stock images: <official factory/OTA route>
Demand evidence: <links/threads/counts — no private data, ever>
Proposed tier: B (unverified build)
```

Entries are triaged by demand + source quality; the owner approves
every build that fires. Demand evidence in issues must be public
information only — our internal funnel data informs our own triage but
never pastes customer-identifying detail into a public issue.

## 6. Scope guard

Tier B never applies to: devices whose stock images are not publicly
redistributable-provenance; devices where the unlock path is
undocumented or carrier-locked (no rescue = no release); and any build
that skips the recipe discipline. The fastest way to kill this program
would be one bricked phone from a sloppy artifact — the rules above
are the containment.
