# The QEMU virt oracle — kernel-death forensics without hardware

The instrument set that solved the frozen-logo mystery. Two oracles,
both driven against `qemu-system-aarch64 -M virt -cpu cortex-a76 -m 2G`:

## The trace oracle (execution depth)

```
timeout 15 qemu-system-aarch64 -M virt -cpu cortex-a76 -m 2G -nographic \
  -kernel <Image> -append "panic=-1" -no-reboot -d in_asm -D trace.log
wc -l < trace.log
```

- **Alive kernel ≈ 324K unique blocks** (the stock binary calibrates
  here — it runs deep into PSCI secondary bringup).
- **Early-death class ≈ 400–4,000 blocks** (every dead build measured
  here; the count is deterministic per shape — identical inputs on
  different hosts produce IDENTICAL traces).
- Resolve death sites: `llvm-nm vmlinux | sort`, then bisect the
  trace's tail addresses against the symbol table; `handle_bad_stack`
  / `el1_ia` / `machine_restart` tails = the panic path.

## The ring-buffer oracle (the death certificate)

See `oracle-dump.py`. Key facts, all measured live:

- A dying kernel formats its panic + full register report into the
  printk ring buffer even when no console exists — `pmemsave` the
  first 192MB and grep:
  `Kernel panic - not syncing: <reason>`, `ESR:`, `FAR:`, `pc :`, `Call trace`.
- **Quote the pmemsave filename** — HMP parses `size` as an
  expression; a bare `/tmp/...` path feeds its `/` to the expression
  parser as division.
- Go through QMP (`human-monitor-command`); piped-HMP races its own
  readline.
- The stock config ships **no pl011** (virt's only UART) — kernels
  built with a stock-derived config are SILENT on virt by design.
  Silence ≠ dead; use the trace count.
- GDB (`-s -S`, break at `panic`) works but has quirks: software
  breakpoints patch the pre-KASLR copy (stale after a nonzero slide —
  `nokaslr` on the cmdline helps but is not sufficient on its own);
  always verify the breakpoint actually hit before trusting reads.

## Operational hazards (all stepped in, live)

- **`pkill -f` self-match, four faces**: (1) `ssh -n` on a pipe's
  receiving end reads /dev/null — the transfer delivered ZERO bytes;
  (2) a bracket-trick typo (`aarch[c]h` matches nothing); (3) pkill
  in the same shell that launches the same binary kills its own ssh
  session (exit 255, no output); (4) killing zombie QEMU instances
  requires a pattern that matches the REAL process and not the
  pattern-carrier: `pkill -f "qemu-system-aarch[6]4"`, in its own
  ssh call, never sharing a command line with a launch string.
- **make line continuations**: a dropped backslash after
  `HOSTCC="clang"` turned `make ... Image` into `make` (default
  target `all` = builds modules too — a confusing sideshow of `[M]`
  compiles and a devfreq trace-header error that masked the real
  state). `bash -n` the script; print the make block after edits.

## The proof this oracle set delivered (2026-12-25)

`FAR: 0x28` in `kaslr_early_init+0x20` (a `mrs TPIDR_EL0; ldr
[x23,#40]` prologue) → the Android-triple stack-canary read of a NULL
register at kernel entry → the GNU-triple fix (`CROSS_COMPILE=
aarch64-linux-gnu-`, the Makefile's own `--target` derivation) →
trace 325,351 blocks (the stock's class) → **the first custom kernel
booted on the device, adb alive, stock vendor modules loaded via the
vermagic match.**
