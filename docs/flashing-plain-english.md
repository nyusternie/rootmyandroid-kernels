# Flashing our kernel — the plain-English guide

The two things that can make a flash "fail" even when your kernel is
perfect. Written for humans; the full engineering record lives in
devices/redfin/BUILD-LOG.md.

## 1. The book with the index on the back cover

Think of the boot partition as a book. The story (the kernel) is at
the front — but glued to the **back cover** is an index card that
says: "the story is this many pages, the index is here, and the
publisher's stamp is Google's."

- **Memory-booting** (`fastboot boot <image>`) = handing the phone
  loose photocopies to read right now. It never touches the book.
  This is why a kernel can work perfectly via `fastboot boot` while
  failing when flashed — the back cover is never checked.
- **Flashing** (`fastboot flash boot_b <image>`) = putting your pages
  into the actual book on the shelf. Before reading page one, the
  phone flips to the back cover, reads the index card, and checks
  the **publisher's stamp** — even on an unlocked bootloader.

What the phone actually cares about is the stamp, not whether the
card's description matches the new story. So a working release image:

- keeps the **original Google-stamped index card byte-for-byte**
  (the AVB vbmeta block + footer from the factory image — including
  the old story's description, which is tolerated), and
- only updates two numbers on it: how thick the new story is, and
  where the card sits.

A card with **no stamp** (a bare composed image) → the phone refuses
and falls back to the bootloader. A card with a **fresh stamp that
isn't Google's** (e.g. an `avbtool add_hash_footer` with your own
key) → the phone doesn't recognize the publisher → recovery loop.

## 2. The report card (why a good flash can still land in recovery)

Your phone has two boot slots — two copies of everything, so updates
can't brick it. And it keeps a **report card** for each slot. A
failed boot attempt gets the slot marked "failing — don't trust."

From that moment, every boot goes: "this slot has a failing grade →
don't even try → show the owner the scary **'Cannot load Android
system'** screen." That screen is not a diagnosis. It is the phone
refusing to try.

The screen's **[Try again]** button means "fine, ONE more chance, but
I'm watching you" — the phone boots in a special, suspicious mode
with different boot settings. Some kernels run fine in normal mode
but choke in that mode — and you can never reach normal mode while
the report card says failed. (A reboot doesn't clear it. Erasing the
misc partition doesn't reach it. Slot-switch commands claim success
without touching it.)

## The cure (the recipe that works)

1. Flash the **full stock** boot image for your firmware.
2. Boot once, normally — one clean stock success **crosses out the
   failing grade**.
3. Now flash the custom image and reboot — the phone gives it a
   normal, fair chance.

If you are already stuck in the "Cannot load Android system" loop:
press [Try again] once with stock images flashed; if that still
loops, temporarily boot TWRP (`fastboot boot twrp-<device>.img`) and
issue `adb reboot` from it — the clean reboot path heals the slot the
same way, then reflash.

## The one dangerous button

On the "Cannot load Android system" screen, **[Factory data reset]
wipes your data**. It is never needed for any of the above. The
[Try again] / stock-restore path solves everything without touching
userdata — boot-partition swaps never touch your files.
