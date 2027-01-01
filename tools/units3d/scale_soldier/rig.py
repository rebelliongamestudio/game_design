"""The scale soldier, step 6: his body set on the heavy infantry's skeleton, and what each vertex follows.

  python3 tools/units3d/scale_soldier/rig.py RIG_IN.npz HEAVY_INFANTRY.glb OUT.npz
RIG_IN.npz is what `scene.py` dumped from Blender. OUT.npz holds the weights, the body on the skeleton's straight pose
(`laid`, for Blender) and in the game's rest pose (`guard`), as `../mail_soldier/rig.py`, whose tools these are.

The skeleton does not move, since the clips are the heavy infantry's: he moves onto it. His hands are made HAND of
their size about the wrist, or the clips' fists would close beside the grip. Plates follow one bone as a whole, what
bends goes by its place along the limb, and the coat takes the heavy infantry's own weights at the same spot.
"""
import sys
from pathlib import Path

import numpy as np
from scipy.spatial import cKDTree

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "mail_soldier"))
import rig as mail  # noqa: E402
from glb import Glb, clip_worlds  # noqa: E402

smooth = mail.smooth
HAND, WRIST = 0.88, np.array([0.668, 0.035, 1.345])
TUCK = 0.016                # metres between coat and tunic
ELBOW, KNEE = 0.430, 0.490
mail.JOINTS = {
    "arm": ((0.190, 0.080, 1.368), (ELBOW, 0.077, 1.319), (0.675, 0.036, 1.338)),
    "leg": ((0.100, 0.035, 0.920), (0.132, 0.045, KNEE), (0.160, 0.076, 0.100)),
    "foot": ((0.160, 0.076, 0.100), (0.200, -0.070, 0.024), (0.216, -0.157, 0.001)),
}
mail.APART = {"knee": 0.0, "ankle": 0.0}
mail.FINGERS = {"index": ((0.762, -0.007), (0.838, -0.009)), "middle": ((0.762, 0.014), (0.848, 0.015)),
                "ring": ((0.760, 0.037), (0.842, 0.038)), "pinky": ((0.756, 0.059), (0.822, 0.059))}
mail.THUMB = ((0.694, -0.020, 1.338), (0.758, -0.072, 1.346))
mail.STEP = 9
HANG = (1.02, 0.72)         # from the hip down to where what hangs there goes with the thigh: higher up the coat bulged


def thigh_share(z):
    return smooth(z, *HANG)


HEAD = ("helmet", "visor", "face", "beard")


class Body(mail.Body):
    def ids(self, *starts):
        """A name stands for the part itself and its sides: `sleeve` is no `undersleeve`, `knee` no `kneestrap`."""
        own = [i for i, n in enumerate(self.names) if any(n == s or n.startswith(s + "_") for s in starts)]
        return np.flatnonzero(np.isin(self.part, own))


def small_hands(b):
    for side, s in (("l", 1), ("r", -1)):
        ids = b.ids("hand_" + side)
        c = WRIST * (s, 1, 1)
        b.v[ids] = c + (b.v[ids] - c) * HAND


def tuck(b):
    """The tunic under the coat keeps TUCK of room: laid on the import's surface it came through when a thigh rises."""
    hem, skirt = b.ids("hem"), b.ids("skirt")
    out = lambda v: np.hypot(v[:, 0], v[:, 1] - 0.022)
    p, q = b.v[hem], b.v[skirt]
    turn = lambda v: np.arctan2(v[:, 0], 0.022 - v[:, 1])
    key = lambda v: np.column_stack([turn(v) * 0.22, v[:, 2]])
    outer = out(q) > np.median(out(q)) - 0.06
    far, near = cKDTree(key(q[outer])).query(key(p), 6)
    w = 1 / (far + 0.004) ** 2
    cover = (out(q[outer])[near] * w).sum(1) / w.sum(1)
    lower = q[:, 2].min()
    room = TUCK * smooth(p[:, 2], lower - 0.02, lower + 0.05) + 0.045 * smooth(p[:, 2], 0.80, 0.88)   # its top nobody sees
    k = np.minimum(1, (cover - room) / out(p))
    k = np.where(p[:, 2] > lower - 0.02, k, 1)
    b.v[hem, 0] *= k
    b.v[hem, 1] = 0.022 + (b.v[hem, 1] - 0.022) * k


