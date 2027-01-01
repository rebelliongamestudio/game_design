"""The mail soldier, step 7: his body set on the infantry's skeleton, and what each vertex follows.

  python3 tools/units3d/mail_soldier/rig.py RIG_IN.npz INFANTRY.glb OUT.npz
RIG_IN.npz is what `scene.py` dumped from Blender (both bodies, the skeleton at rest and in the guard). OUT.npz holds
the weights, the body on the infantry's own rest pose (`laid`, for the rig in Blender) and in the guard (`guard`, the
game's rest pose).

The skeleton does not move by a hair, since the clips are the infantry's: he moves onto it. JOINTS says where his
joints lie in the import; each bone carries its share of him from there to where the infantry has that joint. Only
his legs keep a little more room between them (APART), for greaves and shoes are thicker than the infantry's boots.
What is stiff follows one mix of bones as a whole (a plate, a strap, the helmet); what bends goes by the place along
the limb; body and skirt take the infantry's own weights at the same spot.
"""
import sys

import numpy as np
from scipy.sparse import coo_matrix, diags
from scipy.spatial import cKDTree

from glb import Glb, clip_worlds

# the left side in the import's pose; the right one is its mirror, but for his hand (HAND_R)
JOINTS = {
    "arm": ((0.200, 0.045, 1.397), (0.455, 0.062, 1.376), (0.703, 0.010, 1.371)),
    "leg": ((0.092, 0.005, 0.900), (0.110, 0.036, 0.485), (0.132, 0.044, 0.092)),
    "foot": ((0.132, 0.044, 0.092), (0.150, -0.078, 0.024), (0.156, -0.160, 0.001)),
}
APART = {"knee": 0.008, "ankle": 0.014}
#          knuckle (x, y), tip (x, y); their height is the mesh's own there
FINGERS = {"index": ((0.789, -0.0216), (0.872, -0.024)), "middle": ((0.791, 0.0027), (0.8865, -0.0048)),
           "ring": ((0.789, 0.025), (0.875, 0.020)), "pinky": ((0.782, 0.047), (0.849, 0.0415))}
THUMB = ((0.712, -0.044, 1.356), (0.776, -0.095, 1.308))
HEAD = ("face", "helmet", "brow_band", "rivets", "nasal")
STEP = 7                    # every so many frames of the clips weigh in the guard pose's fit


def smooth(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def arc(a, b):
    """The smallest turn that takes direction a to b."""
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    v, c = np.cross(a, b), a @ b
    k = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + k + k @ k / (1 + c)


class Body:
    def __init__(self, path):
        d = np.load(path)
        self.bones = [str(x) for x in d["keep"]]
        self.at = {n: i for i, n in enumerate(self.bones)}
        self.rest, self.guard = d["M0"], d["G"]
        self.v, self.f = d["mv"], d["mf"]
        self.names = [str(x) for x in d["parts"]]
        self.part = np.full(len(self.v), -1)
        self.part[self.f.ravel()] = np.repeat(d["part"], 3)
        self.iv, self.if_, self.iw = d["iv"], d["if_"], d["W"]
        self.w = np.zeros((len(self.v), len(self.bones)))
        self.tail = d["tail"]
        self.hanging = None

    def ids(self, *starts):
        own = [i for i, n in enumerate(self.names) if n.startswith(starts)]
        return np.flatnonzero(np.isin(self.part, own))

    def give(self, ids, shares):
        self.w[ids] = 0
        for bone, w in shares.items():
            self.w[ids, self.at[bone]] = w


def samples(b, n=200000):
    """Points all over the infantry's body, each with the weights it has there."""
    rng = np.random.default_rng(1)
    t = b.iv[b.if_]
    area = np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=1)
    k = rng.choice(len(t), n, p=area / area.sum())
    q = rng.dirichlet((1, 1, 1), n)
    return np.einsum("ij,ijk->ik", q, t[k]), np.einsum("ij,ijk->ik", q, b.iw[b.if_[k]])


