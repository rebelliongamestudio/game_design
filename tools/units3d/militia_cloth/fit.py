"""The archer's man set on the infantry's skeleton, and what each vertex follows.

  python3 tools/units3d/militia_cloth/fit.py ARCHER.npz INFANTRY.npz INFANTRY.glb OUT.npz
Both .npz are `dump.py`'s. The skeleton does not move, since the clips are the infantry's: the man moves onto it. The
two skeletons have the same bones and nearly the same lengths, so each bone carries its own share of him from where it
lies in his rig to where it lies in the infantry's, and he keeps the weights he has as an archer
but at the sleeves' heads, in the coat's skirt and at the ball of the foot.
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

COAT, TROUSERS, HOOD, SLEEVES, BOOTS = 0, 4, 8, (10, 12), (1, 7)                   # the import's parts (the archers' README)
CAP = (0.19, 0.28)                              # from the coat's armhole out to where the sleeve is the arm's alone
TWIST = (0.18, 0.28)                            # where the upper arm turns about itself
TUCK = 0.010                                    # how far a sleeve's head is drawn in under the hood
HEEL = 0.016                                    # how far the heel's edge is rounded up
SKIRT = (1.02, 0.88)                            # from the belt down to where the coat follows the leg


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


def main(archer, infantry, glb, out):
    a, b, g = np.load(archer), np.load(infantry), Glb(glb)
    assert list(a["bones"]) == list(b["bones"])
    rest, names = clip_worlds(g, None)
    order = [names.index(node(n)) for n in a["bones"]]
    whole = ~fins(a["f"])
    f, part = a["f"][whole], a["part"][whole]
    man = SimpleNamespace(bones=[str(n) for n in a["bones"]], v=a["v"].copy(), f=f, w=a["w"].copy(), rest=b["rest"], guard=rest[0, order])
    sleeve_heads(man, f, part)
    coat_skirt(man, f, part)
    carry = carries(a, b)
    boots(man, f, part, carry, b)
    man.w = four(man.w)
    poses = [m for clip in g.j["animations"] for m in clip_worlds(g, clip)[0][::STEP, order]]
    laid = blend(man.w, carry, man.v)
    np.savez(out, bones=a["bones"], weights=man.w, carry=carry, rest=b["rest"], guard_bones=man.guard, laid=laid,
             guard=guard_pose(man, carry, poses), f=f, v=a["v"], part=part, normal=a["normal"][whole],
             uv=a["uv"][whole])
    print("moved, largest m: %.3f; lowest point %.4f m" % (np.linalg.norm(laid - man.v, axis=1).max(), laid[:, 2].min()))


if __name__ == "__main__":
    main(*sys.argv[1:5])