def limbs(b):
    for side, s in (("l", 1), ("r", -1)):
        e = "." + side

        def arm(x):
            bend, turn = smooth(x, ELBOW - 0.05, ELBOW + 0.05), smooth(x, 0.20, 0.33)
            return {"c_arm_twist_offset" + e: (1 - bend) * (1 - turn), "arm_stretch" + e: (1 - bend) * turn,
                    "forearm_stretch" + e: bend}

        ids = b.ids("sleeve_" + side)
        x = s * b.v[ids, 0]
        body = mail.taken(b.v[ids], *b.samples, near=0.02, allow=b.trunk)
        b.give(ids, arm(np.minimum(x, ELBOW - 0.045 + (x - ELBOW + 0.045).clip(0) * 0.5)))     # its bound end is stiff
        k = smooth(x, 0.17, 0.27)[:, None]
        b.w[ids] = b.w[ids] * k + body * (1 - k)
        mail.even(b, ids, 4)
        ids = b.ids("undersleeve_" + side)
        x = s * b.v[ids, 0]
        b.give(ids, arm(x))
        roll = smooth(x, 0.46, 0.59)[:, None]                   # the forearm's twist lies in the cloth before the plate
        twist = np.zeros_like(b.w[ids])
        twist[:, b.at["forearm_twist" + e]] = 1
        b.w[ids] = b.w[ids] * (1 - roll) + twist * roll
        b.give(b.ids("bracer_" + side), {"forearm_twist" + e: 1.0})

        def leg(z):
            bend, turn = smooth(z, KNEE + 0.06, KNEE - 0.06), smooth(z, 0.80, 0.60)
            low = smooth(z, 0.36, 0.28)
            return {"thigh_twist" + e: (1 - bend) * (1 - turn), "thigh_stretch" + e: (1 - bend) * turn,
                    "leg_stretch" + e: bend * (1 - low), "leg_twist" + e: bend * low}
        for n in ("hose_", "kneestrap_"):
            ids = b.ids(n + side)
            b.give(ids, leg(b.v[ids, 2]))
        ids = b.ids("knee_" + side)
        b.give(ids, leg(KNEE + (b.v[ids, 2] - KNEE) * 0.45))    # a plate: it opens less than the hose under it
        b.give(b.ids("boot_" + side, "bootstrap_" + side), {"leg_twist" + e: 1.0})
        ids = b.ids("shoe_" + side)
        toe = smooth(b.v[ids, 1], -0.060, -0.096)
        top = 0.7 * smooth(b.v[ids, 2], 0.055, 0.100) * (1 - toe)       # the shoe's mouth is held by the boot
        b.give(ids, {"foot" + e: 1 - toe - top, "toes_01" + e: toe, "leg_twist" + e: top})


def to_thighs(b, ids):
    """Coat and tunic hang from the pelvis above and go with the thighs below. In front each half goes with its own leg
    from the slit on; behind, where one piece spans both legs, the change from one to the other takes its whole width."""
    x, y, z = b.v[ids].T
    behind = smooth(y, -0.02, 0.12)
    wide = (0.016 + 0.05 * smooth(z, 0.90, 0.98)) * (1 - behind) + 0.20 * behind
    left = np.clip(0.5 + 0.5 * x / wide, 0, 1)
    left = np.where(behind > 0, left * behind + smooth(x, -wide, wide) * (1 - behind), smooth(x, -wide, wide))
    between = behind * (1 - np.abs(2 * left - 1))
    k = thigh_share(z) * (1 - 0.30 * between)
    b.w[ids] *= (1 - k)[:, None]
    for side, share in ((".l", left), (".r", 1 - left)):
        b.w[ids, b.at["thigh_twist" + side]] += k * share


