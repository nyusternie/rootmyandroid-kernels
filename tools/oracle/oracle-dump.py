#!/usr/bin/env python3
# tools/oracle/oracle-dump.py — the kernel-death forensics instrument.
#
# THE INSTRUMENT THAT CRACKED THE NULL-CANARY ROOT CAUSE (2026-12-25):
# when a kernel dies pre-console, its printk ring buffer still holds
# every formatted message — the panic reason, the register dump, the
# full exception report — reachable WITHOUT any console, breakpoint,
# or KASLR cooperation.
#
# Method (all lessons baked in, all paid for live):
#   1. Launch the kernel under qemu-system-aarch64 -M virt with a QMP
#      socket (the virt machine: 0x40000000 DRAM base, 2G).
#   2. Wait out the death (18s covers the early-boot death class;
#      alive kernels keep running — longer waits for deeper states).
#   3. Via QMP human-monitor-command: `pmemsave 0x40000000 <size>
#      "<ABSOLUTE PATH>"` — THE FILENAME MUST BE DOUBLE-QUOTED: the
#      HMP parser reads the size argument as an EXPRESSION, and an
#      unquoted "/tmp/..." path has its '/' eaten as a division
#      operator ("invalid char 't' in expression" — measured live).
#   4. grep the dump: "Kernel panic - not syncing: <reason>",
#      "FAR: 0x..."/"ESR: ...", "pc :", "Call trace" — the full
#      death certificate in text.
#
# Related: the companion trace run (qemu -d in_asm -D trace.log) gives
# the EXECUTION depth: ~4,000 unique blocks = the early-death class;
# the stock binary calibrates at ~324K blocks (deep, alive). See
# tools/oracle/README.md for the full oracle method.
import subprocess, socket, json, time, os, sys

IMG = sys.argv[1] if len(sys.argv) > 1 else "work/redfin/Image"
OUT = sys.argv[2] if len(sys.argv) > 2 else "/tmp/guest-ram.bin"
SIZE = int(sys.argv[3], 0) if len(sys.argv) > 3 else 201326592  # 192MB
WAIT = int(sys.argv[4]) if len(sys.argv) > 4 else 18

os.system("rm -f /tmp/qmp.sock " + OUT)
q = subprocess.Popen(
    ["qemu-system-aarch64", "-M", "virt", "-cpu", "cortex-a76", "-m", "2G",
     "-display", "none", "-serial", "null",
     "-qmp", "unix:/tmp/qmp.sock,server,nowait",
     "-kernel", IMG, "-append", "panic=-1", "-no-reboot"],
    stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
time.sleep(WAIT)
try:
    s = socket.socket(socket.AF_UNIX)
    s.connect("/tmp/qmp.sock")
    f = s.makefile("rw")
    f.readline()                       # greeting
    f.write(json.dumps({"execute": "qmp_capabilities"}) + "\n"); f.flush()
    f.readline()
    f.write(json.dumps({"execute": "human-monitor-command",
        "arguments": {"command-line":
            'pmemsave 0x40000000 %d "%s"' % (SIZE, OUT)}}) + "\n")
    f.flush()
    print("DUMP:", f.readline()[:200])
finally:
    q.kill()
time.sleep(3)
print("SIZE:", os.path.getsize(OUT) if os.path.exists(OUT) else "MISSING")
