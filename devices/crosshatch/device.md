# crosshatch — Pixel 3 (blueline) / Pixel 3 XL (crosshatch)

Device #2 of the rootmyandroid-kernels pipeline — the repeatability
proof for everything the redfin lane established.

## Facts

- SoC: Qualcomm SDM845. Security chip: Google Titan M (the Pixel 3
  was the FIRST Titan M phone).
- Kernel: 4.9 (the msm crosshatch tree). Last OS: Android 12 — the
  final source branch is `android-msm-crosshatch-4.9-android12`
  (commit `862f51ba…`, verified via ls-remote 2026-12-26; no later
  branch exists).
- Boot format (VERIFY when the phone connects): the 2018 launch
  device → the classic SINGLE boot.img (no vendor_boot, no dynamic
  partitions — those arrived with Android 10 launch devices), dtbo
  partition present. The 4.9 qcom dtb style (appended vs dtbo) is a
  tree question — read `arch/arm64/boot/dts/qcom/` + the defconfig
  once the source is fetched.
- Bootloader: unlocked required (the same `fastboot flashing
  unlock` class). AVB present (vbmeta partition, same class as
  redfin).

## The hide-root tier table (the theory test this device exists for)

| Tier | What the app/Play does | Kernel root (ours) | Naive (Magisk-on-stock, hidden) |
|---|---|---|---|
| 1 | Build fingerprint / basic root detection | passes | passes |
| 2 | Software attestation (Play Integrity MEETS_BASIC/DEVICE heuristics) | passes | passes (hides) |
| 3 | HARDWARE attestation — Titan M signs the verified-boot state of the bootloader | **unpassable by ANY method** (unlocked bootloader = signed into the attestation) | unpassable |

**The Titan M hardware-attests the UNLOCKED bootloader state —
tier-3 apps are unpassable by ANY method, ours or anyone's.** Kernel
root beats naive for tier-1/2 (nothing to hide — no boot fingerprints
altered). THE OWNER'S APP LIST = OPEN: which apps actually matter
decides the winnability verdict (banked 2026-12-23; ask first).

## Standing laws (all inherited from redfin, all binding)

- NEVER relock the bootloader with a custom kernel (the AVB brick).
- The MRPROPER law; the kernel-ID verification gate (uname stamp
  before trusting any test); the dbg-prints-in-open-paths ban.
- The stock boot image gets extracted + staged as the rescue BEFORE
  any flash (the redfin recipe: exec-out dd, truncate stderr tail).
- vbmeta tampering (flags=3) = a FAILED BOOT on this bootloader
  class + the sticky-BCB/misc recovery loop (cure: stock reflash +
  `fastboot erase misc` + `set_active`). Do not repeat the lane.
- Binaries never in this repo (Releases only); recipes only.

## KernelSU on 4.9 (the integration class question — ANSWERED)

The vehicle = the **KSU-Next `legacy` branch** (the live non-GKI lane:
the manual-hooks + compat/ class, actively maintained — the same
class that works on redfin 4.19). The -legacy tag line ends at
v3.2.0-legacy; the live `legacy` BRANCH carries the fixes (recent
commits = manual-hook compile fixes for CONFIG_KSU_KPROBES_HOOK /
the hook manager). 4.9 < 5.9 → the path_umount backport applies
(the same class the redfin lane knows). The Evo oracle's in-tree
KernelSU-Next dir = UNWIRED (zero references outside its own dir —
their kernel ships without KSU; a dead end for integration reading,
kept as the qcacld source + the build.config oracle). NOTE: the
repo's kernel-su/PIN.md (the original KernelSU v0.9.5 plan-stage
record) = STALE vs the redfin as-built (KernelSU-Next class) —
reconcile the PIN.md with the integrate.sh reality in the next
pipeline pass.

## The build recipe of record (2026-12-26, live-verified through the LTO link)

The 4.9 tree is NOT the redfin build.sh class — LLVM=1 does not exist
on 4.9; the invocation = the tree's own build.config env + these
live-paid additions (every quirk hit + solved on the real build):

