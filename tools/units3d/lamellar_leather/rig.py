"""Step 6 for both men: the infantry's skeleton under them, by the mail soldier's `rig.py`, which says how.

  python3 tools/units3d/lamellar_leather/rig.py lamellar|leather RIG_IN.npz INFANTRY.glb OUT.npz
RIG_IN.npz is `join.dump`'s. Here stand only the places of each man's joints and fingers in his import, and what the
parts follow that the mail soldier does not have.
"""
import importlib.util
import sys
from pathlib import Path

import numpy as np
from scipy.spatial import cKDTree

from shapes import JAW

MAIL = Path(__file__).resolve().parent.parent / "mail_soldier"
sys.path.insert(1, str(MAIL))
spec = importlib.util.spec_from_file_location("mail_rig", MAIL / "rig.py")
m = importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)
smooth = m.smooth

JOINTS = {
    "lamellar": {"arm": ((0.200, 0.030, 1.397), (0.455, 0.022, 1.388), (0.703, -0.020, 1.400)),
                 "leg": ((0.099, 0.002, 0.900), (0.123, 0.034, 0.485), (0.149, 0.047, 0.092)),
                 "foot": ((0.149, 0.047, 0.092), (0.171, -0.078, 0.024), (0.177, -0.168, 0.001))},
    "leather": {"arm": ((0.200, 0.036, 1.402), (0.455, 0.036, 1.388), (0.703, -0.027, 1.398)),
                "leg": ((0.099, 0.002, 0.900), (0.116, 0.030, 0.485), (0.135, 0.044, 0.092)),
                "foot": ((0.135, 0.044, 0.092), (0.163, -0.078, 0.024), (0.169, -0.168, 0.001))}}
FINGERS = {
    "lamellar": {"index": ((0.795, -0.065), (0.871, -0.073)), "middle": ((0.797, -0.040), (0.884, -0.052)),
                 "ring": ((0.795, -0.016), (0.879, -0.023)), "pinky": ((0.788, 0.006), (0.851, 0.001))},
    "leather": {"index": ((0.795, -0.075), (0.868, -0.107)), "middle": ((0.796, -0.046), (0.891, -0.056)),
                "ring": ((0.793, -0.024), (0.875, -0.021)), "pinky": ((0.777, 0.000), (0.812, 0.034))}}
THUMB = {"lamellar": ((0.722, -0.072, 1.398), (0.793, -0.128, 1.394)), "leather": ((0.715, -0.078, 1.390), (0.776, -0.145, 1.389))}


def follow(b, ids, *parts, near=8):
    """Each of these points takes what the parts under it follow, evened over the nearest few."""
    under = b.ids(*parts)
    d, i = cKDTree(b.v[under]).query(b.v[ids], near)
    k = 1 / (d + 0.004)
    b.w[ids] = np.einsum("ij,ijk->ik", k / k.sum(1, keepdims=True), b.w[under][i])


