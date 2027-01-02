"""The militiaman's own clips: the infantry's, with the sword arm mended where a cloth sleeve and a bare wrist show what
the infantry's gear hides.

  python3 tools/units3d/militia_cloth/clips.py IN.glb OUT.glb
Only the tracks of the right arm change (BONES), in the clips of STRIKES and GUARD; every other track stays bit for bit.
- A strike bends the wrist no further than about WRIST and turns the forearm no further than about TURN from neutral (the
  thumb up with the forearm forward). Shoulder and elbow take over the rest, so that the sword's point keeps its path as
  nearly as they can (`mend`).
- The guard behind the shield has the elbow down, the forearm forward and the thumb up, the sword upright beside the
  shield (`READY`): the infantry's turns the forearm by 167 degrees. The falls out of it and the rises into it go over to
  this arm (`JOIN`).
Another man on this skeleton names his own sword and clips to `mended`, the shield arm's too (`../scale_soldier/`).
"""
import sys
from pathlib import Path

import numpy as np
from scipy.optimize import least_squares
from scipy.sparse import lil_matrix
from scipy.spatial.transform import Rotation as Rot, Slerp

import fit  # noqa: F401  (puts mail_soldier's folder on the path)
from glb import UP, Glb, clip_worlds
from rig import smooth

CHEST, UPPER, ARM, FORE, ROLL, HAND = BONES = (
    "spine_03.x", "c_arm_twist_offset.r", "arm_stretch.r", "forearm_stretch.r", "forearm_twist.r", "hand.r")
PARENT = {UPPER: CHEST, ARM: None, FORE: None, ROLL: FORE, HAND: CHEST}
STRIKES = ("ATTACK", "ATTACK_2", "ATTACK_VAR1", "SLASH", "SLASH_2", "SLASH_3")
WRIST, TURN = np.radians(34), np.radians(62)
TIP = np.array([-0.562, 0.227, -0.054])         # the sword's point in the hand's frame
BOSS = np.array([0.0, 0.15, 0.17])              # the shield's boss in the other hand's frame
THUMB = np.array([-1.0, 0, 0])                  # the thumb's side of the right hand
# the arm in the guard, as the world sees it (he faces -Y, his right is -X): along the upper arm, along the forearm, the
# forearm's turn from neutral and the wrist's bend towards the little finger, in degrees
READY = ((-0.42, 0.45, -0.79), (-0.38, -0.88, 0.28), -38, 24)
# (first, last) frame of going over; the infantry's arm before the first is as it was, after the last it is READY's
JOIN = {"DEFEND": None, "DEFEND_RISE_BACK": (22, 46), "DEFEND_RISE_SIDE": (20, 44),
        "DEFEND_FALL_BACK": (8, 0), "DEFEND_FALL_SIDE": (8, 0)}


def unit(x):
    return x / np.linalg.norm(x, axis=-1, keepdims=True)


class Arm:
    """One arm through one clip: turns (frames x 3 x 3) and where shoulder, elbow and wrist stand. `tip` is the point of
    what it holds that keeps its path. The left arm's bones go by the right arm's names here (`bone`)."""

    def __init__(self, worlds, names, left=False, tip=TIP):
        self.left, self.tip, self.side = left, tip, -1.0 if left else 1.0
        self.turn = {b: worlds[:, names.index(self.bone(b)), :3, :3].copy() for b in BONES}
        self.at = {b: worlds[:, names.index(self.bone(b)), :3, 3].copy() for b in BONES}
        self.long = [np.linalg.norm(self.at[b][0] - self.at[a][0]) for a, b in ((UPPER, FORE), (FORE, HAND))]
        self.part = [np.linalg.norm(self.at[ARM][0] - self.at[UPPER][0]), np.linalg.norm(self.at[ROLL][0] - self.at[FORE][0])]

    def bone(self, b):
        return b.replace(".r", ".l") if self.left else b

    def lines(self):
        return unit(self.at[FORE] - self.at[UPPER]), unit(self.at[HAND] - self.at[FORE])

    def hinge(self):
        """The elbow's axis: across both bones; where the arm is nearly straight, the one it has in the bones' own frame."""
        u, f = self.lines()
        n = np.cross(u, f)
        s = np.linalg.norm(n, axis=1, keepdims=True)
        own = np.einsum("nji,nj->ni", self.turn[FORE], n / s)
        mean = unit((own * s ** 4).sum(0))
        k = smooth(s, 0.15, 0.45)
        n = unit(n / s * k + np.einsum("nij,j->ni", self.turn[FORE], mean) * (1 - k))
        return unit(n - (n * f).sum(1, keepdims=True) * f)

    def set(self, upper, arm, fore, roll, hand, u, f):
        self.turn.update({UPPER: upper, ARM: arm, FORE: fore, ROLL: roll, HAND: hand})
        s = self.at[UPPER]
        self.at[ARM] = s + u * self.part[0]
        self.at[FORE] = s + u * self.long[0]
        self.at[ROLL] = self.at[FORE] + f * self.part[1]
        self.at[HAND] = self.at[FORE] + f * self.long[1]