def taken(points, src, weights, near=0.012, allow=None):
    """The infantry's weights at each point, evened over what lies about it."""
    tree = cKDTree(src)
    dist, idx = tree.query(points, 60)
    g = np.exp(-((dist - dist[:, :1]) / near) ** 2)
    w = np.einsum("ij,ijk->ik", g / g.sum(1, keepdims=True), weights[idx])
    if allow is not None:
        w = w * allow
    return w / np.maximum(w.sum(1, keepdims=True), 1e-9)


def neighbours(b, ids):
    """The evening-out matrix over a part's own edges; what stands on one spot counts as one."""
    pos = {}
    same = np.arange(len(b.v))
    for i in ids:
        same[i] = pos.setdefault(tuple(np.round(b.v[i], 4)), i)
    f = same[b.f[np.isin(b.f[:, 0], ids)]]
    e = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]])
    e = np.concatenate([e, e[:, ::-1]])
    a = coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(len(b.v),) * 2).tocsr()
    a.data[:] = 1
    a = a + diags((np.asarray(a.sum(1)).ravel() == 0).astype(float))
    return diags(1 / np.asarray(a.sum(1)).ravel()) @ a, same


def even(b, ids, times):
    m, same = neighbours(b, ids)
    w = b.w.copy()
    for _ in range(times):
        w = 0.5 * w + 0.5 * (m @ w)
    b.w[ids] = w[same[ids]]


def finger_lines(b, side, sign):
    hand = b.v[b.ids("hand_" + side)]
    lines = {}
    for name, ends in FINGERS.items():
        pts = []
        for i, (x, y) in enumerate(ends):
            x = x - (0.004 if i else 0)
            near = hand[(np.abs(sign * hand[:, 0] - x) < 0.012) & (np.abs(hand[:, 1] - y) < 0.011)]
            z = (near[:, 2].min() + near[:, 2].max()) / 2
            pts.append(np.array([sign * ends[i][0], y, z]))
        lines[name] = pts
    lines["thumb"] = [np.array(p) * (sign, 1, 1) for p in THUMB]
    return lines


def round_heel(b):
    """The infantry's boot is rounded behind, and the clips set it down on that: a square heel would go into the ground."""
    ids = b.ids("shoe")
    x, y, z = b.v[ids].T
    y = np.where(y > 0.06, 0.06 + (y - 0.06) * 0.84, y)
    b.v[ids, 1] = y
    b.v[ids, 2] = z + 0.013 * smooth(y, 0.07, 0.126) ** 1.5 * smooth(z, 0.05, 0.01)


