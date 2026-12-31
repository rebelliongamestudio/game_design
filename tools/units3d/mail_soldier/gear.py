"""Weapon and shield against the body they go with, on every clip of an installed file. Runs in Blender for its BVH:

  Blender -b --factory-startup --python tools/units3d/mail_soldier/gear.py -- UNIT.glb [STEP]
Every STEP-th frame (3) is bent as the game bends it. Per clip and piece: in how many of the frames it cuts the body
(the hands are left out, they hold it), and how deep its worst corner stands under the skin, in millimetres.
"""
import sys
from pathlib import Path

import numpy as np
from mathutils.bvhtree import BVHTree

sys.path.insert(0, str(Path(__file__).parent))
from glb import Glb, clip_worlds  # noqa: E402

HAND = ("hand", "thumb", "index", "middle", "ring", "pinky", "cc_weapon")


def main(path, step=3):
    g = Glb(path)
    p = g.j["meshes"][0]["primitives"][0]
    at = {k: g.array(p["attributes"][k]) for k in ("POSITION", "JOINTS_0", "WEIGHTS_0")}
    f = g.array(p["indices"]).reshape(-1, 3)
    skin = g.j["skins"][0]
    names = [g.j["nodes"][i]["name"] for i in skin["joints"]]
    bind = g.array(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
    v = np.c_[at["POSITION"], np.ones(len(at["POSITION"]))]
    held = lambda *starts: (np.isin(at["JOINTS_0"], [i for i, n in enumerate(names) if any(s in n for s in starts)])
                            * at["WEIGHTS_0"]).sum(1)
    hand = held(*HAND) > 0.3
    pieces = {"weapon": f[(held("cc_weapon.r") > 0.99)[f].all(1)], "shield": f[(held("cc_weapon.l") > 0.99)[f].all(1)]}
    body = f[~hand[f].any(1)]
    print("clip".ljust(20), "frames | weapon: cuts, deepest mm | shield")
    for clip in g.j["animations"]:
        worlds = clip_worlds(g, clip)[0][::step] @ bind
        row = {k: [0, 0.0] for k in pieces}
        for w in worlds:
            at_w = (w[:, :3][at["JOINTS_0"]] * at["WEIGHTS_0"][..., None, None]).sum(1)
            q = np.einsum("ijk,ik->ij", at_w, v)
            tree = BVHTree.FromPolygons(q.tolist(), body.tolist())
            for k, t in pieces.items():
                if not tree.overlap(BVHTree.FromPolygons(q.tolist(), t.tolist())):
                    continue
                row[k][0] += 1
                for i in np.unique(t):
                    near, n, _, far = tree.find_nearest(q[i], 0.06)
                    if near is not None and (q[i] - np.array(near)) @ np.array(n) < -0.7 * far:
                        row[k][1] = max(row[k][1], far * 1000)
        print("GEAR", clip["name"].ljust(18), "%4d" % len(worlds), *("| %4d %5.0f" % tuple(row[k]) for k in pieces))


if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]
    main(a[0], *(int(x) for x in a[1:2]))
