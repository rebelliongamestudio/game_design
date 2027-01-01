"""The mail soldier on every clip, measured against the infantry. `pose.py`'s two men, frame by frame:

  python3 tools/units3d/mail_soldier/measure.py RIG_IN.npz RIG_OUT.npz INFANTRY.glb [STEP [AXEMEN.glb]]
With AXEMEN.glb the clips, and the man beside him, are the axemen's; both files as they stood with the old man in them.
Per clip, in millimetres: how far one layer comes out through the one over it (the third deepest
point of the worst frame),
the lowest point under the ground beside the infantry's, how far a planted sole slides beside the infantry's, and how
the hands lie on the grips.
"""
import sys

import numpy as np

from pose import Men

# (what lies under, what lies over it)
LAYERS = [("hose", "skirt"), ("hose", "hem"), ("hem", "skirt"), ("sleeve_l", "vambrace_l"), ("sleeve_r", "vambrace_r"),
          ("hand_l", "vambrace_l"), ("hand_r", "vambrace_r"), ("hose_l", "greave_l"), ("hose_r", "greave_r"),
          ("hose_l", "knee_l"), ("hose_r", "knee_r"), ("shoe_l", "greave_l"), ("shoe_r", "greave_r"), ("mantle", "jacket"),
          ("sleeve", "jacket"),
          # the lamellar and the leather soldier's
          ("sleeve_l", "splint_l"), ("sleeve_r", "splint_r"), ("sleeve_l", "guard_l"), ("sleeve_r", "guard_r"), ("cuirass", "guard"),
          ("sleeve_l", "armstrap_l"), ("sleeve_r", "armstrap_r"), ("sleeve", "cuirass"), ("collar", "cuirass"), ("neck", "collar"),
          ("head", "collar"), ("hose_l", "boot_l"), ("hose_r", "boot_r"), ("skirt", "belt"), ("skirt", "belt_end"), ("cuirass", "belt")]


def normals(v, f):
    t = v[f]
    n = np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)


def covers(v, under, f_under, f_over, reach=0.045):
    """The spot of the layer above that lies over each point of the layer below, straight out from it, with him standing:
    (points, their three corners, the corners' shares). A point with nothing above it is left out."""
    n = np.zeros_like(v)
    np.add.at(n, f_under, np.repeat(normals(v, f_under)[:, None], 3, axis=1))
    n = n[under] / np.maximum(np.linalg.norm(n[under], axis=1, keepdims=True), 1e-12)
    a, e1, e2 = v[f_over[:, 0]], v[f_over[:, 1]] - v[f_over[:, 0]], v[f_over[:, 2]] - v[f_over[:, 0]]
    out = [[], [], []]
    for i, d in zip(under, n):
        h = np.cross(d, e2)
        det = np.einsum("ij,ij->i", e1, h)
        ok = det < -1e-14                                       # seen from inside: the face looks away
        det = np.where(ok, det, 1)
        s = v[i] - a
        q = np.cross(s, e1)
        x, y, t = np.einsum("ij,ij->i", s, h) / det, q @ d / det, np.einsum("ij,ij->i", e2, q) / det
        ok &= (x >= 0) & (y >= 0) & (x + y <= 1) & (t > 0) & (t < reach)
        if ok.any():
            k = np.where(ok, t, 9).argmin()
            out[0].append(i), out[1].append(f_over[k]), out[2].append((1 - x[k] - y[k], x[k], y[k]))
    return [np.array(x) for x in out]


def through(v, pair):
    """How far each point stands out of the spot that covered it."""
    under, corners, share = pair
    return np.einsum("ij,ij->i", v[under] - np.einsum("ij,ijk->ik", share, v[corners]), normals(v, corners))


def sunk(m, v):
    """How far the belt's hanging end lies under the cloth it should hang on: from each of the strap's outer corners and
    the middles between them straight out from the strap, the first skirt or hem met within 45 mm; millimetres, the worst."""
    if "belt_tail" not in m.names:
        return 0.0
    cuts = m.of("belt_tail").reshape(-1, 4)                     # as `build.py` laid them, corners 1 and 2 to the front
    outer = cuts[:, 1:3]
    f = np.vstack([m.faces("skirt"), m.faces("hem")])
    a, e1, e2 = v[f[:, 0]], v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]
    mid = v[outer].mean(1)
    inner = v[cuts].mean(1)
    worst = 0.0
    for p, d in zip(np.vstack([v[outer[:, 0]], v[outer[:, 1]], mid]), np.tile(mid - inner, (3, 1))):
        d = d / np.linalg.norm(d)
        h = np.cross(d, e2)
        det = np.einsum("ij,ij->i", e1, h)
        det = np.where(np.abs(det) < 1e-14, np.inf, det)
        s = p - a
        q = np.cross(s, e1)
        x, y, far = np.einsum("ij,ij->i", s, h) / det, q @ d / det, np.einsum("ij,ij->i", e2, q) / det
        far = far[(x >= 0) & (y >= 0) & (x + y <= 1) & (far > 0) & (far < 0.045)]
        worst = max(worst, far.min() if len(far) else 0)
    return worst * 1000


def main(src, rig, glb, step=3, other=None):
    m = Men(src, rig, other or glb, glb if other else None)
    parts = lambda n: any(x == n or x.startswith(n + "_") for x in m.names)
    layers = [q for q in LAYERS if parts(q[0]) and parts(q[1])]
    pairs = [covers(m.laid, m.of(a), m.faces(a), m.faces(b)) for a, b in layers]
    total = np.zeros(len(layers))
    head = ["%s>%s" % (a.replace("sleeve", "slv").replace("vambrace", "vmb").replace("greave", "grv"), b.replace("vambrace", "vmb").replace("greave", "grv")) for a, b in layers]
    print("clip".ljust(20), "frames", " ".join(h[:9].rjust(9) for h in head), "| ground his/inf | slide his/inf | belt end sunk")
    for clip in m.clips:
        world = m.worlds(clip)
        deep = np.zeros(len(layers))
        low, buried = [], 0.0
        for k in range(len(world)):
            if k % step:
                continue
            mine, theirs = m.mail(world[k]), m.infantry(world[k])
            low.append((mine[:, 2].min(), theirs[m.inf_body, 2].min()))
            buried = max(buried, sunk(m, mine))
            for j, pair in enumerate(pairs):
                if len(pair[0]):
                    deep[j] = max(deep[j], np.sort(through(mine, pair))[-3:].min())
        total = np.maximum(total, deep)
        slide = m.slide(world)
        low = np.array(low).min(0) * 1000
        print(clip.ljust(20), str(len(world)).rjust(6), " ".join(("%.0f" % (1000 * d)).rjust(9) for d in deep),
              "| %5.0f %5.0f | %5.0f %5.0f | %3.0f" % (*low, *slide, buried))
    print("worst".ljust(27), " ".join(("%.0f" % (1000 * d)).rjust(9) for d in total))


if __name__ == "__main__":
    main(*sys.argv[1:4], *(int(x) for x in sys.argv[4:5]), *sys.argv[5:6])
