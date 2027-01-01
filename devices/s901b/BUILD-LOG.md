# SM-S901B BUILD LOG

## BUILD-1 — the virgin stock-identical baseline (2026-12-31)
Config = the IKCONFIG extraction verbatim + the vermagic bake +
the whitelist repoint. Error ladder (all banked in the recipe):
1. `CONFIG_UNUSED_KSYMS_WHITELIST` pointed at Samsung's internal
   build-host path → GEN autoksyms died. Fix: repoint at the tree's
   own `/src/gki/abi_symbollist.raw` (stock trim preserved).
2. `TARGET_SOC` unset → ufs-vs-mmio.h not found (the -I env class).
3. max77705C_pass2_extra1.h missing from the OneUI-8 drop →
   transplant from the 15-drop (patches/0001).
4. kernel.release gained a trailing "+" (the dirty-tree append) →
   the LOCALVERSION= law.
RESULT: Image 34,779,648 B, 336 .ko, Module.symvers 9,794 lines,
kernel.release + vermagic EXACT stock.

## THE ABI GATE — first live proof (BUILD-1)
tools/abi-gate.py: 333 stock modules / 17,247 import-CRCs ALL
MATCHING. LESSON: the first run printed "0 import-CRCs checked" =
VACUOUS (kmod 31 emits TAB-separated dump lines; the comma-only
parser checked nothing). A gate run with 0 checks = not a proof.
Parser fixed (both separators).

## BUILD-2 — the KSU kernel of record (2027-01-01)
KernelSU-Next @ b0eef84d, kprobe class, built-in; the Samsung
security family OFF (the milxnaq class — module-invisible, see
device.md). The GAF trap (PROCA_GKI_10 child drop) + the LEGO
descent law: banked in device.md.
- KSU compiled clean: preinit/runner.elf + blob.o + built-in.a,
  version 33806 (30000 + rev-list @ pin).
- EXIT-0: Image 34,845,184 B (+65,536 vs stock), 336 .ko,
  kernel.release EXACT stock string.
- THE GATE: PASS — 333 modules, 17,247 import-CRCs all matching.
- THE VERMAGIC on our built module = byte-identical to stock.
- BASELINE-LOSS LESSON: BUILD-2's mrproper wiped BUILD-1's
  Module.symvers (no backup existed). Proof 2 (the stock-module
  anchor) unaffected; BUILD-1 = a reproducible recipe. THE LAW:
  copy the proof artifacts (symvers/.config/kernel.release/Image)
  to the artifacts dir at EVERY build completion.

## THE COMPOSE (boot image v4 — the format decoded + proven)
- mkbootimg-v4 roundtrip on boot-stock-pgzk3.img: BYTE-IDENTICAL.
- Stock layout: [header 1584][4096 pad][kernel][ramdisk][pad 1pg]
  [SEANDROID page][AVB0-mimic page][zeros][AVBf footer @-64].
  The footer's vbmeta_offset = 16 MiB = INTO the kernel section
  even in stock — Samsung's loader does not chase it.
- compose: our kernel + the stock ramdisk byte-identical + the
  2-page sig zone relocated + the footer byte-identical at the
  fixed end. Verified: kernel section == our Image; ramdisk ==
  stock; header fields byte-identical.

## ARTIFACTS (quasar /root/work/s901b-firmware/artifacts-build2/)
- Image:               c50f1d47a87fd4ad9917042e2662c835b9a4de905420b64413700de0a2248864
- boot-EXPERIMENTAL:   32144608debeef9b24a4a57afbcc2a24ebcf0aed28cf60b966009ee8807fbcee
- Module.symvers:      43fa1af1e3000ac5f12ee0a9ce800a689b74b564c685d7b6205184ab3a04f337

## RELEASE v27.01.01 — STAGED, HELD (the CI-window discipline)
The EXPERIMENTAL release notes live in RELEASE-v27.01.01.md; the
tag push fires the kernels CI — the publish rides the cleared
window with the held commit stack.
