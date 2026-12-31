#!/bin/bash
# bluejay A17 — the KernelSU-Next drop into the GKI BASE tree (//common),
# the panther class translated to kleaf: the boot Image = the BASE's own
# output (the slider builds modules only), so KSU + CONFIG_KSU=y must land
# in common/ + the base target's defconfig_fragments.
set -euo pipefail

W=/root/rootmyandroid-kernels/work/bluejay/kernel
KSU=$W/KernelSU-Next
BASE=$W/common

# 0. the drop idempotence marker
if [ -e "$BASE/drivers/kernelsu" ]; then
  echo "!! drop already present — remove common/drivers/kernelsu first to re-run"
  exit 1
fi

# 1. the drop: kernel/ + uapi/ merged (the A16 receipt — uapi headers are
#    build inputs; missing them = 'uapi/app_profile.h' not found)
mkdir -p "$BASE/drivers/kernelsu"
cp -a "$KSU/kernel/." "$BASE/drivers/kernelsu/"
mkdir -p "$BASE/drivers/kernelsu/uapi"
cp -a "$KSU/uapi/." "$BASE/drivers/kernelsu/uapi/"

# 2. the fleet pins in-source (the bazel sandbox strips .git — the
#    fallback would report 1/v0.0.1; the A16 kleaf lesson). The
#    filter-out scrubs the fallback -D entries; the pinned pair wins.
cat >> "$BASE/drivers/kernelsu/Kbuild" <<'KBD'

# RMA: fleet pin — the bazel sandbox strips .git (the fallback would
# report 1/v0.0.1); the pins ride in-source (the A16 kleaf lesson).
ifdef KSU_VERSION_FALLBACK
ccflags-y := $(filter-out -DKSU_VERSION=%,$(ccflags-y))
ccflags-y := $(filter-out -DKSU_VERSION_TAG=%,$(ccflags-y))
endif
KSU_VERSION_PINNED := 33306
KSU_VERSION_TAG_PINNED := v26.12.31-pixel6a
ccflags-y += -DKSU_VERSION=$(KSU_VERSION_PINNED) -DKSU_VERSION_TAG=\"$(KSU_VERSION_TAG_PINNED)\"
KBD

# 3. the Kconfig source line (before endmenu — the A16 receipt)
KC="$BASE/drivers/Kconfig"
grep -q 'drivers/kernelsu/Kconfig' "$KC" || python3 - "$KC" <<'PY'
import sys
p = sys.argv[1]
t = open(p).read()
marker = 'endmenu'
i = t.rindex(marker)
t = t[:i] + 'source "drivers/kernelsu/Kconfig"\n\n' + t[i:]
open(p, 'w').write(t)
PY

# 4. the Makefile entry (the A16 bazel form)
KM="$BASE/drivers/Makefile"
grep -q 'kernelsu' "$KM" || printf '\nobj-$(CONFIG_KSU) += kernelsu/\n' >> "$KM"

# 5. the config fragment + the base target's defconfig_fragments attr
FRAG="$BASE/arch/arm64/configs/rma-ksu.fragment"
printf '# RMA: KernelSU-Next v3.4.2 (the kprobe class; KPROBES+KALLSYMS on in the GKI base)\nCONFIG_KSU=y\n' > "$FRAG"

BB="$BASE/BUILD.bazel"
grep -q 'rma-ksu.fragment' "$BB" || python3 - "$BB" <<'PY'
import sys
p = sys.argv[1]
t = open(p).read()
anchor = '    defconfig = "arch/arm64/configs/gki_defconfig",\n    extra_dist = ['
assert t.count(anchor) >= 1
t = t.replace(anchor,
    '    defconfig = "arch/arm64/configs/gki_defconfig",\n'
    '    defconfig_fragments = ["arch/arm64/configs/rma-ksu.fragment"],\n'
    '    extra_dist = [', 1)
open(p, 'w').write(t)
PY

echo ">> drop complete:"
echo ">>   common/drivers/kernelsu ($(ls "$BASE/drivers/kernelsu" | wc -l) entries)"
echo ">>   Kconfig wired: $(grep -c kernelsu "$KC")"
echo ">>   Makefile wired: $(grep -c kernelsu "$KM")"
echo ">>   fragment: $FRAG"
echo ">>   BUILD.bazel fragment attr: $(grep -c rma-ksu.fragment "$BB")"
