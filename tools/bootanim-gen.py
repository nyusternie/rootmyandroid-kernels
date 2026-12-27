#!/usr/bin/env python3
# /tmp/bootanim/gen.py — Root My Android boot-animation generator.
# 2026-12-26 REV 3 (owner orders): source = the ORIGINAL 1024px render —
# media repo tools/assets/hero-superman.jpg == public/img/hero-su.webp
# == brand/hero-superman.webp (byte-identical webps, md5 e6b4f253…) —
# THE app-icon source (gen-launcher-icons.py's HERO). Rev 2 used the
# Triple-T store icon (a re-crop); the owner gets the true composition
# at full fidelity now (664x585 robot, display downscales 0.75x).
# The retired art: the diamond-SU icon.svg robot (NEVER used again).
import math, os, zipfile
from PIL import Image, ImageFilter, ImageDraw, ImageFont
from collections import deque

import sys
# Panel geometry per device (the recipe law): redfin = 1080x2280,
# crosshatch = 1080x2160. Usage: bootanim-gen.py [W H] (defaults = redfin).
W, H, FPS = (int(sys.argv[1]) if len(sys.argv) > 2 else 1080), (int(sys.argv[2]) if len(sys.argv) > 2 else 2280), 60
BG = (13, 15, 18)          # #0d0f12 brand dark
GREEN = (61, 220, 132)      # #3ddc84
ICONBG = (12, 15, 24)         # the 1024 render's dark navy field (corner)
ICON_TOL = 8                  # the field carries a subtle vignette; ±8
# ---- extract the robot from the 1024 hero render (border-flood) ----
_src = Image.open("/tmp/bootanim/hero-superman.jpg").convert("RGBA")
_w, _h = _src.size
_px = _src.load()
def _is_tile(p):
    return abs(p[0]-ICONBG[0]) < ICON_TOL and abs(p[1]-ICONBG[1]) < ICON_TOL \
           and abs(p[2]-ICONBG[2]) < ICON_TOL
_seen = bytearray(_w * _h)
_q = deque()
for _x in range(_w):
    for _y in (0, _h-1):
        if _is_tile(_px[_x, _y]): _q.append((_x, _y)); _seen[_x + _y*_w] = 1
for _y in range(_h):
    for _x in (0, _w-1):
        if _is_tile(_px[_x, _y]) and not _seen[_x + _y*_w]:
            _q.append((_x, _y)); _seen[_x + _y*_w] = 1
while _q:
    _x, _y = _q.popleft()
    _px[_x, _y] = (0, 0, 0, 0)
    for _nx, _ny in ((_x-1,_y),(_x+1,_y),(_x,_y-1),(_x,_y+1)):
        if 0 <= _nx < _w and 0 <= _ny < _h and not _seen[_nx + _ny*_w]:
            _seen[_nx + _ny*_w] = 1
            if _is_tile(_px[_nx, _ny]): _q.append((_nx, _ny))
robot = _src.crop(_src.getbbox())   # tighten to the robot itself

# owner pass 1: icon about 1/2 the size (the approved display proportion;
# the 512-source robot upscales 1.2x to it — flat cartoon art, LANCZOS)
ICON_PX = 440

# pre-render robot scales for the intro (ease-out scale 0.86 -> 1.0)
def robot_at(scale):
    s = int(ICON_PX * scale)
    w = int(robot.size[0] * s / robot.size[1])
    return robot.resize((w, s), Image.LANCZOS)

# glow sprite: the robot silhouette tinted green, heavily blurred
glow_src = Image.new("RGBA", robot.size, (0, 0, 0, 0))
px = robot.load(); gx = glow_src.load()
for y in range(robot.size[1]):
    for x in range(robot.size[0]):
        a = px[x, y][3]
        if a: gx[x, y] = (GREEN[0], GREEN[1], GREEN[2], a)
glow_big = glow_src.filter(ImageFilter.GaussianBlur(48))

def frame(gl_alpha, r_img, bob, tag):
    img = Image.new("RGB", (W, H), BG)
    # centered glow under the robot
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

os.makedirs("part0", exist_ok=True); os.makedirs("part1", exist_ok=True)

# ---- part0: intro (60 frames, 1s): fade + scale-in + glow bloom ----
for i in range(60):
    t = i / 59.0
    ease = 1 - (1 - t) ** 3
    scale = 0.86 + 0.14 * ease
    r = robot_at(scale)
    fa = int(255 * ease)
    if fa < 255:
        a = r.getchannel("A").point(lambda v: int(v * fa / 255)); r.putalpha(a)
    frame(int(150 * ease), r, 0, "intro").save(f"part0/{i:03d}.png", optimize=True)

# ---- part1: seamless loop (60 frames, 1s): breathing glow + tiny bob ----
for i in range(60):
    s = math.sin(2 * math.pi * i / 60)
    bob = int(8 * s)
    frame(90 + int(45 * s), robot_at(1.0), bob, "loop").save(f"part1/{i:03d}.png", optimize=True)

# ---- desc.txt: stock token shapes verbatim (paths + color swapped) ----
with open("desc.txt", "w") as f:
    f.write(f"{W} {H} {FPS} 1\n")
    f.write(f"p 1 0 part0 #0d0f12 -1\n")
    f.write(f"p 0 0 part1 #0d0f12 -1\n")

# ---- package: STORED zip (never deflated — the parser requires it) ----
with zipfile.ZipFile("/tmp/bootanim/bootanimation.zip", "w", zipfile.ZIP_STORED) as z:
    z.write("desc.txt")
    for d in ("part0", "part1"):
        for n in sorted(os.listdir(d)):
            z.write(f"{d}/{n}")
print("zip:", os.path.getsize("/tmp/bootanim/bootanimation.zip"), "bytes")
