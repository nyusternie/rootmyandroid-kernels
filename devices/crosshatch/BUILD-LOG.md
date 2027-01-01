# crosshatch BUILD-LOG — Pixel 3 (blueline) / Pixel 3 XL (crosshatch)

## 2026-12-26 — BUILD-1: the virgin stock-shape kernel, GREEN END-TO-END

The first crosshatch build of the pipeline. No KSU, no patches — the
b1c1_defconfig verbatim (the full-LTO+CFI stock shape), the tree's own
toolchain pin (clang-r416183b), the virgin rung of the redfin ladder.

**Artifacts:**
- `arch/arm64/boot/Image.gz` — 15,758,134 B, sha256 `6ab02f14ae19b984…`
- `arch/arm64/boot/dtbo.img` — 1,777,664 B, sha256 `7ab15adafc8f001e…`
  (14/14 dtbos packed via libufdt's mkdtboimg.py)
- `vmlinux` — 338,251,440 B (the debug oracle)
- Banner: `Linux version 4.9.270 (root@<container>)` — the android12
  branch base; the scmversion/vermagic rider lands when the phone's
  `uname -r` is read (the stock-string match, the redfin trick).

**The invocation-quirk ladder (all live-paid, all banked in
device.md's build recipe of record):** CROSS_COMPILE_ARM32 (the 4.9
hard-stop) → the mdss/gpu trace -I entries → the camera -I union (53
dirs) → the LLVMgold LD_LIBRARY_PATH → the thermal `<../` -I entry →
dtc (the Google prebuilt via the gitiles +archive) + mkdtimg (the
libufdt mkdtboimg.py, host-side python3 — the C tool's libacpi.h
dependency = a rabbit hole; the python = the Evo oracle's own
solution) → the concurrent-container kill (TWO containers on one tree
= the corruption window, caught live) → the full-LTO link on the
5.8G box (the 4+16G swap absorbed it — ~65 min for the link alone).

**The untouched-stock discriminator for the boot test:** our zip's
parts vs stock (the redfin class); the dtbo.img = ours end-to-end
(the stock dtbo extraction = a phone-contact step for the byte-diff
baseline).

**NEXT (phone-gated):** the stock boot.img extraction (the compose
base + the rescue), the boot-header receipt (2018 device = the v0/v1
era — the mkbootimg adaptation = a pipeline work item), the memory
boot, then the KSU-Next legacy integration rung.

## BUILD-2 — the vermagic kernel — FLASHED + BOOTED + VERIFIED (2026-12-26)

- mrproper full rebuild (frankenbuild law) with `CONFIG_LOCALVERSION="-g862f51bac900-ab7613625"`
  + `LOCALVERSION_AUTO` disabled. Image.gz 15,757,931 B.
- Banner in-binary: `Linux version 4.9.270-g862f51bac900-ab7613625 (root@4adec41294ce)
  (Android (7284624, based on r416183b) clang version 12.0.5 ...) #0 SMP PREEMPT
  Sat Dec 26 01:20:53 UTC 2026`.
- Boot image: v2 compose (ours) = BUILD-2 kernel + stock ramdisk + stock dtb,
  CLEAN cmdline (`buildvariant=userdebug` dropped — Google's own leftover; see
  tools/mkbootimg-v2.py). boot-ours-v0.2.img 30,973,952 B.
- FLASHED to boot_a (slot a active; boot_b = untouched stock fallback).
  First boot: Google animation → G-logo first-boot init → system. Owner-verified.
- LIVE UNAME: `4.9.270-g862f51bac900-ab7613625 #0 SMP PREEMPT Sat Dec 26 01:20:53
  UTC 2026` — our builder stamp, our build date.
- **VENDOR WLAN MODULE LOADED on our kernel (`wlan` 9,609,216 B)** — the vermagic
  gate proven; the exact failure that killed naive builds does not exist here.
- Bootloader unlocked this session (owner-confirmed wallet seeds first; wipe
  accepted). Full pre-wipe backup taken: sdcard + adb backup (SMS/telephony,
  launcher) + app inventory; pipeline artifacts tarballed off-box.

## BUILD-3 → BUILD-4 — the KernelSU integration ladder (2026-12-26, live-paid, all recipe-tracked)

BUILD-3 = the first KSU-integrated kernel (v3.4.0-legacy-pixel5 @
8869bd76, manual hooks): FLASHED + BOOTED + VERIFIED on the phone —
uname `4.9.270-g862f51bac900-ab7613625+ #3 SMP PREEMPT Sat Dec 26
04:23:40 UTC 2026`, the wlan vendor module LOADS, the KSU core init
ran (its /data/adb/ksu dirs created; the welcome strings in-binary).
The manager (KernelSU_Next_v3.4.2_33355-release.apk) showed
"Unsupported | Not integrated" — **ROOT CAUSE FOUND: the transport**.
The ksud installs its driver fd via the REBOOT syscall with magics
(uapi/supercall.h KSU_INSTALL_MAGIC1/2 → our reboot hook); Android
12's app-seccomp BLOCKS the reboot nr (Android 13 allows it — the
same manager paired on the redfin/A13). The ksud log receipt:
"driver install syscall was blocked by seccomp".

