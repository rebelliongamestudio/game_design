#!/usr/bin/env python3
"""The cart a town sends out to a column that passes it, in three parts: the cart, its wheels about the
middle of their axle, so that they can turn, and its load, so that it can go home empty.

  python3 tools/units3d/supply_cart/build.py [--out <folder>]

Built by hand with the masons of the 3D map's small things (tools/map3d/palaces/hand_house.py): the
wheels are the hay cart's (tools/map3d/farm_things), the sacks the quays' (tools/map3d/piers). Those are
twice life size, as what stands on the land is; this cart is drawn with the figures, so it is written in
their metres, life size: SCALE.

It faces -Z as every figure does. The horse before it stands at the shafts' end
(scenes/models/units/supply_cart.tscn). Each part has one surface on the merchants' atlas
(assets/3D/buildings/town_kit/), bound to its material in that scene.
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
for part in ("palaces", "farm_things", "piers"):
    sys.path.insert(0, os.path.join(ROOT, "tools", "map3d", part))
import build_farm_things as farm  # noqa: E402
import build_palaces as bp  # noqa: E402
import hand_house as hh  # noqa: E402
import pier_parts as piers  # noqa: E402
from hand_house import TIMBER, Kit, block, timber  # noqa: E402

SCALE = 0.5
AXLE = 1.3                    # the wheels' middle over the ground, twice life size
BED = (-2.7, 2.7)             # the bed's back and front
SHAFTS = 7.2                  # how far before the axle they reach: to the horse's shoulder
RIM = 24                      # the sides of a wheel's rim: it turns before the camera, so no corner may show
HORSE = 3.1                   # how far before the cart's middle the horse stands (supply_cart.tscn), in metres
# The harness lies round the horse's body as it is over his WALK and IDLE (spy.glb), in his own metres,
# facing -z: the ring's middle, its way up, and (degrees from the top, how far from the middle) for one side.
BACK = ((0.0, 1.25, 0.4), (0.0, 1.0, 0.0), ((0, 0.395), (15, 0.395), (30, 0.40), (45, 0.375), (60, 0.335), (75, 0.31), (90, 0.30)))
COLLAR = ((0.0, 1.4, -0.515), (0.0, 0.908, 0.42),
    ((0, 0.35), (20, 0.32), (40, 0.25), (60, 0.20), (90, 0.19), (115, 0.26), (135, 0.31), (160, 0.335), (180, 0.34)))
TRACE = 5                     # the point of the collar the shaft's end is tied to
OUT = os.path.join(ROOT, "assets", "3D", "units", "supply_cart")


def timbered(k):
    """A kit's timber laid on the atlas's oak, in the picture's own colours."""
    def one(mason, rect):
        return hh.lay(mason.out[TIMBER], bp.TILE_M[TIMBER], *hh.MERCHANTS[rect], grain=True)
    return hh.join(one(k.oak, "beam"), one(k.pale, "plank"))


def shaft(side, z):
    """The middle of a shaft at `z`: it narrows and rises towards the horse."""
    far = (z - BED[0] - 0.2) / (SHAFTS - BED[0] - 0.2)
    return (side * (0.95 - 0.09 * far), 1.7 + 0.35 * far, z)


def by_the_horse(p):
    """A point in the horse's metres, where he stands before the cart, in the cart's own."""
    return (p[0] / SCALE, p[1] / SCALE, (HORSE - p[2]) / SCALE)


def round_him(ring, side):
    middle, up, points = ring
    return [(side * r * math.sin(math.radians(a)), middle[1] + up[1] * r * math.cos(math.radians(a)),
        middle[2] + up[2] * r * math.cos(math.radians(a))) for a, r in points]


def strap(m, points, wide, thick):
    placed = [by_the_horse(p) for p in points]
    for a, b in zip(placed, placed[1:]):
        timber(m, a, b, wide / SCALE, thick / SCALE, TIMBER)


def harness():
    """A strap over the horse's back that carries both shafts, and one from each shaft's end to his collar."""
    m = Kit().oak
    for s in (-1, 1):
        strap(m, round_him(BACK, s) + [(s * 0.44, 1.03, 0.4)], 0.075, 0.02)
        strap(m, round_him(COLLAR, s), 0.06, 0.05)
        strap(m, [(s * 0.435, 1.04, -0.44), round_him(COLLAR, s)[TRACE]], 0.035, 0.03)
        for z in (0.4, -0.44):                                       # the loops the shafts lie in
            x, y, at = shaft(s, by_the_horse((0.0, 0.0, z))[2])
            block(m, x - 0.125, x + 0.125, y - 0.135, y + 0.135, at - 0.075, at + 0.075, TIMBER)
    return hh.lay(m.out[TIMBER], bp.TILE_M[TIMBER], *hh.MERCHANTS["iron"], grain=True)   # leather: the atlas's flat dark


def cart():
    """The cart, its shafts towards +z and level, as they lie along a horse's sides."""
    k = Kit()
    back, front = BED
    block(k.pale, -1.25, 1.25, 1.6, 1.8, back, front)
    for s in (-1, 1):
        timber(k.oak, shaft(s, back + 0.2), shaft(s, SHAFTS), 0.2, 0.22)
        timber(k.oak, (s * 1.62, 2.95, back - 0.1), (s * 1.62, 2.95, front + 0.1), 0.15, 0.15)
        timber(k.pale, (s * 1.43, 2.38, back), (s * 1.43, 2.38, front), 0.09, 0.32)
        for i in range(6):
            z = back + 0.1 + (front - back - 0.2) * i / 5.0
            timber(k.pale, (s * 1.22, 1.75, z), (s * 1.64, 3.05, z), 0.11, 0.11)
    for z in (back, front):
        for y in (2.15, 2.75):
            timber(k.pale, (-1.45, y, z), (1.45, y, z), 0.09, 0.34)
    timber(k.oak, (-1.0, 1.95, front + 0.55), (1.0, 1.95, front + 0.55), 0.16, 0.16)   # the bar the shafts are tied by
    return hh.join(timbered(k), harness())


def wheels():
    k = Kit()
    farm.wheels(k, 1.78, AXLE, RIM)
    return timbered(k)


def load():
    """Its sacks: a layer across the bed, a second along it, and one on top."""
    sacks = [(-0.03, 1.78, z, 3 * (-1) ** i) for i, z in enumerate((-2.0, -1.0, 0.0, 1.0, 2.0))]
    sacks += [(x, 2.36, z, 90 + 5 * x * z) for x in (-0.55, 0.55) for z in (-1.5, 0.3)]
    sacks += [(0.1, 2.38, 1.75, 8), (0.0, 2.95, -0.6, 74)]
    yard = piers.Yard()
    piers.sacks(yard, sacks)
    return yard.surface()


def main():
    out = sys.argv[2] if sys.argv[1:2] == ["--out"] else OUT
    os.makedirs(out, exist_ok=True)
    for name, surface in (("supply_cart", cart()), ("supply_wheels", wheels()), ("supply_load", load())):
        # turned about to face -Z, in the figures' metres
        turned = dict(surface, p=[[-x * SCALE, y * SCALE, -z * SCALE] for x, y, z in surface["p"]],
            n=[[-x, y, -z] for x, y, z in surface["n"]], t=[[-x, y, -z, w] for x, y, z, w in surface["t"]])
        bp.write_glb(os.path.join(out, name + ".glb"), name, {"wall": turned})
        print(name, len(turned["p"]) // 3, "triangles")


if __name__ == "__main__":
    main()
