"""The militiaman on every clip, beside the infantry, bent as the game bends them:

  python3 tools/units3d/militia_cloth/measure.py FIT.npz MILITIA.glb INFANTRY.glb [STEP]
Per clip, in millimetres: how far trousers, sleeves and belt come out through what covers them (the third deepest point
of the worst frame), the lowest point beside the infantry's, and how far a planted sole slides beside the infantry's.
"""
import importlib.util
import sys
from multiprocessing import Pool

import numpy as np

import fit                                      # puts mail_soldier's folder on the path
from glb import UP, Glb, clip_worlds
from rig import blend

_spec = importlib.util.spec_from_file_location("layers", fit.MAIL / "measure.py")
layers = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(layers)

LAYERS = [("trousers>coat", (4,), (0,)), ("sleeves>coat", (10, 12), (0,)), ("sleeves>hood", (10, 12), (8,)),
          ("coat>hood", (0,), (8,)),
          ("coat>belt", (0,), (5,)), ("trousers>boots", (4,), (1, 7))]
M = {}


class Man:
    def __init__(self, path):
        g = self.g = Glb(path)
        rest, self.joints = clip_worlds(g, None)
        self.back = np.linalg.inv(rest[0])
        at = g.j["meshes"][0]["primitives"][0]["attributes"]
        self.v = (g.array(at["POSITION"]).astype(float) @ UP[:3, :3].T) * (-1, -1, 1)
        self.w = np.zeros((len(self.v), len(self.joints)))
        np.add.at(self.w, (np.arange(len(self.v))[:, None], g.array(at["JOINTS_0"])), g.array(at["WEIGHTS_0"]).astype(float))
        gear = [self.joints.index("cc_weapon" + s) for s in (".l", ".r")]
        self.body = self.w[:, gear].sum(1) < 0.5

    def slide(self, worlds):
        """The furthest a sole's point travels over the ground in one frame while its foot stands."""
        worst = 0.0
        for side in (".l", ".r"):
            foot = [self.joints.index(n + side) for n in ("foot", "toes_01")]
            ids = np.flatnonzero(self.w[:, foot].sum(1) > 0.9)
            ids = ids[self.v[ids, 2] < self.v[ids, 2].min() + 0.006]
            q = np.stack([blend(self.w[ids], m @ self.back, self.v[ids]) for m in worlds])
            still = np.linalg.norm(np.diff(worlds[:, foot[0], :3, 3], axis=0), axis=1) < 0.002
            down = (q[1:, :, 2] < q[..., 2].min() + 0.008) & still[:, None]
            worst = max(worst, (np.linalg.norm(np.diff(q, axis=0)[..., :2], axis=-1) * down).max(initial=0))
        return worst


def load(fitted, mine, theirs, step):
    d = np.load(fitted)
    M.update(men=(Man(mine), Man(theirs)), d={k: d[k] for k in ("weights", "guard", "laid", "f", "part")}, step=step)
    M["order"] = [M["men"][0].joints.index(fit.node(b)) for b in d["bones"]]
    faces = lambda parts: d["f"][np.isin(d["part"], parts)]
    M["pairs"] = [layers.covers(d["laid"], np.unique(faces(a)), faces(a), faces(b)) for _, a, b in LAYERS]


def clip(k):
    he, inf = M["men"]
    worlds = clip_worlds(he.g, he.g.j["animations"][k])[0]
    deep, at, low = np.zeros(len(LAYERS)), np.zeros(len(LAYERS), int), []
    for i in range(0, len(worlds), M["step"]):
        m = worlds[i] @ he.back
        v = blend(M["d"]["weights"], m[M["order"]], M["d"]["guard"])
        low.append((v[:, 2].min(), blend(inf.w[inf.body], m, inf.v[inf.body])[:, 2].min()))
        for j, pair in enumerate(M["pairs"]):
            x = np.sort(layers.through(v, pair))[-3:].min() if len(pair[0]) > 2 else 0
            if x > deep[j]:
                deep[j], at[j] = x, i
    return he.g.j["animations"][k]["name"], len(worlds), deep * 1000, at, np.min(low, 0) * 1000, he.slide(worlds) * 1000, inf.slide(worlds) * 1000


def main(fitted, mine, theirs, step=3):
    print("clip".ljust(20), "frames", " ".join(n.rjust(16) for n, _, _ in LAYERS), "| ground his/inf | slide his/inf")
    n = len(Glb(mine).j["animations"])
    with Pool(4, load, (fitted, mine, theirs, step)) as pool:
        for name, frames, deep, at, low, a, b in pool.imap(clip, range(n)):
            print(name.ljust(20), str(frames).rjust(6), " ".join(("%.0f @%d" % x).rjust(16) for x in zip(deep, at)),
                  "| %5.0f %5.0f | %5.1f %5.1f" % (*low, a, b))


if __name__ == "__main__":
    main(*sys.argv[1:4], *(int(x) for x in sys.argv[4:5]))
