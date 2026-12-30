#!/usr/bin/env python3
"""Draws the compass that lies over the map while time stands (Map3DPauseCompass): line engravings,
pale vellum with sepia shade, their middle left open for the pause sign.

    python3 tools/art/draw_pause_compass.py [look ...]     # rose, wheel, ring
"""
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[2] / "assets/2D/ui/compass"
SIZE = 1024
OVER = 4
PALE = (246, 236, 212)
SHADE = (44, 30, 18)
N = SIZE * OVER
C = N / 2


def at(deg, r):
    """The point `r` (share of the half size) out, `deg` clockwise from north."""
    a = math.radians(deg)
    return (C + math.sin(a) * r * C, C - math.cos(a) * r * C)


def ring(d, r, w, a=255):
    r1, w1 = r * C, w * C
    d.ellipse((C - r1, C - r1, C + r1, C + r1), outline=(*PALE, a), width=round(w1))


def line(d, p, q, w, a=255, colour=PALE):
    d.line((p, q), fill=(*colour, a), width=round(w * C))


def ticks(d, r0, r1, step, w, a=255, skip=0):
    deg = 0.0
    while deg < 360 - 1e-6:
        if not skip or round(deg / step) % skip:
            line(d, at(deg, r0), at(deg, r1), w, a)
        deg += step


def point(d, deg, tip, base_r, half, w=0.004):
    """One point of the star: a lit half and a shaded one, meeting on its ridge."""
    t, m = at(deg, tip), at(deg, base_r * 0.35)
    left, right = at(deg - half, base_r), at(deg + half, base_r)
    d.polygon((t, left, m), fill=(*PALE, 235))
    d.polygon((t, right, m), fill=(*SHADE, 150))
    # hatching on the shaded half, as an engraver lays it
    for k in range(1, 14):
        f = k / 14
        a = (t[0] + (m[0] - t[0]) * f, t[1] + (m[1] - t[1]) * f)
        b = (t[0] + (right[0] - t[0]) * f, t[1] + (right[1] - t[1]) * f)
        line(d, a, b, 0.0025, 130)
    for a, b in ((t, left), (t, right), (t, m)):
        line(d, a, b, w)


def open_middle(img, r):
    hole = Image.new("L", img.size, 255)
    ImageDraw.Draw(hole).ellipse((C - r * C, C - r * C, C + r * C, C + r * C), fill=0)
    alpha = Image.composite(img.getchannel("A"), Image.new("L", img.size, 0), hole)
    img.putalpha(alpha)


def rose(img):
    d = ImageDraw.Draw(img)
    ring(d, 0.985, 0.006)
    ring(d, 0.955, 0.003)
    ticks(d, 0.905, 0.955, 5, 0.004)
    ticks(d, 0.93, 0.955, 1, 0.002, 200)
    ring(d, 0.905, 0.003)
    ring(d, 0.60, 0.003, 220)
    ring(d, 0.575, 0.0025, 180)
    for k in range(16):
        if k % 2:
            point(d, k * 22.5, 0.60, 0.21, 9, 0.003)
    for k in range(4):
        point(d, 45 + k * 90, 0.72, 0.235, 14)
    for k in range(4):
        point(d, k * 90, 0.86, 0.25, 19, 0.005)
    open_middle(img, 0.2)
    d = ImageDraw.Draw(img)
    ring(d, 0.215, 0.007)
    ring(d, 0.19, 0.003)


def wheel(img):
    """The game's own compass (assets/2D/ui/compass/compass.png) as an engraving: a ship's wheel."""
    d = ImageDraw.Draw(img)
    for k in range(8):
        deg = k * 45
        # a turned handle, by its half widths along the way out
        shape = ((0.735, 0.022), (0.76, 0.03), (0.785, 0.018), (0.82, 0.03), (0.88, 0.043), (0.94, 0.036), (0.975, 0.016))
        lit = [at(deg, r) for r, _ in shape]
        sides = []
        for s in (-1, 1):
            side = [at(deg + s * math.degrees(math.atan2(h, r)), math.hypot(r, h)) for r, h in shape]
            sides.append(side)
        d.polygon(sides[0] + lit[::-1], fill=(*PALE, 150))
        d.polygon(sides[1] + lit[::-1], fill=(*SHADE, 120))
        for side in sides:
            d.line(side, fill=(*PALE, 255), width=round(0.005 * C), joint="curve")
        line(d, sides[0][-1], sides[1][-1], 0.005)
        for r in (0.76, 0.785):
            h = dict(shape)[r]
            line(d, at(deg - math.degrees(h / r), r), at(deg + math.degrees(h / r), r), 0.004)
        # its spoke, through the rim to the middle
        for s in (-1, 1):
            line(d, at(deg + s * 1.6, 0.56), at(deg + s * 4.2, 0.24), 0.004, 230)
    for r, w in ((0.735, 0.008), (0.71, 0.003), (0.585, 0.003), (0.56, 0.007)):
        ring(d, r, w)
    ticks(d, 0.60, 0.695, 1.5, 0.0018, 120)
    for k in range(8):
        d.ellipse([v + s * 0.012 * C for s in (-1, 1) for v in at(k * 45 + 22.5, 0.648)], fill=(*PALE, 255))
    for k in range(4):
        point(d, 45 + k * 90, 0.43, 0.22, 13, 0.003)
    for k in range(4):
        point(d, k * 90, 0.53, 0.235, 18)
    open_middle(img, 0.2)
    d = ImageDraw.Draw(img)
    ring(d, 0.215, 0.007)
    ring(d, 0.19, 0.003)


def wide(img):
    """No star: only the bearing ring round the middle of the map, and four needles on it."""
    d = ImageDraw.Draw(img)
    ring(d, 0.93, 0.003)
    ring(d, 0.845, 0.0045)
    ticks(d, 0.90, 0.93, 1, 0.0018, 210)
    ticks(d, 0.875, 0.93, 5, 0.003)
    ticks(d, 0.845, 0.93, 15, 0.0045)
    for k in range(4):
        deg = k * 90
        tip, half = (0.985 if k else 0.97), 2.2
        d.polygon((at(deg, tip), at(deg - half, 0.845), at(deg, 0.70)), fill=(*PALE, 240))
        d.polygon((at(deg, tip), at(deg + half, 0.845), at(deg, 0.70)), fill=(*SHADE, 170))
        for s in (-1, 1):
            line(d, at(deg, tip), at(deg + s * half, 0.845), 0.003)
            line(d, at(deg + s * half, 0.845), at(deg, 0.70), 0.003)
    for k in range(4):
        d.ellipse([v + s * 0.009 * C for s in (-1, 1) for v in at(45 + k * 90, 0.80)], fill=(*PALE, 230))


LOOKS = {"rose": rose, "wheel": wheel, "ring": wide}

for name in sys.argv[1:] or LOOKS:
    big = Image.new("RGBA", (N, N), (*PALE, 0))
    LOOKS[name](big)
    big.resize((SIZE, SIZE), Image.LANCZOS).save(OUT / f"pause_{name}.png")