def pronation(u, f, hand, side=1.0):
    """The forearm's turn about its length, 0 with the thumb towards the shoulder, and how well it can be told."""
    up = -u + (u * f).sum(-1, keepdims=True) * f
    thumb = hand @ (THUMB * side)
    thumb = thumb - (thumb * f).sum(-1, keepdims=True) * f
    turn = -side * np.arctan2((f * np.cross(up, thumb)).sum(-1), (up * thumb).sum(-1))
    return turn, np.linalg.norm(up, axis=-1)


def bend(f, hand):
    return np.arccos(np.clip((hand[..., 1] * f).sum(-1), -1, 1))         # a hand's y runs to its middle knuckle


def moved(arm, x):
    """The arm turned by x: the whole arm about the shoulder (3), the elbow, the forearm's turn, the wrist (2)."""
    a = Rot.from_rotvec(x[:, :3])
    u, f = arm.lines()
    fore = a * Rot.from_rotvec(arm.hinge_ * x[:, 3:4])
    f2 = fore.apply(f)
    roll = Rot.from_rotvec(f2 * x[:, 4:5]) * fore
    hand = (roll * Rot.from_matrix(arm.turn[HAND]) * Rot.from_rotvec(np.c_[x[:, 5], 0 * x[:, 5], x[:, 6]])).as_matrix()
    u2 = a.apply(u)
    wrist = arm.at[UPPER] + u2 * arm.long[0] + f2 * arm.long[1]
    return a, fore, roll, hand, u2, f2, wrist


def turned(arm, x):
    """Sets the arm to `moved` by x."""
    if not hasattr(arm, "hinge_"):
        arm.hinge_ = arm.hinge()
    a, fore, roll, hand, u, f, _ = moved(arm, x)
    swing = np.stack([fit.arc(p, q) for p, q in zip(arm.lines()[0], u)])   # close under the armhole he does not roll
    arm.set(swing @ arm.turn[UPPER], a.as_matrix() @ arm.turn[ARM], fore.as_matrix() @ arm.turn[FORE],
            roll.as_matrix() @ arm.turn[ROLL], hand, u, f)


def over(x, limit, soft):
    return np.logaddexp(0, (x - limit) / soft)


def mend(arm):
    """The least change that keeps wrist and forearm within what a man's can do, smooth from frame to frame."""
    n = len(arm.at[HAND])
    arm.hinge_ = arm.hinge()
    hand0 = arm.turn[HAND]
    tip0, wrist0, blade0 = arm.at[HAND] + hand0 @ arm.tip, arm.at[HAND], hand0 @ unit(arm.tip)
    weigh = np.array([0.35, 0.35, 0.35, 0.35, 0.2, 0.05, 0.05])

    def cost(flat):
        x = flat.reshape(n, 7)
        *_, hand, u, f, wrist = moved(arm, x)
        turn, told = pronation(u, f, hand, arm.side)
        straight = np.arccos(np.clip((u * f).sum(1), -1, 1))
        rows = [(wrist + hand @ arm.tip - tip0) / 0.12, (wrist - wrist0) / 0.16, (hand @ unit(arm.tip) - blade0) * 0.5, x * weigh,
                1.6 * over(bend(f, hand), WRIST, np.radians(3))[:, None],
                (1.2 * over(np.abs(turn), TURN, np.radians(4)) * smooth(told, 0.25, 0.5))[:, None],
                over(-straight, -np.radians(10), np.radians(3))[:, None]]
        now = np.concatenate(rows, 1)
        step, jolt = np.zeros((n, 7)), np.zeros((n, 7))
        step[1:], jolt[1:-1] = np.diff(x, axis=0) * 1.2, np.diff(x, 2, axis=0) * 5
        return np.concatenate([now, step, jolt], 1).ravel()

    wide = len(cost(np.zeros(n * 7))) // n
    near = lil_matrix((n * wide, n * 7), dtype=int)
    for i in range(n):
        near[i * wide:(i + 1) * wide, max(i - 1, 0) * 7:(min(i + 1, n - 1) + 1) * 7] = 1
    x = least_squares(cost, np.zeros(n * 7), jac_sparsity=near, max_nfev=60).x.reshape(n, 7)
    turned(arm, x)


def chained(arm, i):
    """Each bone's turn as the one above it sees it."""
    t = [arm.turn[b][i] for b in BONES]
    return [p.T @ q for p, q in zip(t, t[1:])]


