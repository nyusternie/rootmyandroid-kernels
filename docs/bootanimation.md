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
