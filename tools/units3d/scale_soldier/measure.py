"""The scale soldier on every clip, measured beside the heavy infantryman:

  python3 tools/units3d/scale_soldier/measure.py RIG_IN.npz RIG_OUT.npz CLIPS.glb [STEP] [CLIP ...]
Per clip, in millimetres: how far one layer comes out through the one over it (the third deepest point of the worst
frame; for the loose skirt against the spot nearest to it in that frame), the lowest point under the ground beside the
heavy infantryman's, and how far a planted sole slides beside his. Then the edges that are drawn out to more than twice their length. Written with the tools of `../mail_soldier/measure.py`.
"""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "mail_soldier"))
from measure import covers, normals, through  # noqa: E402
from pose import Men  # noqa: E402
from scipy.spatial import cKDTree  # noqa: E402

LAYERS = [("hose", "skirt"), ("hose", "hem"), ("hem", "skirt"), ("undersleeve_l", "sleeve_l"), ("undersleeve_r", "sleeve_r"),
          ("undersleeve_l", "bracer_l"), ("undersleeve_r", "bracer_r"), ("hand_l", "bracer_l"), ("hand_r", "bracer_r"),
          ("hose_l", "boot_l"), ("hose_r", "boot_r"), ("hose_l", "knee_l"), ("hose_r", "knee_r"), ("shoe", "boot"),
          ("collar", "torso"), ("neck", "collar"), ("torso", "belt"), ("skirt", "belt")]


LOOSE = LAYERS[:3]                              # the skirt falls as it will: no spot of it stays over the same spot


def near(m, under, over):
    """What `beyond` asks for: the points below, and the faces above that look outward as he stands."""
    f = m.faces(over)
    n, c = normals(m.laid, f), m.laid[f].mean(1)
    f = f[(n * (c - (0, 0.03, 0)))[:, :2].sum(1) > 0]
    ids = m.of(under)
    return (ids[m.laid[ids, 2] > m.laid[f.ravel(), 2].min()], f)


def beyond(v, pair):
    """How far each point stands out of the spot of the layer above that is nearest to it in this frame."""
    ids, f = pair
    c, n = v[f].mean(1), normals(v, f)
    far, at = cKDTree(c).query(v[ids])
    d = v[ids] - c[at]
    up = (d * n[at]).sum(1)
    beside = np.sqrt((far ** 2 - up ** 2).clip(0))
    return np.where((beside < 0.02) & (up < 0.06), up, 0)


class Man(Men):
    def _own(self, name):                                       # `sleeve` is no `undersleeve`, `knee` no `kneestrap`
        return [i for i, n in enumerate(self.names) if n == name or n.startswith(name + "_")]


def one(job):
    src, rig, glb, step, clip = job
    m = Man(src, rig, glb)
    pairs = [near(m, a, b) if (a, b) in LOOSE else covers(m.laid, m.of(a), m.faces(a), m.faces(b)) for a, b in LAYERS]
    worlds = m.worlds(clip)
    e = np.unique(np.sort(np.concatenate([m.f[:, [0, 1]], m.f[:, [1, 2]], m.f[:, [2, 0]]]), axis=1), axis=0)
    rest = np.linalg.norm(m.laid[e[:, 0]] - m.laid[e[:, 1]], axis=1)
    deep, low, long, where = np.zeros(len(LAYERS)), [], 0, {}
    part = np.zeros(len(m.laid), int)
    part[m.f.ravel()] = np.repeat(m.face_part, 3)
    for w in worlds[::step]:
        mine, theirs = m.mail(w), m.infantry(w)
        low.append((mine[:, 2].min(), theirs[m.inf_body, 2].min()))
        for j, p in enumerate(pairs):
            if len(p[0]):
                deep[j] = max(deep[j], np.sort((beyond if LAYERS[j] in LOOSE else through)(mine, p))[-3:].min())
        now = np.linalg.norm(mine[e[:, 0]] - mine[e[:, 1]], axis=1)
        drawn = (now > 2 * rest) & (now > 0.02)
        long = max(long, int(drawn.sum()))
        for k in part[e[drawn, 0]]:
            where[m.names[k]] = where.get(m.names[k], 0) + 1
    return clip, len(worlds), deep * 1000, np.array(low).min(0) * 1000, m.slide(worlds), long, max(where, key=where.get) if where else ""


def main(src, rig, glb, step=4, *clips):
    clips = clips or [a["name"] for a in Man(src, rig, glb).glb.j["animations"]]
    short = lambda s: s.replace("undersleeve", "us").replace("sleeve", "sl").replace("bracer", "br").replace("hose", "ho").replace("skirt", "sk")
    print("clip".ljust(18), "fr", " ".join(("%s>%s" % (short(a), short(b)))[:9].rjust(9) for a, b in LAYERS), "| ground his/hi | slide his/hi | drawn")
    worst = np.zeros(len(LAYERS))
    with ProcessPoolExecutor(6) as pool:
        for clip, n, deep, low, slide, long, where in pool.map(one, [(src, rig, glb, int(step), c) for c in clips]):
            worst = np.maximum(worst, deep)
            print(clip.ljust(18), n, " ".join(("%.0f" % d).rjust(9) for d in deep), "|%5.0f%5.0f |%5.0f%5.0f | %d %s" % (*low, *slide, long, where))
    print("worst".ljust(21), " ".join(("%.0f" % d).rjust(9) for d in worst))


if __name__ == "__main__":
    main(*sys.argv[1:4], *sys.argv[4:])