def frames(b):
    """Per bone the matrix that carries what follows it from the import's pose to the infantry's rest pose."""
    out = np.tile(np.eye(4), (len(b.bones), 1, 1))

    def carry(bone, h, t, h2, t2):
        """The stretch h-t of him goes to h2-t2."""
        h, t, h2, t2 = (np.asarray(p, float) for p in (h, t, h2, t2))
        turn = arc(t - h, t2 - h2)
        d = (t2 - h2) / np.linalg.norm(t2 - h2)
        k = np.linalg.norm(t2 - h2) / np.linalg.norm(t - h)
        m = (np.eye(3) + (k - 1) * np.outer(d, d)) @ turn
        out[b.at[bone], :3, :3] = m
        out[b.at[bone], :3, 3] = h2 - m @ h

    def head(bone):
        return b.rest[b.at[bone], :3, 3]

    lines = {}
    for side, s in (("l", 1), ("r", -1)):
        own = {k: [np.array(p) * (s, 1, 1) for p in v] for k, v in JOINTS.items()}
        e = "." + side
        arm = [head("c_arm_twist_offset" + e), head("forearm_stretch" + e), head("hand" + e)]
        for bone, k in (("c_arm_twist_offset", 0), ("arm_stretch", 0), ("forearm_stretch", 1), ("forearm_twist", 1)):
            carry(bone + e, own["arm"][k], own["arm"][k + 1], arm[k], arm[k + 1])
        leg = [head("thigh_twist" + e), head("leg_stretch" + e) + (s * APART["knee"], 0, 0),
               head("foot" + e) + (s * APART["ankle"], 0, 0)]
        for bone, k in (("thigh_twist", 0), ("thigh_stretch", 0), ("leg_stretch", 1), ("leg_twist", 1)):
            carry(bone + e, own["leg"][k], own["leg"][k + 1], leg[k], leg[k + 1])
        ball, tip = head("toes_01" + e) + (s * APART["ankle"], 0, 0), b.tail[b.at["toes_01" + e]] + (s * APART["ankle"], 0, 0)
        # the shoe turns about the upright only, so its sole stays flat on the ground
        flat = lambda p, q: np.array([p[0], p[1], q])
        for bone in ("foot", "toes_01"):
            carry(bone + e, flat(own["foot"][0], 0), flat(own["foot"][2], 0), flat(leg[2], 0), flat(tip, 0))
        lines[side] = finger_lines(b, side, s)
        wrist = own["arm"][2]
        knuckles = np.mean([lines[side][f][0] for f in FINGERS], 0)
        theirs = np.mean([head(n + "1" + e) for n in FINGERS], 0)
        carry("hand" + e, wrist, knuckles, arm[2], theirs)
        out[b.at["cc_weapon" + e]] = out[b.at["hand" + e]]
        for f in FINGERS:
            out[b.at["c_%s1_base%s" % (f, e)]] = out[b.at["hand" + e]]
            joints = [head(f + "1" + e), head("c_%s2%s" % (f, e)), head("c_%s3%s" % (f, e)), b.tail[b.at["c_%s3%s" % (f, e)]]]
            chain(carry, lines[side], f, joints, (f + "1" + e, "c_%s2%s" % (f, e), "c_%s3%s" % (f, e)))
        joints = [head("thumb1" + e), head("c_thumb2" + e), head("c_thumb3" + e), b.tail[b.at["c_thumb3" + e]]]
        chain(carry, lines[side], "thumb", joints, ("thumb1" + e, "c_thumb2" + e, "c_thumb3" + e))
    return out, lines


def chain(carry, lines, name, joints, bones):
    """A finger's three bones: his joints divide his finger as the infantry's divide theirs."""
    a, z = lines[name]
    step = np.cumsum([0] + [np.linalg.norm(q - p) for p, q in zip(joints, joints[1:])])
    own = [a + (z - a) * k / step[-1] for k in step]
    lines[name] = own
    for i, bone in enumerate(bones):
        carry(bone, own[i], own[i + 1], joints[i], joints[i + 1])


def hands(b, lines):
    for side, s in (("l", 1), ("r", -1)):
        ids, e = b.ids("hand_" + side), "." + side
        v = b.v[ids]
        names = list(FINGERS) + ["thumb"]
        along, off = [], []
        for n in names:
            p = lines[side][n]
            d = p[-1] - p[0]
            k = (v - p[0]) @ d / (d @ d)
            along.append(k * np.linalg.norm(d))
            off.append(np.linalg.norm(v - p[0] - np.clip(k, 0, 1)[:, None] * d, axis=1))
        along, off = np.array(along), np.array(off)
        off[4] *= 0.8
        own = off.argmin(0)
        w = np.zeros((len(ids), len(b.bones)))
        for j, n in enumerate(names):
            p = lines[side][n]
            cuts = np.cumsum([np.linalg.norm(q - r) for r, q in zip(p, p[1:])])[:2]
            bones = [n + "1" + e, "c_%s2%s" % (n, e), "c_%s3%s" % (n, e)]
            t = along[j]
            start = smooth(t, -0.010, 0.010) if n != "thumb" else smooth(t, -0.004, 0.028) * smooth(off[4], 0.034, 0.016)
            m = own == j
            two, three = smooth(t, cuts[0] - 0.006, cuts[0] + 0.006), smooth(t, cuts[1] - 0.006, cuts[1] + 0.006)
            for bone, q in (("hand" + e, 1 - start), (bones[0], start * (1 - two)), (bones[1], start * two * (1 - three)),
                            (bones[2], start * two * three)):
                w[m, b.at[bone]] += q[m]
        cuff = smooth(s * v[:, 0], 0.722, 0.694)                 # what lies in the plate stays in it
        w *= (1 - cuff)[:, None]
        w[:, b.at["forearm_twist" + e]] += cuff
        b.w[ids] = w
        even(b, ids, 2)


