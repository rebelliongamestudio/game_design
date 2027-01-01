"""The scale soldier, step 8: the clips that do not suit him, mended.

  python3 tools/units3d/scale_soldier/clips.py IN.glb OUT.glb
The heavy infantry bends the wrist by up to 81 degrees in its blows and parries, its `DEFEND` turns the forearm by 167
from the thumb up, and in `ATTACK_2` and `HIT_2` the shield hand folds back on the forearm. His forearms are bare cloth, so
all of it shows. The mending is the militia's (`../militia_cloth/clips.py`), with his sword and with more clips. In a few clips
an arm is turned a little at the shoulder (`CLEAR`): the shield's rim caught his raised visor, the sword his thigh. Then the
steps that treat all clips alike, so that one still goes over into the next: `shared_roll`, `grounded`, `settled`,
`shield_in_fist`, `thumb_laid`.
"""
import sys
from pathlib import Path

import numpy as np

sys.path[:0] = [str(Path(__file__).resolve().parents[1] / d) for d in ("militia_cloth", "mail_soldier")]
sys.path = [p for p in sys.path if Path(p or ".").resolve() != Path(__file__).resolve().parent]   # its rig.py is not mail_soldier's
import clips  # noqa: E402
import fit  # noqa: E402
from glb import UP, Glb, clip_worlds  # noqa: E402
from rig import smooth  # noqa: E402
from scipy.ndimage import gaussian_filter1d, minimum_filter1d  # noqa: E402
from scipy.spatial import ConvexHull  # noqa: E402
from scipy.spatial.transform import Rotation as Rot  # noqa: E402

SWORD = np.array([-0.520, 0.333, -0.086])       # the heavy infantry's sword: its point in the hand's frame
RIGHT = (*clips.STRIKES, "BLOCK_3", "BLOCK_4", "HIT_3", "DEATH_2")
LEFT = ("ATTACK", "ATTACK_2", "HIT_2", "DEATH_2")
# the whole arm turned at the shoulder so that what it holds clears him: degrees about his left-right, back and upright axis,
# and the frames over which it comes and goes (none: all through)
OUT, FAR, WIDE, LIFT = (0, 0, 8), (0, 0, 17), (8, 8, 0), (0, 8, 0)
CLEAR = {("MARCH", "left"): (FAR,), ("PIVOT_LEFT", "left"): (FAR,), ("PIVOT_RIGHT", "left"): (FAR,), ("BLOCK_3", "left"): (FAR,),
         ("GARRISON", "left"): (OUT,), ("HIT", "left"): (OUT, (0, 5), (22, 36)), ("DEATH", "left"): (OUT, (0, 8), (30, 42)),
         ("ATTACK", "left"): (OUT, (0, 3), (23, 30)), ("HIT_2", "left"): ((0, 0, 12), (0, 5), (20, 32)),
         ("BLOCK_3", "right"): (WIDE,), ("BLOCK_4", "right"): (WIDE,), ("SLASH", "right"): (LIFT, (3, 11), (14, 22)),
         ("SLASH_3", "right"): ((8, 0, 0), (-9, -5), (4, 14)), ("DEATH_2", "right"): (LIFT, (10, 33), (104, 112)),
         ("DEATH", "right"): (LIFT, (40, 54), (998, 999)), ("BLOCK_4", "left"): (OUT,)}
FALLEN = {"DEATH": (28, 52), "DEATH_2": (62, 100)}      # the frames over which the dead man comes to rest
THUMB = ("thumb1", "c_thumb2", "c_thumb3")
SHIN = 0.25
LEAN = 7                                        # degrees: the shield's lower edge away from the forearm
HANDLE = (0, -0.010, -0.024)                   # metres in the hand's frame: back towards the wrist, into the palm
THUMB_SWING = (-0.013, 0.068, -0.057), (0.010, 0.083, -0.032)      # from its root to its tip in the hand's frame: was, is
THUMB_BEND = (18, 0, -25)                       # degrees: towards the grip and across it


def keys(g, clip, bone, turns, path="rotation"):
    """The bone's track as the bone above it sees it: turns (frames x 3 x 3, or one for all) or places (frames x 3)."""
    for c in clip["channels"]:
        if c["target"]["path"] == path and g.j["nodes"][c["target"]["node"]]["name"] == bone:
            a = clip["samplers"][c["sampler"]]["output"]
            was = g.array(a)
            new = turns if path != "rotation" else Rot.from_matrix(np.broadcast_to(turns, (len(was), 3, 3))).as_quat()
            for i in range(len(new) if path == "rotation" else 0):
                if new[i] @ (new[i - 1] if i else was[0]) < 0:
                    new[i] *= -1
            at = g.j["accessors"][a]
            at = g.j["bufferViews"][at["bufferView"]].get("byteOffset", 0) + at.get("byteOffset", 0)
            g.b[at:at + was.nbytes] = new.astype(np.float32).tobytes()