**BUILD-4 (in flight at this writing)** = BUILD-3 + 0007: the 4.9's
`__secure_computing()` (kernel/seccomp.c) returns 0 for `__NR_reboot`
— the A13-equivalent policy; the capability gate inside the reboot
path stands (apps keep -EPERM for real reboots).

The full 4.9-integration error ladder, every rung a tracked recipe
patch (patches-next/0001-0007) + the integrate.sh printf backslash
bug (the literal `\$(CONFIG_KSU)` made the descent ifeq never fire —
fixed, kernels commit lineage; the redfin's sed branch was correct):

- 0001: 6-file manual-hooks (calls repositioned AFTER the C90 decl
  blocks — the -Wdeclaration-after-statement wall, paid live twice)
- 0002/0003: the seccomp-ABI carry-over + the 4.9 path_umount backport
- 0004: 11 header-split shims (compiler_types, hex, pgtable, the
  sched/* family, asm/set_memory→cacheflush, uapi mount+sched/types)
- 0005: apk_sign.c + kernel_compat.h (kvmalloc lives in THEIR layer)
- 0006: the char*-typed 4.9 kernel_read/write → the ksu_kernel_*_compat
  wrappers (7 call sites)
- 0007: the reboot-nr seccomp bypass (THE A12 transport unlock)

The .cmd/KCFLAGS discipline (paid 3×): make's if_changed stores the
exact command per object — a KCFLAGS change = a rebuild wave; the
resume-loop must pass the IDENTICAL literal string.

The expected pairing receipt once BUILD-4 boots (the redfin class):
manager "Working — v3.4.0-legacy-pixel5 (33306-5)"; the grant test:
manager grant for com.android.shell → `su -c id` → uid=0(root)
context=u:r:ksu:s0.

## BUILD-5 (0007-v2) + the cold-start chain — the transport is FIXED; the diagnosis narrows to the throne scan (2026-12-26 evening)

- **BUILD-5 FLASHED + TESTED**: `#5 SMP PREEMPT Sat Dec 26 15:24:29`
  (15,822,478 B). THE SECCOMP FIX WORKS: the fresh manager open
  shows the "blocked by seccomp" ksud line **GONE** — the install
  syscall now reaches the kernel hook. Remaining error: "ksuctl
  failed: could not retrieve kernelsu driver fd" (a NEW failure
  class, one layer deeper).
- **THE 0007 LAW (v2, commit 8b15476)**: arm64's syscall entry calls
  `secure_computing(NULL)` (arch/arm64/kernel/ptrace.c) — a bypass
  guarded on `sd &&` NEVER fires on the real path. The bypass must
  sit AFTER `this_syscall = sd ? sd->nr : syscall_get_nr(...)`.
- **The cold-start chain (source-decoded, redfin = the working
  reference)**: the whole ksuctl protocol rides the reboot syscall;
  the fd-install gate = root || is_manager() || allowlist; the
  manager registration = the THRONE TRACKER (packages.list scan →
  is_manager_apk signature verify → ksu_set_manager_appid); the
  built-in cold start primes it via **init's second_stage exec** →
  our fs/exec.c hook → on_post_fs_data → the observer. Full map in
  the admin session bank; the trace points listed below.
- **BUILD-6 (the trace build, TEMPORARY — not recipe)**: a
  diagnostic ring at **/proc/ksu-trace** (readable by adb shell —
  no root needed) wired at: kernelsu_init, on_post_fs_data entry +
  ksud presence, on_boot_completed, the throne scan start + the
  packages.list open + every APK candidate verdict, and the install
  gate's uid/allowed decision. After the flash: `adb shell cat
  /proc/ksu-trace` names the failing link outright.
  **REVERT the trace wires after the diagnosis** (the recipe =
  0001-0007 + the config fragment; the trace = a debug artifact).
- The prime suspects the chain names: the 0005/0006 compat in
  apk_sign.c (the 4.9 char*-typed kernel_read/write on the APK
  signature path), the second_stage argv check, the packages.list
  read with the forged cred.

## BUILD-6 (the ring build) flashed — the user-build seals EVERY read door; the trace-dump supercall (BUILD-7) + the static tracer armed (2026-12-26 evening)

- **BUILD-6 FLASHED + TESTED**: v0.6 (id `c2f2f2dab7aaf94d…`,
  roundtrip byte-identical, cmdline clean). The ring is live — 13
  `ksu_trace` symbols in System.map — but **`cat /proc/ksu-trace`
  = Permission denied**: the user build's SELinux seals the shell
  domain out of unknown proc files; `logcat -b kernel`, dmesg, and
  adb root are sealed likewise. The trace points fire; the data
  cannot be READ from userspace through any conventional door.
- **Shell-side bisection**: the manager APK sits at the A12
  randomized path (`/data/app/~~…==/com.rifsxd.ksunext-…==/base.apk`),
  uid 10207. The throne scan is an iterate_dir WALK with a
  same-filesystem magic check — the A12 dir naming is handled;
  the suspects stay: apk_sign.c's 4.9 compat path (0005/0006), the
  second_stage argv check, the packages.list read.
- **THE READ PATH = THE SUPERCALL ITSELF** (ungated transport,
  BUILD-5-proven): magic1 `0xDEADBEEF`, magic2 selects the command.
  **BUILD-7 adds an ungated diagnostic magic2 `0x74726364` →
  `ksu_trace_dump`** (the ring + the state line: manager_appid /
  boot_completed / ksud_present → a userspace buffer).
- **THE TRACER**: a 20-line static aarch64 binary
  (`syscall(SYS_reboot, 0xDEADBEEF, 0x74726364L, 0, buf)`),
  compiled via a one-off container run (`apt-get install
  gcc-aarch64-linux-gnu` — the AOSP clang carries no aarch64
  sysroot), **pushed to /data/local/tmp/tracer on the phone**
  (survives flashes). After the v0.7 flash + the owner's USB tap +
  the manager open: `adb shell /data/local/tmp/tracer` = the full
  diagnosis in one read.
- **The debug wires = NOT recipe** (ksu_trace.c/h, ten call sites,
  the Kbuild line, the dump branch — uncommitted on the build host
  by design): revert after the diagnosis; the recipe = 0001-0008 +
  the config fragment (0008 tracked in the same pass).
- **BUILD-7 FLASHED + THE TRACER READ = THE DIAGNOSIS** (next
  session, same rung): the v0.7 flash (id `d89a5f3052e1fd1c…`,
  roundtrip byte-identical, cmdline clean) + the owner's USB tap +
  the manager open + `/data/local/tmp/tracer` returned the full
  ring. THE TRACER CONTRACT LAW (paid for): the KSU
  reboot-transport's syscall return is ALWAYS -EPERM for
  unprivileged callers — the hook site DISCARDS the handler's
  return and the syscall falls through to the capability check;
  the reply rides the USER BUFFER (the fd-install task_work reply
  works the same way). Tracer v1 bailed on the -1 ("super call
  rejected") and never looked at the buffer — the -1 was the
  NORMAL transport contract, not a rejection. v2 ignores the
  return + prints the buffer. Third instance of the
  harness-contract class: verify the harness before blaming the
  kernel (the fastboot-fallback phantom boots + the incremental
  frankenbuilds were the first two).
- **THE RING'S VERDICT**: post_fs_data entered ✓ (the second_stage
  exec hook WORKS — suspect exonerated) · the throne scan
  enumerated the manager APK ✓ · packages.list opened ✓ ·
  **`verdict=0` on the manager** (is_manager_apk REJECTED the
  real manager) · `install: uid=10207 allowed=0` ·
  manager_appid=-1, boot_completed=0, ksud_present=0.
- **THE ROOT CAUSE — four type-confused kernel_read() calls on
  the 4.9 old signature**: KSU-Next's newer code calls the NEW
  (4.14+) `kernel_read(file, buf, count, pos)`; 4.9's prototype
  is `kernel_read(file, loff_t offset, char *addr, size_t
  count)`. The calls compiled (pointer↔integer warnings) and
  type-scramble at runtime: the buffer pointer becomes the FILE
  OFFSET, the size becomes the BUFFER. Four sites, all named by
  the ring: `apk_sign.c:194` (the EOCD buffered search — THE
  manager-verification killer: the scan searched uninitialized
  kvmalloc memory → "cannot find eocd" → verdict=0 for every APK
  including the manager), `throne_tracker.c:301/:307` (the
  packages.list byte-reader), `ksud_integration.c:137` (the
  module rc reader). 0006 routed seven sites but missed these
  four (they sit inside KSU-Next's newer EOCD-optimization +
  list-reader code). On 4.19 the identical lines are CORRECT —
  the redfin diff showed the ONLY delta was the 0005/0006
  compat.
- **THE FIX = patches-next/0008-next-kernel-read-49-compat.patch**
  (machine-generated, 4 hunks, $NEXT-relative paths; reverse-check
  PASS on the patched tree = the *next* loop's idempotency
  contract): the four calls routed through ksu_kernel_read_compat
  + the missing compat include in throne_tracker.c. The gate chain
  verified in source: `allowed_for_su() = is_manager() ||
  allowlist` (supercall/perm.c:30) — so verdict=1 →
  ksu_set_manager_appid(10207) → the fd-install gate passes →
  the manager pairs. integrate.sh's kernel-repo glob widened
  000[134] → 000[1347] (0007 had been applied by hand during
  the build cycle — a fresh plant would have missed it; 0008
  rides the *next* loop by name).
- **BUILD-8** = the 0008 fix build (the loop, the debug wires
  still in — they are this rung's verification instrument):
  expect the manager to pair ("Working — v3.4.0-legacy-pixel5
  (33306-5)") → the grant test (`su -c id` → uid=0
  context=u:r:ksu:s0) → THEN the wire revert + the release.
- **BUILD-8 FLASHED: STILL verdict=0.** Same ring shape, reads
  fixed, no change → the failure was NOT (only) the reads. The
  decisive offline test (zero-build): pulled the manager APK (md5
  e8df42291bd1ec56bcaa6b82a909d0e0) and reimplemented
  check_v2_signature + check_block in Python — **the APK parses
  CLEAN: EOCD found, one v2 block + one verity-padding pair,
  certificate_size = 998 = 0x3e6 EXACT, sha256(cert) = the expected
  79e590113c… HASH MATCH.** The kernel SHOULD accept it. (My first
  offline run "failed" — MY PYTHON forgot pos += 8 after the
  head-size read; the C's read_exact advances pos, my line did not.
  The third harness-contract lesson of the lane.)
- **BUILD-9 (the stage-bisect build) — 18 TEMP wires in apk_sign.c
  (a sgn_stage counter through check_v2_signature + a cleanup trace
  + check_block failure wires) FLASHED + READ = THE REAL ROOT CAUSE:
  `sign: open fail -126` on EVERY candidate** — the APK opens fail
  BEFORE ANY READ. Everything downstream (reads, walk, crypto) never
  ran — all exonerated by construction. **-126 = -ENOKEY: /data/app
  is FBE-encrypted and the 4.9 fscrypt master-key lookup runs
  request_key() against the CALLER'S KEYRING CHAIN — and ksu_cred
  (prepare_creds() from a kernel-thread context) has NO session
  keyring.** Userspace init (PID 1) holds the vold-installed keys in
  its session keyring; every init child inherits it — that is why
  zygote/shell read APKs fine (adb pull of the manager APK works).
  Verified with a keyctl dumper (the tracer recipe): the shell's
  session ring EXISTS and holds a key (describe = permission-denied,
  READ = 1 child id).
- **WHY ONLY THIS DEVICE**: the Pixel 3 is one of the very few
  4.9-kernel + FBE devices. Other 4.9 targets = FDE (no fscrypt
  anywhere); the redfin = 4.19 fscrypt-v2 (keys live in the
  filesystem's own keyring — cred-independent). Nobody ever ran the
  KSU 4.9-legacy class on 4.9+FBE — upstream has no answer for
  this.
- **THE FIX (BUILD-10)**: `ksu_grab_init_session_keyring()` — lazily
  borrow PID 1's session keyring into ksu_cred (key_get + a cmpxchg
  publish, idempotent; the ring object receives later key adds in
  place, so a very early scan may miss but every later scan finds
  the keys). Field + APIs verified in the 4.9 headers FIRST
  (cred.h:136 session_keyring, __task_cred :301, key.h
  key_get/key_put, sched.h find_task_by_vpid). Called at the top of
  track_throne(). The tracked 0010 patch mints at the WIRE-REVERT
  pass (the fix hunks must not carry the TEMP wire contexts). The
  expected chain: open ✓ → the 0008 reads ✓ → the walk ✓ → hash ✓
  (proven offline) → verdict=1 → appid=10207 → the install gate
  (allowed_for_su = is_manager() || allowlist, perm.c:30) → the fd
  installs → the manager pairs.
- **BUILD-10 (the FBE fix) FLASHED + READ = THE PAIRING.** The ring:
  `sign: hash=79e590113c4c4c0c222978e413a5faa801666957b1212a328e46c00c69821bf7`
  (the EXACT expected cert hash) → `sign: stage=9 valid=1` (the full v2
  walk PASSED) → `throne: candidate=...com.rifsxd.ksunext.../base.apk
  verdict=1` → `state: manager_appid=10207` → ksud_present=1 after the
  manager open. **The manager shows WORKING** (the owner's screen) and
  after the Superuser grant for Shell: **`su -c id` → uid=0(root)
  gid=0(root) groups=0(root) context=u:r:ksu:s0; `uname -r` =
  4.9.270-g862f51bac900-ab7613625+** — OUR KERNEL, ROOTED, DEVICE #2
  COMPLETE. Version reads v0.0.0 (30290-5): the UAPI matches (-5) and
  the pairing accepted — the version/TAG pins (the redfin build.sh:76-77
  class: KSU_VERSION_OVERRIDE=33306 + KSU_VERSION_TAG_OVERRIDE=
  v3.4.0-legacy-pixel5, consumed by the $NEXT kernel/Kbuild:106-121)
  ride the release build as the metadata rider.
- **THE CLOSE-OUT LADDER**: the $NEXT tree reset to the pin (all TEMP
  wires die: the ten ring wires + the 18 apk_sign stage wires +
  ksu_trace.c/h + the Kbuild line + the dump branch) → the tracked
  re-apply (0002/0005/0006/0008 via integrate.sh) + the wire-free 0010
  mint ($NEXT-relative, machine-counted, reverse-check) → the full
  mrproper BUILD-11 (the release discipline, the proven .config
  preserved + restored) with the version pins → flash → re-verify the
  pairing → the date-named release.
- **THE MINT-DISEASE (found by the FIRST-EVER fresh-tree re-apply; two
  patches carried FOREIGN content from `git diff`-on-a-dirty-tree
  mints): 0006 contained integrate.sh's own Kbuild history-disable +
  0002's seccomp-removal hunks + 0005's compat include (its true
  payload = only the 7 kernel_read/write reroutes); 0001 contained
  the drivers/Makefile obj-$(CONFIG_KSU) wiring that integrate.sh
  owns + self-heals into the ifeq-guarded form (its true payload =
  the 9 hook files). Both only ever worked because the tree carried
  the hand-applied state — the fresh re-apply exposed them. THE LAW:
  a tracked-patch mint NEVER runs `git diff` on a dirty tree — the
  temp-commit-the-base → apply-payload → diff discipline (or whole-
  file-section surgery leaving the other hunks machine-counted).
  Fixed: 0006 re-minted minimal (5 hunks, the 7 reroutes) via the
  temp-commit dance on pin+0002+0005+disable; 0001's Makefile section
  dropped (12 lines). The full chain now reverse-checks green on a
  fresh tree: 0001/0002/0003/0004/0005/0006/0007/0008/0010 (0009 =
  the TEMP wires' number, retired with them).
- **BUILD-11 = the RELEASE build** (fired 2026-12-27): full mrproper,
  the proven BUILD-10 .config restored byte-identical (sha256
  db1a146999870b3e831e1f270a268834ac5f8ed8f8c1496dd3517a92409aaebe),
  the wire-free tracked chain, and the version pins added to the
  build invocation (KSU_VERSION_OVERRIDE=33306 +
  KSU_VERSION_TAG_OVERRIDE=v3.4.0-legacy-pixel5, consumed by the
  $NEXT kernel/Kbuild:106-121 — the redfin build.sh:76-77 class).
  Expected: the same pairing + root behavior with the proper version
  metadata read-back in the manager.
- **BUILD-11 (THE RELEASE BUILD) = BUILT, FLASHED, VERIFIED.** The
  fresh stamp: `#0 Sun Dec 27 07:14:04 UTC 2026` (mrproper resets
  the counter). The binary carries the pins (`KernelSU: welcome to
  KernelSU version 33306` + `v3.4.0-legacy-pixel5` — the manager's
  read-back display) and ZERO wires (`ksu_trace_dump` = 0 in
  System.map — the source-level wire grep was already 0). Composed
  v0.11 (id 63dbb6e8…, roundtrip byte-identical, userdebug grep 0)
  → flashed boot_a → **VERIFIED ON DEVICE: `uname -v` = the exact
  artifact stamp; `su -c id` = uid=0 root u:r:ksu:s0 — the Shell
  grant SURVIVED the flash (the /data allowlist loaded at boot =
  the full detection chain works wire-free on the clean kernel).**
  The phone stays ON the release kernel (rooted, working).
- **THE BRANDED-ANIMATION LANE (owner order: the animation BEFORE
  publication — the Pixel-5 v26.12.26 complete class)**: the asset
  regenerated at the crosshatch panel 1080x2160 (20,307,419 B, desc
  verified) from the surviving REV-3 scratch (the hero-superman
  source + the generator); the crosshatch module = the redfin's
  race-proof DE script VERBATIM (the paths identical on both
  devices: /data/system_de/rma/ + both /product/media zips) with
  module.prop v26.12.27; **0011** = the 4.9 do_sys_open bootanim
  hook (the redfin 0004 placement — the 4.9 else-branch shape is
  identical, verified at fs/open.c:1087) and **0012** = the redfin's
  0005 redirect impl VERBATIM (applies clean on the same $NEXT pin —
  the stock paths + the substitute + the SELinux-blob copy are
  device-independent; the FBE synergy: the redirect's substitute
  open runs under override_creds(ksu_cred) which 0010 has given
  the session keyring — the DE-encrypted asset opens cleanly).
  Tools: module-build.sh gains MODULE_DEVICE; the integrate glob
  widened for 0011; bootanim-gen.py parametrized (W H per panel).
  ALL COMMITTED + PUSHED (kernels d0487b6, CI green 15s).
- **THE MINT-DISEASE CAUGHT LIVE, TWICE (the fs/open.c lesson)**:
  fs/open.c was NOT pristine — it carries 0001's ksu_handle_faccessat
  hook, so the 0011 `git diff` mint captured 0001's two hunks alongside
  mine (caught on read: 4 hunks ≠ 2) — AND the `git checkout --
  fs/open.c` afterward WIPED 0001's applied hunks (the banked
  uncommitted-tree checkout trap, paid for live AGAIN). Repair: the
  scoped re-apply (`git apply --include=fs/open.c 0001…`) + the
  whole-hunk surgery (keep the 2 bootanim hunks, machine-counted).
  THE LAW REINFORCED: check `git status <file>` BEFORE any mint-
  diff, and NEVER `git checkout -- <file>` on the recipe tree — the
  scoped re-apply is the only repair form.