```
make ARCH=arm64 CC=clang CROSS_COMPILE=aarch64-linux-android- \
     CROSS_COMPILE_ARM32=arm-linux-androideabi- \
     CLANG_TRIPLE=aarch64-linux-gnu- \
     KCFLAGS="<the camera -I union — every dir with headers under
               drivers/media/platform/msm/camera> \
              -I<src>/drivers/clk/qcom/mdss -I<src>/drivers/gpu/msm \
              -I<src>/drivers/thermal" \
     -j2 Image.gz
```
with the container env `LD_LIBRARY_PATH=/opt/tc/clang/lib64`
(the LTO ld.gold plugin — LLVMgold.so). The quirks in full:
1. `CROSS_COMPILE_ARM32` is REQUIRED (the 4.9 arm64 Makefile
   hard-stops without it; the compat vDSO is the stock shape).
2. The mdss/gpu trace headers need the -I entries (the 4.9's
   TRACE_INCLUDE_PATH `.` + the angled include = the -I resolution
   class; this kbuild passes NO -I$(obj)).
3. The camera tree's circular cross-dir quoted includes need the
   full -I union (53 dirs; the generator = find + ls *.h).
4. thermal_core.c's `<../base/base.h` (the old gcc-ism) needs
   -I<srctree>/drivers/thermal.