def ready(stand):
    """READY as a chain, on the chest of the guard's first frame. Its bones start from the arm he stands with."""
    arm, chest = stand
    u, f = unit(np.array(READY[0])), unit(np.array(READY[1]))
    u0, f0 = (x[0] for x in arm.lines())
    frame = lambda p, q: np.stack([p, unit(np.cross(p, q)), np.cross(p, unit(np.cross(p, q)))], 1)
    upper, fore = frame(u, f) @ frame(u0, f0).T, frame(f, u) @ frame(f0, u0).T
    hand = fore @ arm.turn[HAND][0]
    hand = fit.arc(hand[:, 1], f) @ hand
    turn = pronation(u[None], f[None], hand[None])[0][0]
    about = lambda axis, deg: Rot.from_rotvec(axis * np.radians(deg)).as_matrix()
    want = -(np.radians(READY[2]) - turn)
    roll = Rot.from_rotvec(f * want).as_matrix()
    hand = roll @ hand
    hand = about(-hand[:, 2], READY[3]) @ hand
    t = [chest, fit.arc(u0, u) @ arm.turn[UPPER][0], upper @ arm.turn[ARM][0], fore @ arm.turn[FORE][0],
         roll @ fore @ arm.turn[ROLL][0], hand]
    return [p.T @ q for p, q in zip(t, t[1:])]


def join(arm, name, goal):
    n = len(arm.at[HAND])
    first, last = JOIN[name] or (0, 0)
    now = {b: [] for b in BONES[1:]}
    for i in range(n):
        k = 1.0 if JOIN[name] is None else float(smooth(np.array(i), first, last))
        held = min(i, first) if last > first else max(i, first)          # the old arm stops where the new one takes over
        turn = arm.turn[CHEST][i]
        for b, p, q in zip(BONES[1:], chained(arm, held if k > 0 else i), goal):
            turn = turn @ Slerp([0, 1], Rot.from_matrix([p, q]))(k).as_matrix()
            now[b].append(turn)
    now = {b: np.stack(x) for b, x in now.items()}
    u0, f0 = arm.lines()
    along = lambda b, d: np.einsum("nij,j->ni", now[b], unit(np.einsum("nji,nj->ni", arm.turn[b], d).mean(0)))
    arm.set(*(now[b] for b in BONES[1:]), along(ARM, u0), along(FORE, f0))


def write(g, clip, arm):
    """The arm's keys into the clip's own places in the file."""
    nodes, world, parent = g.j["nodes"], {}, {arm.bone(b): p and arm.bone(p) for b, p in PARENT.items()}
    for b in BONES:
        w = world[arm.bone(b)] = np.tile(np.eye(4), (len(arm.at[b]), 1, 1))
        w[:, :3, :3], w[:, :3, 3] = arm.turn[b], arm.at[b]
    for c in clip["channels"]:
        b, path = nodes[c["target"]["node"]]["name"], c["target"]["path"]
        if b not in parent or path == "scale":
            continue
        up = world[parent[b]] if parent[b] else UP[None]
        m = np.linalg.inv(up) @ world[b]
        a = clip["samplers"][c["sampler"]]["output"]
        was = g.array(a)
        if path == "translation":
            new = m[:, :3, 3]
        else:
            new = Rot.from_matrix(m[:, :3, :3]).as_quat()
            for i in range(len(new)):
                if new[i] @ (new[i - 1] if i else was[0]) < 0:
                    new[i] *= -1
        assert was.shape == new.shape
        at = g.j["bufferViews"][g.j["accessors"][a]["bufferView"]]["byteOffset"] + g.j["accessors"][a].get("byteOffset", 0)
        g.b[at:at + was.nbytes] = new.astype(np.float32).tobytes()


def mended(g, strikes=STRIKES, left=(), tip=TIP):
    """Mend the clips of `g` in place: the sword arm in `strikes` and JOIN, the shield arm in the clips of `left`."""
    g.b = bytearray(g.b)
    names = clip_worlds(g, None)[1]
    clips = {c["name"]: c for c in g.j["animations"]}
    arms = {k: Arm(clip_worlds(g, clips[k])[0], names, tip=tip) for k in ("STANDBY", *strikes, *JOIN)}
    shields = {k: Arm(clip_worlds(g, clips[k])[0], names, True, BOSS) for k in left}
    for arm in (*(arms[k] for k in strikes), *shields.values()):
        mend(arm)
    stand = arms["STANDBY"]
    goal = ready((stand, arms["DEFEND"].turn[CHEST][0]))
    for k in JOIN:
        join(arms[k], k, goal)
    for k in (*strikes, *JOIN):
        write(g, clips[k], arms[k])
    for k in left:
        write(g, clips[k], shields[k])
    g.b = bytes(g.b)


def save(g, path):
    import json
    import struct
    text = json.dumps(g.j, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    Path(path).write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(g.b)) + struct.pack("<II", len(text), 0x4E4F534A)
                           + text + struct.pack("<II", len(g.b), 0x004E4942) + g.b)


if __name__ == "__main__":
    file = Glb(sys.argv[1])
    mended(file)
    save(file, sys.argv[2])