def cleared(g, clear=CLEAR):
    """The arms of `clear` turned at the shoulder. Another man on this skeleton hands in his own."""
    names = clip_worlds(g, None)[1]
    for clip in g.j["animations"]:
        for side in ("left", "right"):
            if (clip["name"], side) not in clear:
                continue
            turn, *when = clear[clip["name"], side]
            arm = clips.Arm(clip_worlds(g, clip)[0], names, side == "left")
            x = np.zeros((len(arm.at[clips.HAND]), 7))
            x[:, :3] = np.radians(turn)
            if when:
                i = np.arange(len(x))
                x *= (smooth(i, *when[0]) * (1 - smooth(i, *when[1])))[:, None]
            clips.turned(arm, x)
            clips.write(g, clip, arm)


def shared_roll(g):
    """A limb's turn about itself is shared between two bones. The bone at the head of each upper arm takes half of the
    arm's; the lower shin, which carries the greave, keeps SHIN of the turn it has against the shin above it."""
    rest, names = clip_worlds(g, None)
    rest = {n: rest[0, i] for i, n in enumerate(names)}
    nodes = g.j["nodes"]
    above = {nodes[c]["name"]: nodes[i]["name"] for i in g.j["skins"][0]["joints"] for c in nodes[i].get("children", [])}
    for clip in g.j["animations"]:
        w = clip_worlds(g, clip)[0]
        of = lambda b: w[:, names.index(b), :3, :3]

        def turn(one, other, tail):
            """The turn of `other` against `one` about the line from `one` to `tail`."""
            axis = clips.unit(rest[tail][:3, 3] - rest[one][:3, 3])
            a, b = of(one) @ rest[one][:3, :3].T, of(other) @ rest[other][:3, :3].T
            q = Rot.from_matrix(np.swapaxes(a, 1, 2) @ b).as_quat()
            angle = np.unwrap(2 * np.arctan2(q[:, :3] @ axis, q[:, 3]))
            return a, axis, angle - 2 * np.pi * np.round(angle[0] / (2 * np.pi))

        for side in (".r", ".l"):
            head = "c_arm_twist_offset" + side
            a, axis, angle = turn(head, "arm_stretch" + side, "forearm_stretch" + side)
            new = a @ Rot.from_rotvec(axis * angle[:, None] / 2).as_matrix() @ rest[head][:3, :3]
            keys(g, clip, head, np.swapaxes(of("spine_03.x"), 1, 2) @ new)
            shin, low = "leg_stretch" + side, "leg_twist" + side
            a, axis, angle = turn(shin, low, "foot" + side)
            new = a @ Rot.from_rotvec(axis * angle[:, None] * SHIN).as_matrix() @ rest[low][:3, :3]
            keys(g, clip, low, np.swapaxes(of(above[low]), 1, 2) @ new)