def limbs(b):
    for side, s in (("l", 1), ("r", -1)):
        e = "." + side
        ids = b.ids("sleeve_" + side)
        x = s * b.v[ids, 0]
        # an arm's twist lies in one place, and a skin pinches there: the sleeve twists under the armhole, and the
        # forearm between sleeve and plate, inside the plate, which rolls with the hand
        bend, turn = smooth(x, 0.455 - 0.045, 0.455 + 0.045), smooth(x, 0.20, 0.32)
        arm = {"c_arm_twist_offset" + e: (1 - bend) * (1 - turn), "arm_stretch" + e: (1 - bend) * turn,
               "forearm_stretch" + e: bend}
        body = taken(b.v[ids], *b.samples)
        b.give(ids, arm)
        k = smooth(x, 0.21, 0.29)[:, None]
        b.w[ids] = b.w[ids] * k + body * (1 - k)
        even(b, ids, 3)
        b.give(b.ids("vambrace_" + side), {"forearm_twist" + e: 1.0})

        def leg(z):
            bend, turn = smooth(z, 0.485 + 0.055, 0.485 - 0.055), smooth(z, 0.80, 0.60)
            low = smooth(z, 0.33, 0.24)
            return {"thigh_twist" + e: (1 - bend) * (1 - turn), "thigh_stretch" + e: (1 - bend) * turn,
                    "leg_stretch" + e: bend * (1 - low), "leg_twist" + e: bend * low}
        ids = b.ids("hose_" + side)
        b.give(ids, leg(b.v[ids, 2]))
        ids = b.ids("kneestrap_" + side)
        b.give(ids, leg(b.v[ids, 2]))
        ids = b.ids("knee_" + side)
        z = b.v[ids, 2]
        b.give(ids, leg(0.485 + (z - 0.485) * 0.45))            # a plate: it opens less than the hose under it
        b.give(b.ids("greave_" + side, "strap_" + side, "buckle_" + side),
               {"leg_twist" + e: 1.0})
        ids = b.ids("shoe_" + side)
        toe = smooth(b.v[ids, 1], -0.060, -0.096)
        top = 0.7 * smooth(b.v[ids, 2], 0.050, 0.095) * (1 - toe)       # the shoe's mouth is held by the greave
        b.give(ids, {"foot" + e: 1 - toe - top, "toes_01" + e: toe, "leg_twist" + e: top})


def thigh_share(z):
    """How much of what hangs or lies at this height goes with the thigh."""
    return smooth(z, 1.0, 0.80)


def to_thighs(b, ids, left):
    k = thigh_share(b.v[ids, 2])
    b.w[ids] *= (1 - k)[:, None]
    for side, share in ((".l", left), (".r", 1 - left)):
        b.w[ids, b.at["thigh_twist" + side]] += k * share


def upper(b):
    """Which bones may move what he wears on the body: none of the arms' below the shoulder, none of the legs' below the knee."""
    limb = [i for i, n in enumerate(b.bones) if n.startswith(("hand", "c_", "forearm", "cc_", "index", "thumb", "ring",
                                                               "middle", "pinky", "leg", "foot", "toes"))]
    allow = np.ones(len(b.bones))
    allow[[i for i in limb if "arm_twist" not in b.bones[i]]] = 0
    return allow