def trunk(b):
    b.give(b.ids(*HEAD), {"head.x": 1.0})
    waist = np.array([float(n in ("root.x", "spine_01.x", "spine_02.x")) for n in b.bones])
    torso = b.ids("torso")
    b.w[torso] = mail.taken(b.v[torso], *b.samples, near=0.03, allow=b.trunk)
    mail.even(b, torso, 14)
    ids = b.ids("neck")
    z = b.v[ids, 2]
    head, neck = smooth(z, 1.49, 1.55), smooth(z, 1.42, 1.48)
    b.give(ids, {"head.x": head, "neck.x": (1 - head) * neck, "spine_03.x": (1 - head) * (1 - neck)})
    ids = b.ids("collar")                                       # below it lies under the coat, above it stands at the neck
    near = b.w[torso][cKDTree(b.v[torso]).query(b.v[ids], 8)[1]].mean(1)
    up = smooth(b.v[ids, 2], 1.42, 1.51)[:, None]
    b.give(ids, {"neck.x": 0.55, "spine_03.x": 0.45})
    b.w[ids] = b.w[ids] * up + near * (1 - up)
    mail.even(b, ids, 3)
    # the waist asks outside the heavy infantry's tassets; from there down skirt, hem and hose go over to the thighs by
    # one and the same rule of height, so that none cuts through another
    for n in ("skirt", "hem", "belt", "torso"):
        ids = b.ids(n)
        above = b.w[ids].copy()
        q = b.v[ids] - (0, 0.02, 0)
        a = np.arctan2(q[:, 0], -q[:, 1])
        q = np.stack([np.sin(a) * 0.25, 0.02 - np.cos(a) * 0.22, np.maximum(b.v[ids, 2], 1.04)], 1)
        b.w[ids] = mail.taken(q, *b.samples, near=0.04, allow=b.trunk * waist)
        if n == "torso":                                        # its lower edge is the belt's
            k = smooth(b.v[ids, 2], 1.24, 1.10)[:, None]
            b.w[ids] = b.w[ids] * k + above * (1 - k)
            continue
        mail.even(b, ids, 6)
        if n in ("skirt", "hem"):
            to_thighs(b, ids)
    for side in "lr":
        ids = b.ids("hose_" + side)
        up = 1 - thigh_share(b.v[ids, 2])
        b.w[ids] *= (1 - up)[:, None]
        b.w[ids, b.at["root.x"]] += up
    belt = b.ids("belt")
    front = belt[(b.v[belt, 1] < -0.1) & (np.abs(b.v[belt, 0]) < 0.09)]
    b.w[b.ids("buckle")] = b.w[front].mean(0)


def four(w):
    """The four strongest bones of a vertex, their shares one in all."""
    out = np.zeros_like(w)
    own = np.argsort(-w, axis=1, kind="stable")[:, :4]
    np.put_along_axis(out, own, np.take_along_axis(w, own, 1), 1)
    out[out < 0.004] = 0
    return out / out.sum(1, keepdims=True)


def main(src, glb, out):
    b = Body.__new__(Body)
    d = dict(np.load(src))
    g = Glb(glb)
    rest, names = clip_worlds(g, None)
    order = [names.index({"head.x": "head"}.get(str(n), str(n))) for n in d["keep"]]
    d["G"] = rest[0][order]                                     # the guard is the file's own rest pose
    np.savez(src, **d)
    b.__init__(src)
    b.samples = mail.samples(b)
    limb = ("hand", "c_", "forearm", "cc_", "index", "thumb", "ring", "middle", "pinky", "leg", "foot", "toes")
    b.trunk = np.array([float("arm_twist" in n or not n.startswith(limb)) for n in b.bones])
    mail.round_heel(b)
    small_hands(b)
    tuck(b)
    carry, lines = mail.frames(b)
    limbs(b)
    trunk(b)
    mail.hands(b, lines)
    for side, s in (("l", 1), ("r", -1)):                       # what lies in the bracer stays in it
        ids = b.ids("hand_" + side)
        cuff = smooth(s * b.v[ids, 0], 0.712, 0.684)[:, None]
        b.w[ids] *= 1 - cuff
        b.w[ids, b.at["forearm_twist." + side]] += cuff[:, 0]
    b.w = four(b.w)
    poses = []
    for anim in g.j["animations"]:
        poses += list(clip_worlds(g, anim)[0][::mail.STEP, order])
    guard = mail.guard_pose(b, carry, poses)
    laid = mail.blend(b.w, carry, b.v)
    np.savez(out, weights=b.w, laid=laid, guard=guard, carry=carry, bones=np.array(b.bones))
    print("moved, largest m:", np.linalg.norm(laid - b.v, axis=1).max().round(3), "bones a vertex:", int((b.w > 0).sum(1).max()),
          "no bone:", int((b.w.sum(1) < 0.99).sum()), "poses:", len(poses))


if __name__ == "__main__":
    main(*sys.argv[1:4])