- **BUILD-12 (the animation kernel)**: full mrproper + the proven
  config (sha db1a1469… verified before the wipe) + the full chain
  now = 0001-0008 + 0010 + 0011 + 0012 — in flight.
- **BUILD-12 (the animation kernel) = BUILT, FLASHED, AND THE
  BRANDED BOOT IS LIVE (owner-verified 2026-12-27).** The 0011 hook
  + the 0012 redirect (gaining the ONE 4.9 compat include — fput
  lives in <linux/file.h> on 4.9; the 4.19 reaches it via fs.h; the
  rc=2 compile error caught it live). THE 0012 RE-MINT PAID FOR THE
  LAW TWICE: the first dance's `git diff` missed the NEW FILE
  (untracked = invisible to git diff — the `git add -N` mint law,
  paid for again); the 12-line broken patch applied + was replaced
  by the full 137-line re-mint (the Kbuild hunk + the 119-line
  new-file hunk, machine-counted). The module installed via ksud;
  the update-apply boot played stock (the expected fail-open — the
  20MB DE staging ran DURING that boot's anim open); the SECOND
  boot = **THE BRANDED ANIMATION, owner-confirmed**. The full chain
  now: 0001-0008 + 0010 + 0011 + 0012, all reverse-check green.
- **THE VERSION-DISPLAY RULING (owner 2026-12-27, binding — the
  fleet law)**: the KSU version tag we bake = **`vYY.MM.DD-<device>`**
  — OUR date-based versioning + the device token (the manager display
  on a Pixel 3 reads "Working — Version v26.12.27-pixel3 (33306-5)").
  The upstream tag (v3.4.0-legacy-pixel5) NEVER ships in the display
  again — owner verbatim: "I DO NOT UNDERSTAND WHY YOU FEEL COMPELLED
  TO FOLLOW 'UPSTREAM', SINCE THESE ARE OUR OWN CUSTOM KERNELS".
  The (33306-5) suffix = the engine internals (the KSU build-class
  number the manager functionally reads + the UAPI level it verifies)
  — display-adjacent but functional, stays. The KERNEL version string
  (4.9.270-g…-ab…) = the Linux FACT + the vermagic compatibility
  anchors — not a branding surface (the -ab marker = what the stock
  wlan module checks; the base = which Linux it IS). The redfin's
  next build adopts the same tag form.
- **THE PKILL FOOT-GUN PAID FOR AGAIN (the 4th instance)**: the
  pkill + the sed + the LAUNCH in ONE ssh session = the session's own
  cmdline contains the literal "build-3-loop.sh" → pkill -f kills
  the session mid-command (exit 255, nothing after ran). THE LAW
  STANDS: the pkill ALWAYS in its OWN ssh call, bare of any other
  string carrying the pattern.
- **THE BOOT-TIME RACE, ROOT-CAUSED LIVE (2026-12-27, the
  v26.12.27-pixel3 build's first boot)**: the branded animation did
  NOT play and the screen stayed BLACK (no stock either — the A12
  anim renders nothing on movie-load failure). The dmesg: `bootanim:
  stock animation open, trying substitute` at t=3.126s then
  **`no substitute (-2), stock passthrough`** — -2 = ENOENT, the 4.9
  fscrypt NO-KEY NAME-LOOKUP CLASS (an encrypted-name lookup without
  the directory key returns ENOENT, not ENOKEY). THE TIMING DECODE:
  the bootanim opens at t≈3.1s; the 0010 keyring borrow rides the
  THRONE SCAN which runs at the KSU post-fs-data event (t≈10s, the
  ksud module line confirms) — ksu_cred->session_keyring = NULL at
  the open. THE MANUAL-LAUNCH PROOF (the redfin class): with the
  keyring long since borrowed, `su -c bootanimation` → the hook
  served the full 20307419-byte asset (`serving
  /data/system_de/rma/bootanimation.zip` in dmesg) — the machinery
  end-to-end ALIVE; the only failure = the race.
- **THE FIX (0013-next-fbe-keyring-ondemand)**: the redirect-local
  borrow — `ksu_grab_session_keyring_early()` called inside
  ksu_handle_bootanim_open right before the substitute open (a
  self-contained copy of the 0010 logic; the cmpxchg makes the
  double-borrow safe — whichever of the redirect or the throne scan
  fires first publishes). Minted via the temp-commit dance
  (65 lines, 3 hunks, reverse-check PASS). BUILD-14 = the fix
  build.
- **THE LOOP-CHECK BUG (root-caused)**: the build loop's completion
  check tests `/src/arch/arm64/boot/Image.gz` — a CONTAINER-side
  path that never exists on the host where the loop runs → the loop
  can NEVER self-detect completion (the rc=0 "container died -
  resuming" line at 07:45 = the make had SUCCEEDED). The manual
  kill-on-landing protocol = the law (now understood at the root,
  not just as habit). A future loop fix: check the HOST path.

- **BUILD-14 (the 0013 borrow-on-demand build) FLASHED — THE ANIMATION
  STILL NOT SHOWING AT BOOT (owner report, 2026-12-27; THE OPEN ITEM
  INTO THE NEXT SESSION).** Stamp `#4 Sun Dec 27 15:31:36 UTC 2026`,
  md5 e86147a1…, the tag + the hook symbols verified in-binary,
  composed v0.15 (roundtrip byte-identical). **THE NEXT SESSION'S
  FIRST READ**: `adb shell su -c "dmesg | grep bootanim"` on this
  boot — the two branches: (a) still `no substitute (-2)` at t~3.1s →
  the borrow fired but PID-1's session ring LACKS THE DE KEYS at
  3.1s (the vold DE-key install lands in the ring LATER than the
  ring itself) → the next-rung fix = a bounded retry/wait in the
  redirect (3×10ms class) or a re-sequenced substitute path; (b)
  `serving … (20307419 bytes)` present but the screen black → the
  movie-parse/stock-black mystery (the A12 anim renders NOTHING on
  movie-load failure; the stock passthrough ALSO went black on
  BUILD-13 — the A12 log tags differ from A13's, pull the FULL
  logcat around the anim pid). The release ships AFTER the
  animation works (owner order).

- **BUILD-15 = THE ANIMATION COMPLETE, OWNER-CONFIRMED (2026-12-27,
  verbatim: "YES! confirmed! i can see the animation").** The 0014
  plaintext+retry build (stamp `#6 Sun Dec 27 16:12:36 UTC 2026`, md5
  73ab19ca…), flashed v0.16. THE BOOT RECEIPT: `[3.182] stock
  animation open, trying substitute` → `[3.182] /data not ready,
  waiting for the mount` → **`[4.836] serving
  /data/rma/bootanimation.zip (20307419 bytes)`** — the retry covered
  the late mount exactly as designed; the branded animation then
  played at boot, owner-verified on the reboot. THE FLEET-UNIFORM
  RULING (owner: "I WOULD MUCH RATHER BE CONSISTENT ACROSS ALL
  BUILDS... SAFER WAY TO MANAGE OUR MODULES (BY 3RD-PARTIES)"):
  /data/rma/bootanimation.zip = THE contract slot (drop any valid
  zip, the kernel serves it; bad/missing = stock plays) — the redfin
  0006 ports the same vehicle + its build-39 is IN FLIGHT. The final
  module staged: rma-bootanimation-crosshatch-v26.12.27.zip (sha256
  ee759c2a…) = module.prop + post-fs-data.sh + the 20,307,419-B
  asset; the release notes carry the fresh shas + the corrected
  display string (Working — Version v26.12.27-pixel3 (33306-5)).
  DEVICE #2 IS FULLY DONE — pending only the owner's publish word.

- **THE RELEASE IS LIVE (2026-12-27, the owner's GO):**
  https://github.com/nyusternie/rootmyandroid-kernels/releases/tag/rootmyandroid-crosshatch-v26.12.27
  - boot-rootmyandroid-crosshatch-v26.12.27.img (BUILD-15 v0.16,
    GitHub digest sha256:37fd0085… = the staged file, verified via
    the API)
  - rma-bootanimation-crosshatch-v26.12.27.zip (the owner's-text
    module; digest sha256:cf15a787… = the staged file)
  The notes carry the corrected display string
  (Working — Version v26.12.27-pixel3 (33306-5)) + both shas.
  **DEVICE #2: ROOT, MANAGER, DISPLAY, BRANDED BOOT, PUBLISHED.**

## THE ABI-GATE RETROFIT — DRIVER v2: THE FPUT FAILURE → RECIPE REPAIRS #2/#3 → COMPILE-PROVEN (2027-01-01)

The 7WayneLee-class ABI/CRC gate retrofit for BOTH legacy devices
(crosshatch + redfin), driven by the v2 script (stock-baseline vs
ours interface compare = Proof-1; the vendor-module import-CRC audit
= Proof-2):

- **PHASE-1 (crosshatch ours) FAILED at 3.5 min:**
  `implicit declaration of function 'fput'` in
  drivers/kernelsu/infra/bootanim_redirect.c — the 4.9 fix (fput
  lives in `<linux/file.h>`; 4.19 reaches it via fs.h) had been made
  in-tree but never carried by patch 0012. The pristine-fetch
  integrate had re-applied the buggy patch — **apply-green ≠
  compile-green** (the integrate gate proves application only).
- **The recipe repairs (all committed + pushed):**
  - 0012 gains the `#include <linux/file.h>` line (machine-counted
    hunk-header bump 118 → 119).
  - **0010-next-fbe-session-keyring RECOVERED + committed** — it had
    existed only as an untracked file on the build host, never in the
    repo: the chain applied 13 patches while the repo carried 12 (the
    recipe hole, closed).
  - 0014 hunk-1 context gains the same file.h line — the 0012 edit
    broke the fcntl.h+fs.h adjacency the re-minted 0014 anchored on;
    **the full pristine-fetch integrate caught it on the re-run**
    (the gate doing exactly its job). Pure context insertion, zero
    semantic change.
- **THE DEFINITIVE INTEGRATE (fresh KSU-Next fetch @ the pin, both
  KSU dirs wiped): 100% GREEN — all 13 patches apply in glob order.**
- **DRIVER v2 RE-FIRED (21:14:59Z): the fput fix COMPILE-PROVEN** —
  bootanim_redirect.o builds clean, zero errors in the log, the build
  past the kernelsu→leds descent that killed the prior run. Then the
  long phases: crosshatch ours Image → Proof-1 → redfin baseline2 +
  ours2 (+ the 329-module Proof-2) → the full two-proof gate.
