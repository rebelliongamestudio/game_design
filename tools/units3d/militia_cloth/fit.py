"""The archer's man set on the infantry's skeleton, and what each vertex follows.

  python3 tools/units3d/militia_cloth/fit.py ARCHER.npz INFANTRY.npz INFANTRY.glb OUT.npz
Both .npz are `dump.py`'s. The skeleton does not move, since the clips are the infantry's: the man moves onto it. The
two skeletons have the same bones and nearly the same lengths, so each bone carries its own share of him from where it
lies in his rig to where it lies in the infantry's, and he keeps the weights he has as an archer
but at the sleeves' heads, in the coat's skirt and its fastenings, at the hood's collar and at the ball of the foot.
"""
import sys
from pathlib import Path
from types import SimpleNamespace

import numpy as np
from scipy.spatial import cKDTree

MAIL = Path(__file__).resolve().parent.parent / "mail_soldier"
sys.path.insert(0, str(MAIL))
from glb import Glb, clip_worlds  # noqa: E402
from rig import STEP, arc, blend, even, four, guard_pose, smooth, taken  # noqa: E402

COAT, FACE, TROUSERS, BELT, HOOD, SLEEVES, BOOTS = 0, 2, 4, 5, 8, (10, 12), (1, 7)        # the import's parts (the archers' README)
HELMET = (3, 21, 22)                            # with its two rivets: the kettle hat takes its place (`hat.py`)
TOGGLES = (13, 14, 16, 17, 23, 25, 27, 28, 36, 37, 38, 39, 40, 41, 45, 46, 47)
CAP = (0.19, 0.28)                              # from the coat's armhole out to where the sleeve is the arm's alone
ARMHOLE = (0.045, 1.335, 0.076, 0.092)          # middle (y, z) and half sizes of the coat's armhole
EDGE = 0.030                                    # how far inside the hood's edge a covered face of breast or back is left out
BALL = 0.055                                    # how far the shoulder stands out of it
TWIST = (0.18, 0.28)                            # where the upper arm turns about itself
TUCK = 0.010                                    # how far a sleeve's head is drawn in under the hood
HEEL = 0.016                                    # how far the heel's edge is rounded up
SKIRT = (1.02, 0.88)                            # from the belt down to where the coat follows the leg
STRAP = (1.03, 0.99)                            # from the belt down to where its loose end follows the skirt
OFF = 0.012                                     # how far the loose end stands off the cloth
COLLAR = (1.475, 1.535)                         # from the hood's shoulders up to where its collar goes with the head


def node(bone):
    """The bone's name in the game's file."""
    return {"head.x": "head"}.get(str(bone), str(bone))


def carries(a, b):
    """Per bone the matrix that takes what follows it from the archer's rest to the infantry's."""
    out = np.tile(np.eye(4), (len(a["bones"]), 1, 1))
    for k, bone in enumerate(str(x) for x in a["bones"]):
        h, t, h2, t2 = (x.copy() for x in (a["rest"][k, :3, 3], a["tail"][k], b["rest"][k, :3, 3], b["tail"][k]))
        if bone.startswith(("foot", "toes")):                   # about the upright only: the sole stays flat
            h[2] = t[2] = h2[2] = t2[2] = 0
        turn = arc(t - h, t2 - h2)
        if bone.startswith(("root", "spine", "neck", "head", "shoulder")):
            turn = np.eye(3)                                     # the trunk stands upright in both: it only shifts
        d, long = t2 - h2, np.linalg.norm(t2 - h2) / np.linalg.norm(t - h)
        d /= np.linalg.norm(d)
        limb = bone.startswith(("c_arm", "arm", "forearm", "thigh", "leg"))
        m = (np.eye(3) + (long - 1) * np.outer(d, d) * limb) @ turn
        out[k, :3, :3], out[k, :3, 3] = m, h2 - m @ h
    return out


def shoulder_balls(man, f, part):
    """The import closes the coat's armhole with a hollow. It becomes a round shoulder under the sleeve's head, so that a
    lifted arm grows out of cloth and not out of a hole."""
    ids = np.unique(f[part == COAT])
    ids = ids[np.abs(man.v[ids, 0]) > 0.150]
    x, y, z = man.v[ids].T
    out = np.hypot((y - ARMHOLE[0]) / ARMHOLE[2], (z - ARMHOLE[1]) / ARMHOLE[3])
    man.v[ids, 0] += np.sign(x) * BALL * np.sqrt(np.clip(1 - out ** 2, 0, 1))