def trunk(b):
    b.give(b.ids(*HEAD), {"head.x": 1.0})
    allow = upper(b)
    for n in ("jacket", "mantle"):
        ids = b.ids(n)
        b.w[ids] = taken(b.v[ids], *b.samples, near=0.02, allow=allow)
        even(b, ids, 8)
    # the mail of the collar moves with the cloth it lies under
    jacket, ids = b.ids("jacket"), b.ids("mantle")
    d, i = cKDTree(b.v[jacket]).query(b.v[ids], 6)
    k = smooth(d[:, 0], 0.045, 0.015)[:, None]
    b.w[ids] = b.w[ids] * (1 - k) + b.w[jacket][i].mean(1) * k
    even(b, ids, 3)
    ids = b.ids("coif")
    z = b.v[ids, 2]
    head, neck = smooth(z, 1.535, 1.590), smooth(z, 1.44, 1.50)
    b.give(ids, {"head.x": head, "neck.x": (1 - head) * neck, "spine_03.x": (1 - head) * (1 - neck)})
    waist_down(b, allow, "jacket")
    jacket = b.ids("jacket")
    ids = b.ids("toggles")
    b.w[ids] = b.w[jacket][cKDTree(b.v[jacket]).query(b.v[ids])[1]]


def waist_down(b, allow, coat):
    """The waist asks outside the infantry's skirt; from there down skirt, hem and hose go over to the thighs by one and
    the same rule of height, so that none cuts through another. `coat` is what he wears above the belt."""
    waist = np.array([float(n in ("root.x", "spine_01.x", "spine_02.x")) for n in b.bones])
    for n in ("skirt", "hem", "belt", "belt_tail", coat):
        ids = np.array([i for i in b.ids(n) if b.names[b.part[i]] == n], int)
        if not len(ids):
            continue
        if n == coat:                                          # its lower edge is the belt's
            above = b.w[ids].copy()
        q = b.v[ids] - (0, 0.01, 0)
        a = np.arctan2(q[:, 0], -q[:, 1])
        q = np.stack([np.sin(a) * 0.27, 0.01 - np.cos(a) * 0.25, np.maximum(b.v[ids, 2], 1.02)], 1)
        b.w[ids] = taken(q, *b.samples, near=0.03, allow=allow * waist)
        if n == coat:
            k = smooth(b.v[ids, 2], 1.24, 1.10)[:, None]
            b.w[ids] = b.w[ids] * k + above * (1 - k)
            continue
        even(b, ids, 6)
        if n in ("skirt", "hem"):
            x, y, z = b.v[ids].T
            wide = np.where(y < 0, 0.022 + 0.05 * smooth(z, 0.90, 0.96), 0.08)
            left = smooth(x, -wide, wide)
            to_thighs(b, ids, left)
    for side in "lr":
        ids = b.ids("hose_" + side)
        z = b.v[ids, 2]
        up = 1 - thigh_share(z)
        b.w[ids] *= (1 - up)[:, None]
        b.w[ids, b.at["root.x"]] += up
    ids = np.array([i for i in b.ids("buckle") if b.names[b.part[i]] == "buckle"])
    belt = np.array([i for i in b.ids("belt") if b.names[b.part[i]] == "belt" and b.v[i, 1] < -0.1 and abs(b.v[i, 0]) < 0.06])
    b.w[ids] = b.w[belt].mean(0)
    if "belt_tail" in b.names:
        b.w[b.ids("belt_tail")] = b.w[belt].mean(0)              # its first cut keeps this, the rest is `Tail`'s
        b.hanging = Tail(b)


