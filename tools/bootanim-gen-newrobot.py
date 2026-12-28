#!/usr/bin/env python3
# gen-newrobot.py — the MODERN ROBOT boot-animation generator (owner
# order 2026-12-27: "ALL LARGE SCALE MEDIA MUST NOW MOVE TO OUR MODERN
# ROBOT"). Source: the hero-scan.webp robot (kept beside this script; from media.rootmyandroid.com/
# img/hero-scan.webp, 880x880, extracted to robot-new.png 631x745 by
# the edge-flood-fill). The motion = the owner-approved rev-3 verbatim
# (intro: fade + ease-out scale-in + glow bloom 1s; loop: seamless
# breathing glow + bob). Both fleet geometries in one run.
import math, os, sys, zipfile
from PIL import Image, ImageFilter

SRC = os.path.join(os.path.dirname(os.path.abspath(__file__)), "robot-new.png")
GREEN = (61, 220, 132)      # #3ddc84 brand green (unchanged, rev-3)
BG = (13, 15, 18)           # #0d0f12 (the boot surface bg, rev-3)
ICON_PX = 500               # the icon height class (rev-3 pass-1)

robot = Image.open(SRC).convert("RGBA")

def robot_at(scale, w, h):
    s = int(ICON_PX * scale)
    ww = int(robot.size[0] * s / robot.size[1])
    return robot.resize((ww, s), Image.LANCZOS)

# glow sprite: silhouette tinted brand green, heavy blur (rev-3 verbatim)
glow_src = Image.new("RGBA", robot.size, (0, 0, 0, 0))
px = robot.load(); gx = glow_src.load()
for y in range(robot.size[1]):
    for x in range(robot.size[0]):
        a = px[x, y][3]
        if a: gx[x, y] = (GREEN[0], GREEN[1], GREEN[2], a)
glow_big = glow_src.filter(ImageFilter.GaussianBlur(48))

def frame(gl_alpha, r_img, bob, W, H):
    img = Image.new("RGB", (W, H), BG)
    g = glow_big.resize(r_img.size, Image.BILINEAR) if r_img.size != glow_big.size else glow_big
    if gl_alpha > 0:
        ga = g.copy()
        a = ga.getchannel("A").point(lambda v: int(v * gl_alpha / 255))
        ga.putalpha(a)
        cx, cy = (W - ga.size[0]) // 2, (H - ga.size[1]) // 2 + bob
        img.paste(ga, (cx, cy), ga)
    cx, cy = (W - r_img.size[0]) // 2, (H - r_img.size[1]) // 2 + bob
    img.paste(r_img, (cx, cy), r_img)
    return img

def build(W, H, FPS, out):
    here = os.path.dirname(os.path.abspath(__file__))
    work = os.path.join(here, f"build-{W}x{H}")
    os.makedirs(os.path.join(work, "part0"), exist_ok=True)
    os.makedirs(os.path.join(work, "part1"), exist_ok=True)
    for i in range(60):
        t = i / 59.0
        ease = 1 - (1 - t) ** 3
        scale = 0.86 + 0.14 * ease
        r = robot_at(scale, W, H)
        fa = int(255 * ease)
        if fa < 255:
            a = r.getchannel("A").point(lambda v: int(v * fa / 255)); r.putalpha(a)
        frame(int(150 * ease), r, 0, W, H).save(os.path.join(work, f"part0/{i:03d}.png"), optimize=True)
    for i in range(60):
        s = math.sin(2 * math.pi * i / 60)
        bob = int(8 * s)
        frame(90 + int(45 * s), robot_at(1.0, W, H), bob, W, H).save(os.path.join(work, f"part1/{i:03d}.png"), optimize=True)
    with open(os.path.join(work, "desc.txt"), "w") as f:
        f.write(f"{W} {H} {FPS} 1\n")
        f.write(f"p 1 0 part0 #{BG[0]:02x}{BG[1]:02x}{BG[2]:02x} -1\n")
        f.write(f"p 0 0 part1 #{BG[0]:02x}{BG[1]:02x}{BG[2]:02x} -1\n")
    with zipfile.ZipFile(out, "w", zipfile.ZIP_STORED) as z:
        z.write(os.path.join(work, "desc.txt"), "desc.txt")
        for d in ("part0", "part1"):
            for n in sorted(os.listdir(os.path.join(work, d))):
                z.write(os.path.join(work, d, n), f"{d}/{n}")
    print(f"{out}: {os.path.getsize(out)} bytes")

base = os.path.dirname(os.path.abspath(__file__))
build(1080, 2280, 60, os.path.join(base, "bootanimation-new-redfin.zip"))
build(1080, 2160, 60, os.path.join(base, "bootanimation-new-crosshatch.zip"))
build(1080, 2400, 60, os.path.join(base, "bootanimation-new-bluejay.zip"))