def sleeve_heads(man, f, part):
    """The head of a sleeve goes with the coat it is set into, so no gap opens at the armhole as the arm comes down."""
    coat = np.unique(f[part == COAT])
    for p in SLEEVES:
        ids = np.unique(f[part == p])
        x = np.abs(man.v[ids, 0])
        for side in (".l", ".r"):                                # all the upper arm's twist lies close under the armhole
            upper = [man.bones.index(n + side) for n in ("c_arm_twist_offset", "arm_stretch")]
            own, k = man.w[np.ix_(ids, upper)].sum(1), smooth(x, *TWIST)
            man.w[np.ix_(ids, upper)] = np.stack([own * (1 - k), own * k], 1)
        k = smooth(x, *CAP)[:, None]
        man.w[ids] = man.w[ids] * k + taken(man.v[ids], man.v[coat], man.w[coat]) * (1 - k)
        even(man, ids, 4)
        x, _, z = man.v[ids].T
        man.v[ids, 2] -= TUCK * smooth(np.abs(x), 0.27, 0.22) * smooth(z, 1.40, 1.44)
    # the hood goes with what it lies on
    ids = np.unique(f[part == HOOD])
    under = np.unique(f[np.isin(part, (COAT, *SLEEVES))])
    k = smooth(cKDTree(man.v[under]).query(man.v[ids])[0], 0.060, 0.030)[:, None]
    man.w[ids] = man.w[ids] * (1 - k) + taken(man.v[ids], man.v[under], man.w[under]) * k
    even(man, ids, 4)
    # but its collar with the head, or a head thrown back leaves it and shows the neck
    k = 0.85 * smooth(man.v[ids, 2], *COLLAR)[:, None]
    man.w[ids] *= 1 - k
    man.w[ids, man.bones.index("head.x")] += k[:, 0]


def linings(man, f, part):
    """Cuff and hem are cloth on two sides: both sides at a spot follow the same bones, or the lining comes out."""
    for p, own in [(p, lambda v: np.abs(v[:, 0]) > 0.52) for p in SLEEVES] + [(COAT, lambda v: v[:, 2] < 0.98)]:
        whole = np.unique(f[part == p])
        ids = whole[own(man.v[whole])]
        man.w[ids] = taken(man.v[ids], man.v[whole], man.w[whole], near=0.018)


def strap(man, f, part):
    """The belt's loose end lies on the skirt at the left hip: it goes with the cloth under it and a little off it."""
    coat, ids = np.unique(f[part == COAT]), np.unique(f[part == BELT])
    k = smooth(man.v[ids, 2], *STRAP)[:, None]
    man.w[ids] = man.w[ids] * (1 - k) + taken(man.v[ids], man.v[coat], man.w[coat], near=0.03) * k
    even(man, ids, 4)
    out = man.v[ids] * (1, 1, 0) - (0, 0.01, 0)
    man.v[ids] += out / np.linalg.norm(out, axis=1, keepdims=True) * OFF * k


def toggles(man, f, part):
    """A fastening goes as one piece with the coat it is sewn to."""
    coat = np.unique(f[part == COAT])
    for p in TOGGLES:
        ids = np.unique(f[part == p])
        man.w[ids] = taken(man.v[ids], man.v[coat], man.w[coat]).mean(0)


def throat(man, f, part):
    """The throat a little back, so that it stays behind the collar when the head goes back."""
    ids = np.unique(f[part == FACE])
    ids = ids[man.v[ids, 1] < 0.02]
    man.v[ids, 1] += 0.012 * smooth(man.v[ids, 2], 1.512, 1.485)


def boots(man, f, part, carry, other):
    """His boot is as long as the infantry's, rounded behind like it, and bends at the ball where that one does: the clips set that one down."""
    foot = lambda side: [man.bones.index(n + side) for n in ("foot", "toes_01")]
    for p, side in zip(BOOTS, (".l", ".r")):
        k, ids = foot(side), np.unique(f[part == p])
        theirs = np.flatnonzero(other["w"][:, k].sum(1) > 0.6)
        ankle, ball = other["rest"][k, :3, 3]
        ahead = (ball - ankle) * (1, 1, 0) / np.linalg.norm((ball - ankle)[:2])
        laid = blend(man.w[ids], carry, man.v[ids])
        ours = man.w[ids][:, k].sum(1) > 0.6
        long = ((other["v"][theirs] - ankle) @ ahead).max() / ((laid[ours] - ankle) @ ahead).max()
        m = np.eye(4)
        m[:3, :3] += (long - 1) * np.outer(ahead, ahead)
        m[:3, 3] = ankle - m[:3, :3] @ ankle
        carry[k] = m @ carry[k]
        laid = blend(man.w[ids], carry, man.v[ids])
        back = smooth((laid - ankle) @ ahead, -0.015, -0.068)     # a square heel goes into the ground at a footfall
        man.v[ids, 2] += HEEL * back ** 1.5 * smooth(laid[:, 2], 0.050, 0.010)
        toe = taken(laid, other["v"][theirs], other["w"][np.ix_(theirs, k)])[:, 1]
        own = man.w[ids][:, k].sum(1)
        man.w[np.ix_(ids, k)] = np.stack([own * (1 - toe), own * toe], 1)


