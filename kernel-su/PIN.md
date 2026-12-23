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
  non-GKI lane is frozen, so this is manual triage — plan §7).
