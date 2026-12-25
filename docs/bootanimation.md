# Custom boot animation on the Pixel 5 — the architecture findings (2026-12-25)

Investigation goal: replace the stock boot animation with a custom
(Root My Android) one **without any partition risk**. Tested live on
redfin (Android 14, user build, bootloader unlocked, our KernelSU-Next
kernel with root). Everything below is source- or device-verified.

## The slot map (Android 14, from AOSP frameworks/base BootAnimation.cpp, tag android-14.0.0_r1)

Search order for `bootanimation.zip`:

```
1. /apex/com.android.bootanimation/etc/bootanimation.zip   (runtime APEX)
2. /product/media/bootanimation-dark.zip                  (dark variant, when themed dark)
3. /product/media/bootanimation.zip                      (the one the device plays)
4. /oem/media/bootanimation.zip                           (not even mounted on redfin)
5. /system/media/bootanimation.zip                        (fallback)
```

**There is NO `/data` path.** The classic `/data/local/bootanimation.zip`
override existed in older AOSP and was removed — on Android 14 the
player never looks at /data at all. Verified two ways: the file placed
there (correct format, right permissions) is ignored on this device,
and the string exists nowhere in the AOSP 14 source.

## Why no root can write any slot

- `/product` remount-rw fails at the DEVICE-MAPPER level even with
  uid 0: `'/dev/block/dm-11' is read-only` — the verity-backed block
  device is physically read-only, not fstab-policy read-only.
- `/system` same class; `/oem` absent; the APEX is a verified image.
- Conclusion: on a stock-layout user-build Pixel there is **no
  writable bootanimation slot**. Every "custom boot animation" app
  from older Androids is dead against this wall.

## The KSU-Next module path on the v3.4.0-legacy lane

A correctly-built module (system/product/media/bootanimation.zip)
installs fine — `ksud module install` even prints `Handle partition
/product` — and the module system runs service scripts (daemons start),
**but file overlays never mount**: the v3.4.0-legacy lane ships no
mount engine. The manager's "Metamodule status: Not installed" refers
to a newer userspace component, and its installer (`ksud install`)
writes to /system — physically impossible here. Module file
replacement is dead on this kernel class; only daemon-style modules
(service.d/post-fs-data.d) function.

## The vehicle that DOES work (v0.2.0 design)

The kernel of this repo already intercepts and rewrites file reads
in flight — proven at every boot: init reads `init.rc`, the KSU-Next
`read_iter` proxy appends its 355 service-hook bytes before init sees
them (dmesg: `read_iter_proxy: orig read finished, start append rc`).
Extending the same read-interception to serve a `/data`-resident
bootanimation.zip in place of the product file is a small, surgical
kernel patch in this lane: zero partition writes, rides our kernel,
and gives the rooted experience a branded boot that no stock-layout
device can have. Design home: this repo, when chartered.

## Artifacts

The first custom animation (fade-in + breathing-glow loop of the brand
robot, 1080x2280 @ 60fps, stock token-shape desc.txt, ZIP_STORED,
module packaging included) was built and preserved by the asset lane;
the generator is a ~60-line PIL script (rendered from the brand SVG,
seamless sin()-phased loop). Format verified against the pulled stock
animation's own geometry and token layout.

## The live finding that picks the mechanism (2026-12-25)

With the rooted phone in hand, the stock reader's behavior was measured
directly (manual `bootanimation` launch + /proc forensics):

- the zip is opened read-only (fd observed live) — on a dark-mode
  device it is **/product/media/bootanimation-dark.zip** (3,725,631 B;
  the light variant /product/media/bootanimation.zip is 2,431,277 B);
- the fd's file position NEVER moves (`pos: 0` across the run) and the
  process `rchar` stays flat — **the zip is consumed via mmap**
  (`r--s` shared mappings appear in /proc/<pid>/maps; 363 vma
  fragments), not read(2);
- therefore a read_iter proxy can never see the animation bytes —
  **the v0.2.0 vehicle is an OPEN-TIME REDIRECT, not a read proxy**.

## The open-redirect design (patches 0004 + 0005)

`do_sys_open()` (the manual-hook lane, CONFIG_KSU-gated) calls
`ksu_handle_bootanim_open(&f)` after `do_filp_open()` succeeds. The
handler: if the resolved path is one of the two stock zips AND
`/data/local/rma/bootanimation.zip` exists, the opened file is
**swapped for the substitute** — opened with KernelSU's authorized
credentials (the bootanim task has no /data/local permissions), and
the stock file's SELinux file_security blob is copied onto the
substitute so every downstream check (mmap of the fd) sees the label
the bootanim domain is already authorized for. fstat, mmap and reads
then all operate on the substitute's own inode and address_space —
no size or offset adjustment is ever needed. No substitute → stock
passthrough (fail-open).

User experience: drop our animation zip at
`/data/local/rma/bootanimation.zip` → the boot shows our animation;
remove it → stock. The animation asset (1080x2280 @ 60fps,
ZIP_STORED, desc.txt token-shape-verified) is built and preserved by
the asset lane; a v0.2.0 package step ships it beside the boot image.

## THE VEHICLE VERDICT (2026-12-25) — the KSU module bind-mount WINS

The kernel-hook open-redirect (patches 0004/0005) fired and served the
substitute on its one clean boot — but boot-time branding could not be
proven through it, and the whole approach requires a custom kernel.

The shipped vehicle = a standard KernelSU-Next MODULE:

- `post-fs-data.sh` bind-mounts the branded zip over BOTH stock paths
  (`/product/media/bootanimation{,-dark}.zip`) BEFORE the bootanimation
  service opens them. A bind mount redirects at the VFS level — every
  open path (open/mmap, boot-time, manual, any process) sees the
  substituted inode.
- PROVEN LIVE on the released v0.1.0 kernel: manual launch (logcat:
  "loaded successfully" + "Playing files = .../part0", zero AVC
  denials) AND the boot-time play across a real reboot (the module's
  mount survived + the early-boot BootAnimation process played our
  asset).
- Fail-open: mount failure = the stock animation simply plays.
- Install on any v0.1.0+ kernel via the KernelSU manager — no reflash.

The asset (9.7 MB animation zip) builds from the media repo via
`tools/module-build.sh`; release zips go to GitHub Releases only.

Kernel patches 0004/0005 remain as the documented in-kernel
alternative (the SELinux file_security blob-copy technique is
reference-worthy), but the module is the shipped design.