def fins(f):
    """Triangles that hang on the body by one edge alone."""
    e = np.sort(np.stack([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]], 1), axis=2)
    _, back, n = np.unique(e.reshape(-1, 2), axis=0, return_inverse=True, return_counts=True)
    return (n[back.reshape(-1, 3)] == 1).sum(1) >= 2


def coat_skirt(man, f, part):
    """Below the belt the coat goes with the leg it lies on, as far as the trousers under it do, so a raised thigh takes
    it along and does not come through. In the middle, back and front, it stays half with either leg."""
    under = np.unique(f[part == TROUSERS])
    ids = np.unique(f[part == COAT])
    ids = ids[man.v[ids, 2] < SKIRT[0]]
    k = smooth(man.v[ids, 2], *SKIRT)[:, None]
    man.w[ids] = man.w[ids] * (1 - k) + taken(man.v[ids], man.v[under], man.w[under], near=0.03) * k
    even(man, ids, 6)


def hits(at, way, tris, far):
    """Which of the rays from `at` along `way` meet a triangle nearer than `far`."""
    a, e1, e2 = tris[:, 0], tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0]
    out = np.zeros(len(at), bool)
    for i, (o, d) in enumerate(zip(at, way)):
        h = np.cross(d, e2)
        det = (e1 * h).sum(1)
        det[np.abs(det) < 1e-12] = 1e-12
        s = o - a
        u, q = (s * h).sum(1) / det, np.cross(s, e1)
        v, t = q @ d / det, (e2 * q).sum(1) / det
        out[i] = ((u >= 0) & (v >= 0) & (u + v <= 1) & (t > 0) & (t < far)).any()
    return out


def under_the_hood(man, f, part):
    """The faces of coat and sleeves that the hood covers from every side: whole, or by the middle. On breast and back
    the hood's edge lifts, so there the middle must be covered EDGE below it too. They are left out: nobody sees them,
    and a turned shoulder brings them out through the mail."""
    hood = man.v[f[part == HOOD]]

    def covered(at):
        out = at - (at * (0, 0, 1) + (0, 0.03, -0.12))
        out /= np.linalg.norm(out, axis=1, keepdims=True)
        yes = at[:, 2] > 1.25
        for lean in ((0, 0, 0), (0, 0, -0.5), (0.4, 0, -0.2), (-0.4, 0, -0.2), (0, 0.4, -0.2), (0, -0.4, -0.2)):
            way = out + lean
            yes[yes] = hits((at - out * 0.02)[yes], (way / np.linalg.norm(way, axis=1, keepdims=True))[yes], hood, 0.13)
        return yes

    own = np.flatnonzero(np.isin(part, (COAT, *SLEEVES)))
    middle = man.v[f[own]].mean(1)
    trunk = (part[own] == COAT) & (np.abs(middle[:, 0]) < 0.14)
    whole = covered(man.v[f[own]].reshape(-1, 3)).reshape(-1, 3).all(1)
    gone = np.zeros(len(f), bool)
    gone[own] = whole | covered(middle) & (~trunk | covered(middle - (0, 0, EDGE)))
    return gone


def main(archer, infantry, glb, out):
    a, b, g = np.load(archer), np.load(infantry), Glb(glb)
    assert list(a["bones"]) == list(b["bones"])
    rest, names = clip_worlds(g, None)
    order = [names.index(node(n)) for n in a["bones"]]
    whole = ~fins(a["f"])
    f, part = a["f"][whole], a["part"][whole]
    man = SimpleNamespace(bones=[str(n) for n in a["bones"]], v=a["v"].copy(), f=f, w=a["w"].copy(), rest=b["rest"], guard=rest[0, order])
    shoulder_balls(man, f, part)
    sleeve_heads(man, f, part)
    coat_skirt(man, f, part)
    linings(man, f, part)
    strap(man, f, part)
    toggles(man, f, part)
    throat(man, f, part)
    carry = carries(a, b)
    boots(man, f, part, carry, b)
    man.w = four(man.w)
    seen = ~under_the_hood(man, f, part) & ~np.isin(part, HELMET)
    poses = [m for clip in g.j["animations"] for m in clip_worlds(g, clip)[0][::STEP, order]]
    laid = blend(man.w, carry, man.v)
    np.savez(out, bones=a["bones"], weights=man.w, carry=carry, rest=b["rest"], guard_bones=man.guard, laid=laid,
             guard=guard_pose(man, carry, poses), f=f[seen], v=a["v"], part=part[seen],
             normal=a["normal"][whole][seen], uv=a["uv"][whole][seen])
    print("moved, largest m: %.3f; lowest point %.4f m" % (np.linalg.norm(laid - man.v, axis=1).max(), laid[:, 2].min()),
          "faces of the helmet and under the hood left out:", (~seen).sum())


if __name__ == "__main__":
    main(*sys.argv[1:5])