class Tail:
    """The belt's hanging end. In each pose of the clips it is hung from the buckle as a strap hangs: straight down in
    the pelvis's own directions, and out over whatever skirt and hem stand before it, across their folds (`hang`). Then
    each cross-cut gets the shares of pelvis and thighs, and the place at rest, that keep nearest to that over all the
    poses (`fit`); to lie inside the cloth counts INSIDE times as much as to stand off it. A strap that follows the cloth
    itself sinks into the fold at the hip."""
    CLEAR = 0.006           # from the cloth to the strap's back
    BESIDE = 0.006          # cloth counts this far past the strap's edges
    INSIDE = 8
    BONES = ("root.x", "thigh_twist.l", "thigh_twist.r")

    def __init__(self, b):
        self.cuts = b.ids("belt_tail").reshape(-1, 4)           # as `build.py` laid them, from the belt down
        v = b.v[self.cuts]
        assert np.ptp(v[..., 2], axis=1).max() < 1e-3 and (np.diff(v[:, 0, 2]) < 0).all()
        self.own = [i for i, n in enumerate(b.names) if n in ("skirt", "hem")]
        self.f = b.f[np.isin(b.part[b.f[:, 0]], self.own)]
        self.mid, self.half = v[..., 0].mean(1), np.ptp(v[..., 0], axis=1) / 2
        self.thick = np.ptp(v[..., 1], axis=1)
        self.step = -np.diff(v[:, 0, 2])
        n = 6
        self.share = np.array([(i, j, n - i - j) for i in range(n + 1) for j in range(n + 1 - i)]) / n

    def hang(self, v, top):
        """The strap's corners (cuts x 4 x 3) before the cloth `v`, both in the pelvis's directions as he stands straight:
        -Y the front, -Z down. `top` is the middle of the first cut's back."""
        q = np.einsum("kc,fcd->fkd", self.share, v[self.f]).reshape(-1, 3)
        q = q[(q[:, 1] < 0) & (q[:, 2] < top[2] + 0.12)]
        path, angle = [top], np.radians(np.arange(0, 136, 3))
        for k, step in enumerate(self.step):
            x = self.mid[k + 1] - self.mid[0] + top[0]
            c = q[np.abs(q[:, 0] - x) < self.half[k + 1] + self.BESIDE]
            for a in angle:                                     # the steepest way down that stays before the cloth
                way = np.array([0, -np.sin(a), -np.cos(a)])
                s = path[-1] + way * step * np.linspace(0.4, 1, 4)[:, None]
                near = np.abs(c[None, :, 2] - s[:, None, 2]) < 0.007
                if not (near & (c[None, :, 1] < s[:, None, 1] + self.CLEAR)).any():
                    break
            path.append(path[-1] + way * step)
            path[-1][0] = x
        path = np.array(path)
        down = np.gradient(path[:, 1:], axis=0)
        down /= np.linalg.norm(down, axis=1, keepdims=True)
        out = np.stack([np.zeros(len(path)), down[:, 1], -down[:, 0]], 1)       # square to the strap, to the front
        side = np.array([1.0, 0, 0])
        w, t = self.half[:, None] * side, self.thick[:, None] * out
        return np.stack([path - w, path - w + t, path + w + t, path + w], 1), out

    def fit(self, b, guard, poses):
        root, back = b.at["root.x"], np.linalg.inv(b.guard)
        first = self.cuts[0]
        goal, outward = [], []
        for pose in poses:
            v = blend(b.w, pose @ back, guard)
            pelvis = pose[root] @ np.linalg.inv(b.rest[root])
            loc = np.linalg.inv(pelvis)
            v = v @ loc[:3, :3].T + loc[:3, 3]
            corners, out = self.hang(v, v[first[[0, 3]]].mean(0))
            goal.append(corners @ pelvis[:3, :3].T + pelvis[:3, 3])
            outward.append(out @ pelvis[:3, :3].T)
        goal, outward = np.array(goal), np.array(outward)
        moves = np.array([(p @ back)[[b.at[n] for n in self.BONES]] for p in poses])[:, :, :3]
        mixes = [(1 - (l + r) / 10, l / 10, r / 10) for l in range(11) for r in range(11 - l)]
        off = []
        for c in range(1, len(self.cuts)):
            best = None
            for mix in mixes:
                m = np.einsum("b,pbij->pij", mix, moves)
                turn, shift = m[..., :3], m[..., 3]
                weight = np.ones(len(m))
                for _ in range(6):
                    lhs = np.einsum("p,pki,pkj->ij", weight, turn, turn)
                    rhs = np.einsum("p,pki,pck->ci", weight, turn, goal[:, c] - shift[:, None])
                    rest = np.linalg.solve(lhs, rhs.T).T
                    miss = np.einsum("pij,cj->pci", turn, rest) + shift[:, None] - goal[:, c]
                    inside = np.einsum("pci,pi->pc", miss, outward[:, c]).min(1) < 0
                    weight = np.where(inside, self.INSIDE, 1.0)
                cost = (weight * (miss ** 2).sum((1, 2))).mean()
                if best is None or cost < best[0]:
                    best = cost, mix, rest, np.sqrt((miss ** 2).sum(2)).max()
            ids = self.cuts[c]
            b.w[ids] = 0
            b.w[np.ix_(ids, [b.at[n] for n in self.BONES])] = best[1]
            guard[ids] = best[2]
            off.append(best[3])
        print("the belt's end, farthest from where it would hang, mm a cut:", np.round(1000 * np.array(off)).astype(int))


