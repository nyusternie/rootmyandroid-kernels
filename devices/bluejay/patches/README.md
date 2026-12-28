# bluejay patches

The pipeline's tracked, reverse-checkable patches for the 6.1/GKI tree
(machine-generated via git diff in the workspace projects — the
hunk-count law).

- 0001-bluejay-ksu-drivers-wiring.patch — aosp/drivers/{Kconfig,Makefile}:
  the KSU source menu + the obj-$(CONFIG_KSU) line.
- 0002-bluejay-ksu-build-bazel.patch — the BUILD.bazel exports_files +
  defconfig_fragments gains ksu.fragment.
- 0003-bluejay-bootanim-hook.patch — aosp/fs/open.c do_sys_openat2:
  the open-time hook call (CONFIG_KSU-gated, the fleet-uniform vehicle).
- 0004-bluejay-bootanim-redirect.patch — drivers/kernelsu/{Kbuild,infra/
  bootanim_redirect.c}: the /data/rma plaintext substitute + the bounded
  ENOENT mount-wait (the fleet-uniform form of the crosshatch
  0012+0014, merged; the 6.1 shape).

Not patches — the SOURCE DROP: drivers/kernelsu = KernelSU-Next
v3.4.0-legacy @ 8af3d4fec33be32fa5d3f8dae4f380fac45bf2cd (the same
source line as crosshatch/redfin; fetch via
`git fetch --depth=1 origin tag v3.4.0-legacy` then `cp -r kernel/` + `cp -r uapi/` — the
uapi/ headers (app_profile.h, supercall.h...) are kernel-build inputs:
missing them = `fatal error: 'uapi/app_profile.h' file not found`
(paid once, build-4).)
plus `ksu.fragment` (CONFIG_KSU=y, untracked-new in the device dir).

NO manual hook sites on 6.1: the GKI base defconfig carries
CONFIG_KPROBES=y + CONFIG_KALLSYMS_ALL=y (gki_defconfig:94/44) — the
KSU-Next default kprobe mode IS the integration. The 4.9-shim
patches (0004-0008-class), the path_umount backport, and the seccomp
bypass from crosshatch are ALL NOT NEEDED here. The version contract
pins ride the build: --action_env=KSU_VERSION_OVERRIDE=33306
--action_env=KSU_VERSION_TAG_OVERRIDE=v3.4.0-legacy-pixel5 (the
fleet law: the engine code (33306-5) stays).