5. The LTO link needs LD_LIBRARY_PATH for LLVMgold.so.
6. `dtc` + `mkdtimg` are NOT in the container or on the host:
   dtc = the Google prebuilt (prebuilts/misc via the gitiles
   +archive tarball) bind-mounted; mkdtimg = libufdt's
   mkdtboimg.py (python3, host-side — the C tool's libacpi.h
   dependency made the compile a rabbit hole; the python tool is
   the Evo oracle's own solution): `python3 …/mkdtboimg.py
   cfg_create arch/arm64/boot/dtbo.img arch/arm64/boot/dts/
   dtboimg.cfg` (run from the src root — the cfg paths are
   root-relative; NO --align flag exists on cfg_create).
7. NEVER run two containers on the same tree (the concurrent-LTO
   corruption window — caught + killed live 2026-12-26).
8. The detached-launch pattern: the nohup'd docker run survives the
   ssh kill, but ALWAYS verify `docker ps --filter ancestor=`
   before re-firing (the stale-container class).

## State

- 2026-12-26: BOTH sources cloned + verified on the build host
  (kernel 1,017 MB @ 862f51ba; msm-extra @ 11cdada7 for the wlan).
  The tree facts are ALL banked in source.pin (the toolchain oracle:
  clang-r416183b + the GCC-4.9 binutils = ALREADY IN OUR CONTAINER
  from the redfin lane — the container is reusable as-is; the
  targets: Image.gz/lz4 + dtbo.img + the appended dtb; the wlan.ko
  = the separate msm-extra source, the vermagic trap applies).
  Recipe skeleton only — no build, no flash. Phone NOT connected;
  the first phone-contact steps: `uname -r` (the banner-commit
  re-pin) + bootloader state + the stock boot/dtbo extraction
  (the rescue + the boot-header receipt) + the owner's app list.

## KSU integration — the 4.9 recipe of record (2026-12-26, BUILD-3/4 era)

- The vehicle: KSU-Next v3.4.0-legacy-pixel5 @ 8869bd768d66 (the pinned
  commit, same as redfin). Manual hooks (CONFIG_KSU_MANUAL_HOOK=y; the
  kprobes + syscall-table hooks OFF — the same fragment as redfin's).
- The recipe = patches-next/0001-0008 + 0010 (0009 = the TEMP
  debug-wire number, retired; see BUILD-LOG for the paid error
  ladder). The 4.9 needs: the header-split shims (0004), the
  KSU compat-layer includes (0005/0006), **the reboot-nr seccomp
  bypass (0007) — Android 12's app seccomp blocks the reboot syscall
  that the KSU driver-install rides (A13 allows it); without 0007 the
  manager shows "Unsupported | Not integrated" and the ksud logs
  "driver install syscall was blocked by seccomp"** — **the
  kernel_read 4.9-compat completion (0008)**: KSU-Next's newer code
  calls the NEW (4.14+) `kernel_read(file, buf, count, pos)` in four
  places; 4.9's prototype is `kernel_read(file, loff_t offset, char
  *addr, size_t count)` — the calls type-confuse (buffer→offset,
  size→buffer), compile with pointer↔integer warnings, and read
  garbage: the APK EOCD search scans uninitialized memory → the
  manager signature verdicts 0 → "Unsupported | Not integrated"
  EVEN WITH 0007 in. 0008 routes the four sites (apk_sign.c EOCD,
  throne_tracker.c packages.list reader ×2, ksud_integration.c
  module rc) through ksu_kernel_read_compat — and **THE 4.9-FBE
  SESSION-Keyring FIX (0010)**: the Pixel 3 is FBE-encrypted and
  the 4.9 fscrypt master-key lookup runs request_key() against the
  CALLER'S KEYRING CHAIN; ksu_cred (kernel-thread-derived) has NO
  session keyring → every APK open in the throne scan fails
  `-ENOKEY` (-126) → verdict=0 forever. 0010 borrows PID 1's
  session keyring into ksu_cred (cmpxchg-publish, idempotent).
  One of the very few 4.9+FBE devices (4.19 = fscrypt-v2,
  cred-independent; other 4.9s = FDE) — upstream has no answer.
- THE 4.9 SWEEP LAW: after any KSU source refresh, run
  `grep -rn "kernel_read(\|kernel_write(" <src>/KernelSU-Next/kernel/ |
  grep -v ksu_kernel | grep -v probe_kernel_write` — the output must
  show ONLY the shim internals (compat/kernel_compat.c) + comments;
  any direct call left = the type-confusion class.
- The manager: KernelSU_Next_v3.4.2_33355-release.apk (the release
  asset; the same APK pairs on redfin/A13).
- The compose: tools/mkbootimg-v2.py (the CLEAN cmdline carries — the
  buildvariant=userdebug drop is the compose default, d69c801).
- THE KCFLAGS LAW: the resume/loop invocation must pass the IDENTICAL
  literal KCFLAGS as the original build ("$(cat cam-iflags.txt) +
  -I/src/drivers/clk/qcom/mdss -I/src/drivers/gpu/msm
  -I/src/drivers/thermal") — Kbuild's if_changed stores the exact
  command per object; any delta = a rebuild wave.
- THE VERSION-PIN LAW (the release rider): the build invocation
  carries `KSU_VERSION_OVERRIDE=33306` +
  `KSU_VERSION_TAG_OVERRIDE=v3.4.0-legacy-pixel5` (consumed by the
  $NEXT kernel/Kbuild:106-121 — the redfin build.sh:76-77 class).
  Without them the manager reads back v0.0.0 (30290-5): functional
  (UAPI matches) but wrong metadata — the version comes from the
  recipe, never git history.
- THE MINT-DISEASE LAW: a tracked-patch mint NEVER runs `git diff`
  on a dirty tree — it captures foreign uncommitted state (0006
  once carried integrate's own disable + 0002 + 0005; 0001 carried
  the Makefile wiring integrate.sh owns). The discipline: commit the
  base temp → apply the payload → diff → reset; or whole-file-section
  surgery leaving the other hunks machine-counted.
- THE FPUT LAW (4.9, paid 2027-01-01): bootanim_redirect.c calls
  fput() — on 4.9 it lives in <linux/file.h> (4.19 reaches it via
  fs.h). The fix once existed only as an in-tree edit while patch
  0012 shipped the bug; the pristine-fetch integrate re-applied the
  buggy patch and the driver's PHASE-1 compile caught it
  (`implicit declaration of 'fput'`). 0012 now carries the include;
  0014's hunk-1 context carries the line too.
- THE CHAIN-WHOLE LAW (born 2027-01-01): the patch chain is a
  sequence-sensitive whole — editing an early patch (0012) can break
  a later patch's context (0014's fcntl.h+fs.h adjacency). ANY patch
  edit re-runs the full pristine-fetch integrate. And apply-green ≠
  compile-green: the integrate gate proves application only; the
  recipe-repair ritual adds a targeted KSU-object compile before a
  build slot burns.
- 0010-next-fbe-session-keyring is COMMITTED (2027-01-01) — it once
  existed only as an untracked file on the build host, never in the
  repo: the chain applied 13 patches while the repo carried 12. The
  chain of record: next-repo 0002/0005/0006/0008/0010/0012/0013/0014
  (glob order) + kernel-repo 0001/0003/0004/0007/0011 = 13, all
  pristine-fetch-proven together.
