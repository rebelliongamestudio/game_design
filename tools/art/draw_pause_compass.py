#!/usr/bin/env python3
"""Draws the compass that lies over the map while time stands (Map3DPauseCompass): a line engraving,
pale vellum with sepia shade, its middle left open for the pause sign.

    python3 tools/art/draw_pause_compass.py
"""
import math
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


def ticks(d, r0, r1, step, w, a=255):
    deg = 0.0
    while deg < 360 - 1e-6:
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


big = Image.new("RGBA", (N, N), (*PALE, 0))
rose(big)
big.resize((SIZE, SIZE), Image.LANCZOS).save(OUT / "pause_rose.png")
