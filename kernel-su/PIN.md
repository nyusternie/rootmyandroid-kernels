# KernelSU pin — non-GKI lane

**Version: v0.9.5 — HARD PIN.** KernelSU v1.0+ dropped official
non-GKI support (their integration guide banner, verified
2026-12-23): "Since KernelSU v1.0, we have dropped official support
for non-GKI devices… The last supported version is v0.9.5."

- Integration: `curl -LSs https://raw.githubusercontent.com/tiann/KernelSU/main/kernel/setup.sh | bash -s v0.9.5`
  (the setup script itself stays on main; the VERSION argument is the pin)
- Tag: https://github.com/tiann/KernelSU/tree/v0.9.5 (verified to exist)
- License: **GPL-3.0** (repo root LICENSE, verified at main + v0.9.5)
- Manager app: KernelSU manager **v0.9.5 APK** pairs with this kernel
  version (version-matched, their releases page)
- Path-umount note: kernels < 5.9 (redfin = 4.19) need the
  `path_umount` backport in `fs/namespace.c` for the Umount-module
  feature (their doc) — tracked patch in `devices/redfin/patches/`
  when applied.
- Security-relevant ksu0.9.5 commits MAY be cherry-picked (their
  non-GKI lane is frozen, so this is manual triage).

## KernelSU-Next lane — the recipe of record (2026-12-25)

**Version: v3.4.0-legacy-pixel5 @ 8869bd768d6650198810f2395c2762fabefc8557** —
the community-verified class (7WayneLee/pixel5-kernelsu-next, decoded +
replicated line for line; their profile pins our exact tree commit
7b0944645172, our stock-boot sha, our firmware UP1A.231105.001.B2 —
boot + ADB root PROVEN on this exact configuration).

- Repo: `https://github.com/KernelSU-Next/KernelSU-Next.git` (the org
  repo — their build driver fetches by SHA, --depth=1, detached)
- Version metadata (pinned by RECIPE, never fetched from git history at
  build time): `next_version 33306`, `next_version_tag
  v3.4.0-legacy-pixel5` — ride the make line as
  KSU_VERSION_OVERRIDE / KSU_VERSION_TAG_OVERRIDE (build.sh), paired
  with the Kbuild history-fetch disable (integrate.sh, their exact
  string replace with the count==1 sanity check)
- **MANUAL HOOKS** (not kprobes): patch
  `devices/redfin/patches-next/0001-redfin-manual-hooks.patch`
  (sha256 a38fc9b3…) — 6 call sites (execveat, faccessat, read,
  newfstatat, reboot, input events), all `#ifdef CONFIG_KSU`-gated.
  The stock kernel ships kprobes OFF — manual hooks = the
  minimal-delta class (zero kprobe instrumentation)
- **Patch 0002** (sha256 4e2e6e9d…, applied to the KernelSU-Next repo):
  removes the runtime `seccomp.h` self-mutation — "Pixel 5 4.19 still
  provides put_seccomp_filter(). Do not add an unused field to struct
  seccomp: preserve stock module ABI." The vermagic trick (stock vendor
  modules loading) depends on exactly this ABI preservation
- Wiring: `drivers/kernelsu -> ../KernelSU-Next/kernel` symlink +
  `obj-$(CONFIG_KSU) += kernelsu/` (drivers/Makefile) +
  `source "drivers/kernelsu/Kconfig"` (drivers/Kconfig) — integrate.sh,
  grep-guarded idempotent
- Config delta: `CONFIG_KSU=y CONFIG_KSU_MANUAL_HOOK=y`, kprobes-hook
  + syscall-table-hook OFF (their build.py line 115 verbatim; tracked
  in devices/redfin/config/ksu-stockshape.fragment)
- Manager: next_manager_release v3.4.0 — NOTE their pairing warning:
  the v3.4.0 RELEASE APK (33294) is UAPI 4, INCOMPATIBLE with this
  kernel (UAPI 5); their manager build = v3.4.0-29-g3daa5787. Source
  a UAPI-5 manager before promising manager-side root grants
- susfs variant (0003-0005): NOT in v0.1.0 scope — the plain KSU-Next
  lane only
- License: GPL-3.0 (KernelSU lineage)
- The v0.9.5 lane above = documented FALLBACK (KSU_CLASS=v095); if it
  ever fires, rebase its fragment onto the stockshape first