class Skin:
    """Where the man's skin stands for the bones' places (joints x 4 x 4), and the bones that hang on no other."""

    def __init__(self, g):
        p = g.j["meshes"][0]["primitives"][0]["attributes"]
        skin, nodes = g.j["skins"][0], g.j["nodes"]
        self.bind = g.array(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
        self.v = np.c_[g.array(p["POSITION"]), np.ones(g.j["accessors"][p["POSITION"]]["count"])]
        self.own, self.share = g.array(p["JOINTS_0"]), g.array(p["WEIGHTS_0"])
        inner = {nodes[c]["name"] for i in skin["joints"] for c in nodes[i].get("children", [])}
        self.outer = [(i, n) for i, n in enumerate(clip_worlds(g, None)[1]) if n not in inner]

    def at(self, m):
        return np.einsum("nij,nj->ni", ((m @ self.bind)[self.own] * self.share[..., None, None]).sum(1), self.v)[:, :3]

    def floor(self, w):
        return np.array([self.at(m)[:, 2].min() for m in w])

    def move(self, g, clip, w, by):
        """The whole man moved by `by` (frames x 4 x 4)."""
        new = np.linalg.inv(UP) @ by[:, None] @ w
        for i, b in self.outer:
            keys(g, clip, b, new[:, i, :3, :3])
            keys(g, clip, b, new[:, i, :3, 3], "translation")


def grounded(g):
    """The heavy infantryman hangs up to 9 cm in the air in his lunges, 18 where he sinks dying to his knees: here whatever
    is lowest stands on the ground. Falls and rises are left alone: a man ridden down flies."""
    skin = Skin(g)
    for clip in g.j["animations"]:
        if "FALL" in clip["name"] or "RISE" in clip["name"]:
            continue
        w = clip_worlds(g, clip)[0]
        floor = skin.floor(w)
        drop = gaussian_filter1d(minimum_filter1d(floor, 5, mode="nearest"), 1.5, mode="nearest").clip(0)
        if drop.max() < 0.004:
            continue
        by = np.tile(np.eye(4), (len(w), 1, 1))
        by[:, 2, 3] = -drop
        skin.move(g, clip, w, by)
        print("%s: lowered by up to %.0f mm" % (clip["name"], drop.max() * 1000))


def settled(g):
    """The dead lie on the ground: the whole man is tipped and lowered, as one piece, until he rests on three points under
    his weight (the clips leave his trunk 11 to 13 cm up in the air). It comes on while he falls (FALLEN)."""
    skin, names = Skin(g), clip_worlds(g, None)[1]
    for clip in g.j["animations"]:
        if clip["name"] not in FALLEN:
            continue
        w = clip_worlds(g, clip)[0]
        q = skin.at(w[-1])
        mid = np.median(q, 0)
        for face in ConvexHull(q).simplices:
            a, b, c = q[face]
            n = np.cross(b - a, c - a)
            k = np.linalg.solve(np.c_[a[:2] - c[:2], b[:2] - c[:2]], mid[:2] - c[:2]) if abs(n[2]) > 1e-9 else (-1, -1)
            if min(*k, 1 - sum(k)) >= 0 and (a + (b - a) * k[1] + (c - a) * (1 - sum(k)))[2] < mid[2]:
                n = clips.unit(n if n[2] > 0 else -n)
                break
        tip = Rot.from_matrix(fit.arc(n, np.array([0, 0, 1.0]))).as_rotvec()
        k = smooth(np.arange(len(w)), *FALLEN[clip["name"]])
        move = np.tile(np.eye(4), (len(w), 1, 1))
        move[:, :3, :3] = Rot.from_rotvec(tip * k[:, None]).as_matrix()
        move[:, :3, 3] = mid - np.einsum("nij,j->ni", move[:, :3, :3], mid)
        floor, low = skin.floor(w), skin.floor(move[:, None] @ w)
        move[:, 2, 3] -= (low - floor) + k * floor[-1] + k * (floor - floor[-1]).clip(0)
        new = move[:, None] @ w
        print("%s: tipped by %.1f degrees, lowered by %.0f mm" % (clip["name"], np.degrees(np.linalg.norm(tip)), 1000 * (w[-1] - new[-1])[names.index("spine_01.x"), 2, 3]))
        skin.move(g, clip, w, move)


def thumb_laid(g):
    """The thumb swung at its root from where it stood to where it lies, and its last joint bent across the grip."""
    names = clip_worlds(g, None)[1]
    w = clip_worlds(g, g.j["animations"][0])[0][0]
    hand = w[names.index("hand.r"), :3, :3]
    seen = [hand.T @ w[names.index(b + ".r"), :3, :3] for b in THUMB]
    swing = fit.arc(*(clips.unit(np.array(v)) for v in THUMB_SWING))
    bend = swing @ Rot.from_rotvec(np.radians(THUMB_BEND)).as_matrix()
    chain = [np.eye(3), swing @ seen[0], swing @ seen[1], bend @ seen[2]]
    for clip in g.j["animations"]:
        for b, p, q in zip(THUMB, chain, chain[1:]):
            keys(g, clip, b + ".r", p.T @ q)


def shield_in_fist(g):
    """The shield drawn to the hand: its handle stood outside the knuckles and the fist was empty. It leans a little, or its
    board cuts the plate on the forearm."""
    lean = Rot.from_rotvec([-np.radians(LEAN), 0, 0])
    for clip in g.j["animations"]:
        for c in clip["channels"]:
            path = c["target"]["path"]
            if g.j["nodes"][c["target"]["node"]]["name"] == "cc_weapon.l" and path != "scale":
                was = g.array(clip["samplers"][c["sampler"]]["output"]).astype(float)
                new = was + np.array(HANDLE) if path == "translation" else (lean * Rot.from_quat(was)).as_matrix()
                keys(g, clip, "cc_weapon.l", new, path)


if __name__ == "__main__":
    file = Glb(sys.argv[1])
    clips.mended(file, RIGHT, LEFT, SWORD)
    file.b = bytearray(file.b)
    cleared(file)
    shared_roll(file)
    grounded(file)
    settled(file)
    shield_in_fist(file)
    thumb_laid(file)
    file.b = bytes(file.b)
    clips.save(file, sys.argv[2])
