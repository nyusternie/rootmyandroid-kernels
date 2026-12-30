# Release labels — the EXPERIMENTAL law (owner order 2026-12-30)

## The rule

**Any kernel that has not been physically tested on-device carries the
EXPERIMENTAL label.** The label comes off the moment a real device
boots it and the team verifies the result. No exceptions, no guessing.

"Physically tested on-device" means: the kernel was flashed (or
memory-booted for a first pass) on the actual hardware, the device
reached Android, and root (where the build carries KernelSU) was
verified. CI-green builds alone do NOT clear the label.

## The disclaimer (polite — this is the template)

Every EXPERIMENTAL release carries this disclaimer, adapted to the
device, in plain friendly language:

> This kernel is EXPERIMENTAL — fully built by our pipeline, but not
> yet verified by our team on this exact device. Your data is never
> touched: the kernel lives in the boot partition, and the previous
> kernel is always available on the other slot. If anything behaves
> unexpectedly, a power cycle brings you right back. The EXPERIMENTAL
> tag comes off the moment the kernel is verified on real hardware.

## The language law (owner order, verbatim intent)

**NO warnings. NO "bad language". DO NOT scare off the volunteers.**
Never use: brick, brickrisk, danger, you may lose your data, proceed
at your own risk, or any red/alarm styling. The EXPERIMENTAL label is
an honesty mark, not a hazard sign. The rescue story is REAL and is
always the closing line: power cycle → back on the previous kernel,
data untouched.

## Where the label appears

- The GitHub Release title/body (every EXPERIMENTAL release names it).
- The device page in this repo (BUILD-LOG carries the proof state).
- The /kernels site page (the web lane applies the badge + the
  disclaimer block — same wording, no red styling).
- The Resident Gurus' answers (they are trained on the label meaning
  and the rescue story — see the KB entries).

## Current label state

- redfin (Pixel 5): PROVEN — v26.12.26 live on the owner's device.
- crosshatch (Pixel 3): PROVEN — v26.12.27 verified on hardware.
- bluejay (Pixel 6a): **EXPERIMENTAL** — built clean, awaiting its
  first on-device proof (the AVB splice is the remaining prep).
- panther (Pixel 7): future build — will be EXPERIMENTAL until the
  owner's device verifies it.
- Tier-B queue devices (S22, corot, and the GitHub-issue queue):
  EXPERIMENTAL from their first release until proven.
