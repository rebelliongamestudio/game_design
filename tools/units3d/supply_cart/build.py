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
OUT = os.path.join(ROOT, "assets", "3D", "units", "supply_cart")


def timbered(k):
    """A kit's timber laid on the atlas's oak, in the picture's own colours."""
    def one(mason, rect):
        return hh.lay(mason.out[TIMBER], bp.TILE_M[TIMBER], *hh.MERCHANTS[rect], grain=True)
    return hh.join(one(k.oak, "beam"), one(k.pale, "plank"))


def cart():
    """The cart, its shafts towards +z and level, as they lie along a horse's sides."""
    k = Kit()
    back, front = BED
    block(k.pale, -1.25, 1.25, 1.6, 1.8, back, front)
    for s in (-1, 1):
        timber(k.oak, (s * 0.95, 1.7, back + 0.2), (s * 0.86, 2.05, SHAFTS), 0.2, 0.22)
        timber(k.oak, (s * 1.62, 2.95, back - 0.1), (s * 1.62, 2.95, front + 0.1), 0.15, 0.15)
        timber(k.pale, (s * 1.43, 2.38, back), (s * 1.43, 2.38, front), 0.09, 0.32)
        for i in range(6):
            z = back + 0.1 + (front - back - 0.2) * i / 5.0
            timber(k.pale, (s * 1.22, 1.75, z), (s * 1.64, 3.05, z), 0.11, 0.11)
    for z in (back, front):
        for y in (2.15, 2.75):
            timber(k.pale, (-1.45, y, z), (1.45, y, z), 0.09, 0.34)
    timber(k.oak, (-1.0, 1.95, front + 0.55), (1.0, 1.95, front + 0.55), 0.16, 0.16)   # the bar the shafts are tied by
    return timbered(k)


def wheels():
    k = Kit()
    farm.wheels(k, 1.78, AXLE)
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