def lie_on(b, ids, *parts, n=12):
    """Each of these points moves as the spot of cloth right under it, between the cloth's own points."""
    f = b.f[np.isin(b.part[b.f[:, 0]], np.setdiff1d(b.part[b.ids(*parts)], b.part[ids]))]        # "belt" finds "belt_end" too
    share = np.array([(i, j, n - i - j) for i in range(n + 1) for j in range(n + 1 - i)]) / n
    spots = np.einsum("kc,fcd->fkd", share, b.v[f]).reshape(-1, 3)
    at = cKDTree(spots).query(b.v[ids])[1]
    b.w[ids] = np.einsum("nc,ncb->nb", share[at % len(share)], b.w[f[at // len(share)]])


def heel(b):
    """`round_heel`, for a boot faded out up its shaft."""
    m.round_heel(b)
    ids = b.ids("boot")
    x, y, z = b.v[ids].T
    low = smooth(z, 0.15, 0.06)
    b.v[ids, 1] = np.where(y > 0.06, 0.06 + (y - 0.06) * (1 - 0.16 * low), y)
    b.v[ids, 2] = z + 0.013 * smooth(y, 0.07, 0.126) ** 1.5 * smooth(z, 0.05, 0.01)


def limbs(b):
    m.limbs(b)
    for side, s in (("l", 1), ("r", -1)):
        e = "." + side
        if "splint_" + side in b.names:
            # no sleeve of plate here: the cloth itself takes the forearm's roll, the more the nearer to the hand
            ids = b.ids("sleeve_" + side)
            x, low = s * b.v[ids, 0], b.at["forearm_stretch" + e]
            roll = b.w[ids, low] * smooth(x, 0.475, 0.60)
            b.w[ids, low] -= roll
            b.w[ids, b.at["forearm_twist" + e]] += roll
            b.give(b.ids("splint_" + side), {"forearm_twist" + e: 1.0})
            lie_on(b, b.ids("armstrap_" + side), "sleeve_" + side)
            ids = np.flatnonzero(b.part == b.names.index("buckle_%s_arm" % side))
            follow(b, ids, "sleeve_" + side)
            b.w[ids] = b.w[ids].mean(0)
        ids = b.ids("boot_" + side)
        if len(ids):
            y, z = b.v[ids, 1], b.v[ids, 2]
            toe = smooth(y, -0.060, -0.096) * smooth(z, 0.12, 0.09)
            shaft = smooth(z, 0.060, 0.150) * (1 - toe)
            low = smooth(z, 0.33, 0.24)                         # as the hose within it
            b.give(ids, {"foot" + e: 1 - toe - shaft, "toes_01" + e: toe, "leg_stretch" + e: shaft * (1 - low),
                         "leg_twist" + e: shaft * low})


def skull(v, man):
    return smooth(v[:, 2] - np.interp(v[:, 1], *JAW[man]), -0.030, 0.020)


def trunk(man):
    def run(b):
        allow = m.upper(b)
        b.give(b.ids("helmet"), {"head.x": 1.0})
        for n in ("head", "chinstrap"):
            ids = b.ids(n)
            head, neck = skull(b.v[ids], man), smooth(b.v[ids, 2], 1.44, 1.50)
            if n == "chinstrap":                                 # its end lies on the chest
                head = np.maximum(head, smooth(b.v[ids, 2], 1.475, 1.525))
            b.give(ids, {"head.x": head, "neck.x": (1 - head) * neck, "spine_03.x": (1 - head) * (1 - neck)})
        ids = b.ids("cuirass")
        body = allow.copy()                                      # the infantry's hood hangs there, and goes with the head
        body[[b.at["head.x"], b.at["neck.x"]]] = 0
        b.w[ids] = m.taken(b.v[ids], *b.samples, near=0.02, allow=body)
        # his side and armpit stay with the trunk: a raised arm tears no lame from its row
        x, z = np.abs(b.v[ids, 0]), b.v[ids, 2]
        lift = smooth(z, 1.26, 1.42)
        for bone in ("c_arm_twist_offset", "arm_stretch", "shoulder"):
            for side in (".l", ".r"):
                part = b.w[ids, b.at[bone + side]] * (1 - lift * (1.0 if bone == "shoulder" else 0.6))
                b.w[ids, b.at[bone + side]] -= part
                b.w[ids, b.at["spine_03.x"]] += part * smooth(z, 1.20, 1.34)
                b.w[ids, b.at["spine_02.x"]] += part * (1 - smooth(z, 1.20, 1.34))
        m.even(b, ids, 3)
        # about the neck's opening he is stiff: a shoulder that rises does not pull it out of round
        x, z = np.abs(b.v[ids, 0]), b.v[ids, 2]
        stays = (1 - smooth(x, 0.08, 0.13)) * smooth(z, 1.36, 1.44)
        for side in (".l", ".r"):
            part = b.w[ids, b.at["shoulder" + side]] * 0.85 * stays
            b.w[ids, b.at["shoulder" + side]] -= part
            b.w[ids, b.at["spine_03.x"]] += part
        m.even(b, ids, 8)
        if man == "leather":                                     # his shoulders' edges lie on the sleeves, and rise with them
            sleeve = cKDTree(b.v[b.ids("sleeve")]).query(b.v[ids])[1]
            k = (0.9 * smooth(x, 0.130, 0.175) * smooth(z, 1.40, 1.46))[:, None]
            b.w[ids] = b.w[ids] * (1 - k) + b.w[b.ids("sleeve")[sleeve]] * k
            m.even(b, ids, 2)
        m.waist_down(b, allow, "cuirass")
        for side in "lr":                                        # the sleeve's beginning lies under the cuirass and stays there
            ids = b.ids("sleeve_" + side)
            near = cKDTree(b.v[b.ids("cuirass")]).query(b.v[ids])[0]
            k = (smooth(np.abs(b.v[ids, 0]), 0.240, 0.175) * smooth(near, 0.075, 0.040))[:, None]
            own = b.w[ids].copy()
            follow(b, ids, "cuirass", near=4)
            b.w[ids] = own * (1 - k) + b.w[ids] * k
            m.even(b, ids, 1)
        ids = b.ids("collar")
        z = b.v[ids, 2]
        follow(b, ids, "cuirass", near=4)
        # what lies under the cuirass's edge stays there, what stands free goes with the neck
        free = cKDTree(b.v[b.ids("cuirass")]).query(b.v[ids])[0]
        k = (smooth(z, 1.44, 1.53) * smooth(free, 0.008, 0.032))[:, None]
        b.w[ids] *= 1 - k
        b.w[ids, b.at["neck.x"]] += 0.75 * k[:, 0]
        b.w[ids, b.at["spine_03.x"]] += 0.25 * k[:, 0]
        m.even(b, ids, 2)
        ids = b.ids("head")                                      # so does the throat where the collar lies on it
        near = cKDTree(b.v[b.ids("collar")]).query(b.v[ids])[0]
        k = ((1 - skull(b.v[ids], man)) * smooth(near, 0.060, 0.030))[:, None]
        own = b.w[ids].copy()
        follow(b, ids, "collar", near=4)
        b.w[ids] = own * (1 - k) + b.w[ids] * k
        if len(b.ids("neck")):                                   # the skin behind the strap's slit
            follow(b, b.ids("neck"), "head", near=4)
        for side in "lr":
            ids = b.ids("guard_" + side)
            if len(ids):                                        # a shoulder's row of lames: cuirass within, sleeve without
                follow(b, ids, "sleeve_" + side, "cuirass", near=4)
                m.even(b, ids, 2)
        ids = b.ids("belt_end")
        lie_on(b, ids, "skirt", "belt")
    return run


def thigh_share(z):
    """As the mail soldier's, over a longer stretch: on quilted cloth one sees the seams break where it bends."""
    return smooth(z, 1.05, 0.74)


def to_thighs(b, ids, left):
    """As the mail soldier's, but behind the cloth keeps more to the pelvis, and hangs when he squats."""
    k = m.thigh_share(b.v[ids, 2]) * np.interp(b.v[ids, 1], (-0.02, 0.09), (0.92, 0.62))
    b.w[ids] *= (1 - k)[:, None]
    for side, share in ((".l", left), (".r", 1 - left)):
        b.w[ids, b.at["thigh_twist" + side]] += k * share


def main(man, src, glb, out):
    m.JOINTS, m.FINGERS, m.THUMB = JOINTS[man], FINGERS[man], THUMB[man]
    m.thigh_share, m.to_thighs = thigh_share, to_thighs
    m.main(src, glb, out, heel, (limbs, trunk(man)))


if __name__ == "__main__":
    main(*sys.argv[1:5])
