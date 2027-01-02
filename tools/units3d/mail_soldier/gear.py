"""Weapon and shield against the body they go with, on every clip of an installed file. Runs in Blender for its BVH:

  Blender -b --factory-startup --python tools/units3d/mail_soldier/gear.py -- UNIT.glb [STEP [GEAR.glb]]
Every STEP-th frame (3) is bent as the game bends it. Per clip and piece: in how many of the frames it cuts the body
(the hands are left out, they hold it), and how deep its worst corner stands under the skin, in millimetres. GEAR.glb
lends its weapon and shield to a unit that has none yet, on the same skeleton.
"""
import sys
from pathlib import Path

import numpy as np
from mathutils.bvhtree import BVHTree

sys.path.insert(0, str(Path(__file__).parent))
from glb import Glb, clip_worlds  # noqa: E402

HAND = ("hand", "thumb", "index", "middle", "ring", "pinky", "cc_weapon")


def skinned(g):
    """Joints, weights and corners of the file's one mesh, its triangles, and how much of a corner goes with some bones."""
    p = g.j["meshes"][0]["primitives"][0]
    at = {k: g.array(p["attributes"][k]) for k in ("POSITION", "JOINTS_0", "WEIGHTS_0")}
    names = [g.j["nodes"][i]["name"] for i in g.j["skins"][0]["joints"]]
    v = np.c_[at["POSITION"], np.ones(len(at["POSITION"]))]
    held = lambda *starts: (np.isin(at["JOINTS_0"], [i for i, n in enumerate(names) if any(s in n for s in starts)])
                            * at["WEIGHTS_0"]).sum(1)
    return at, v, g.array(p["indices"]).reshape(-1, 3), held


def posed(w, at, v):
    return np.einsum("ijk,ik->ij", (w[:, :3][at["JOINTS_0"]] * at["WEIGHTS_0"][..., None, None]).sum(1), v)


def main(path, step=3, gear=None):
    g = Glb(path)
    at, v, f, held = skinned(g)
    bind = g.array(g.j["skins"][0]["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
    body = f[~((held(*HAND) > 0.3)[f].any(1))]
    at2, v2, f2, held2 = skinned(Glb(gear)) if gear else (at, v, f, held)
    pieces = {"weapon": f2[(held2("cc_weapon.r") > 0.99)[f2].all(1)], "shield": f2[(held2("cc_weapon.l") > 0.99)[f2].all(1)]}
    print("clip".ljust(20), "frames | weapon: cuts, deepest mm | shield")
    for clip in g.j["animations"]:
        worlds = clip_worlds(g, clip)[0][::step] @ bind
        row = {k: [0, 0.0] for k in pieces}
        for w in worlds:
            q = posed(w, at, v)
            tree = BVHTree.FromPolygons(q.tolist(), body.tolist())
            q = posed(w, at2, v2)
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
    main(a[0], *(int(x) for x in a[1:2]), *a[2:3])