def four(w):
    """At most four bones a vertex, their shares one in all."""
    cut = np.sort(w, axis=1)[:, -4][:, None]
    w = np.where((w >= cut) & (w > 0.004), w, 0)
    return w / w.sum(1, keepdims=True)


def blend(w, m, v):
    return np.einsum("ij,jkl,il->ik", w, m[:, :3], np.c_[v, np.ones(len(v))])


def guard_pose(b, carry, clips):
    """Him in the guard, the game's rest pose. The game bends that pose, not the straight one, and a bent sleeve bent
    again is not the sleeve bent once: so each vertex lies where, over all the clips, it comes nearest to that."""
    back = np.linalg.inv(b.guard)
    a = np.zeros((len(b.v), 3, 3))
    c = np.zeros((len(b.v), 3))
    first = blend(b.w, b.guard @ np.linalg.inv(b.rest) @ carry, b.v)
    n = 0
    for pose in clips:
        want = blend(b.w, pose @ np.linalg.inv(b.rest) @ carry, b.v)
        m = np.einsum("ij,jkl->ikl", b.w, (pose @ back)[:, :3])
        a += np.einsum("ikl,ikm->ilm", m[:, :, :3], m[:, :, :3])
        c += np.einsum("ikl,ik->il", m[:, :, :3], want - m[:, :, 3])
        n += 1
    a = a / n + 0.02 * np.eye(3)
    return np.linalg.solve(a, (c / n + 0.02 * first)[..., None])[..., 0]


def main(src, glb, out, heel=round_heel, parts=(limbs, trunk)):
    b = Body(src)
    b.samples = samples(b)
    heel(b)
    carry, lines = frames(b)
    for part in parts:
        part(b)
    hands(b, lines)
    b.w = four(b.w)
    g = Glb(glb)
    poses = []
    for anim in g.j["animations"]:
        w, names = clip_worlds(g, anim)
        order = [names.index({"head.x": "head"}.get(n, n)) for n in b.bones]
        poses += list(w[::STEP, order])
    guard = guard_pose(b, carry, poses)
    if b.hanging:
        b.hanging.fit(b, guard, poses)
    laid = blend(b.w, carry, b.v)
    np.savez(out, weights=b.w, laid=laid, guard=guard, carry=carry, bones=np.array(b.bones))
    print("moved, largest m:", np.linalg.norm(laid - b.v, axis=1).max().round(3), "bones a vertex:", int((b.w > 0).sum(1).max()),
          "poses:", len(poses))


if __name__ == "__main__":
    main(*sys.argv[1:4])
