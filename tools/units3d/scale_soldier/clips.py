"""The scale soldier, step 8: the clips that do not suit him, mended.

  python3 tools/units3d/scale_soldier/clips.py IN.glb OUT.glb
The heavy infantry bends the wrist by up to 81 degrees in its blows and parries, its `DEFEND` turns the forearm by 167
from the thumb up, and in `ATTACK_2` and `HIT_2` the shield hand folds back on the forearm. His forearms are bare cloth, so
all of it shows. The mending is the militia's (`../militia_cloth/clips.py`), with his sword and with more clips. In a few clips
an arm is turned a little at the shoulder (`CLEAR`): the shield's rim caught his raised visor, the sword his thigh. Two things
are then set in all 37 alike, so that one clip still goes over into the next:
- the bone at the head of each upper arm takes half of the arm's turn about itself. In `CHEER` the arm turns by 168 degrees
  against it, and the short sleeve of scales was wrung to a thread;
- the right thumb lies over the grip and the fingers; it stood off the hilt.
"""
import sys
from pathlib import Path

import numpy as np

sys.path[:0] = [str(Path(__file__).resolve().parents[1] / d) for d in ("militia_cloth", "mail_soldier")]
sys.path = [p for p in sys.path if Path(p or ".").resolve() != Path(__file__).resolve().parent]   # its rig.py is not mail_soldier's
import clips  # noqa: E402
import fit  # noqa: E402
from glb import Glb, clip_worlds  # noqa: E402
from rig import smooth  # noqa: E402
from scipy.spatial.transform import Rotation as Rot  # noqa: E402

SWORD = np.array([-0.520, 0.333, -0.086])       # the heavy infantry's sword: its point in the hand's frame
RIGHT = (*clips.STRIKES, "BLOCK_3", "BLOCK_4", "HIT_3", "DEATH_2")
LEFT = ("ATTACK", "ATTACK_2", "HIT_2", "DEATH_2")
# the whole arm turned at the shoulder so that what it holds clears him: degrees about his left-right, back and upright axis,
# and the frames over which it comes and goes (none: all through)
OUT, WIDE, LIFT = (0, 0, 8), (8, 8, 0), (0, 8, 0)
CLEAR = {("MARCH", "left"): (OUT,), ("PIVOT_LEFT", "left"): (OUT,), ("PIVOT_RIGHT", "left"): (OUT,), ("BLOCK_3", "left"): (OUT,),
         ("ATTACK", "left"): (OUT, (0, 3), (23, 30)), ("HIT_2", "left"): (OUT, (0, 5), (20, 32)),
         ("BLOCK_3", "right"): (WIDE,), ("BLOCK_4", "right"): (WIDE,), ("SLASH", "right"): (LIFT, (3, 11), (14, 22)),
         ("SLASH_3", "right"): ((8, 0, 0), (-9, -5), (4, 14)), ("DEATH_2", "right"): (LIFT, (10, 33), (104, 112))}
THUMB = ("thumb1", "c_thumb2", "c_thumb3")
THUMB_SWING = (-0.013, 0.068, -0.057), (0.010, 0.083, -0.032)      # from its root to its tip in the hand's frame: was, is
THUMB_BEND = (18, 0, -25)                       # degrees: towards the grip and across it


def keys(g, clip, bone, turns):
    """The bone's rotation track: `turns` (frames x 3 x 3) as the bone above it sees them; one turn goes for all."""
    for c in clip["channels"]:
        if c["target"]["path"] == "rotation" and g.j["nodes"][c["target"]["node"]]["name"] == bone:
            a = clip["samplers"][c["sampler"]]["output"]
            was = g.array(a)
            new = Rot.from_matrix(np.broadcast_to(turns, (len(was), 3, 3))).as_quat()
            for i in range(len(new)):
                if new[i] @ (new[i - 1] if i else was[0]) < 0:
                    new[i] *= -1
            at = g.j["accessors"][a]
            at = g.j["bufferViews"][at["bufferView"]].get("byteOffset", 0) + at.get("byteOffset", 0)
            g.b[at:at + was.nbytes] = new.astype(np.float32).tobytes()


def cleared(g):
    """The arms of CLEAR turned at the shoulder."""
    names = clip_worlds(g, None)[1]
    for clip in g.j["animations"]:
        for side in ("left", "right"):
            if (clip["name"], side) not in CLEAR:
                continue
            turn, *when = CLEAR[clip["name"], side]
            arm = clips.Arm(clip_worlds(g, clip)[0], names, side == "left")
            x = np.zeros((len(arm.at[clips.HAND]), 7))
            x[:, :3] = np.radians(turn)
            if when:
                i = np.arange(len(x))
                x *= (smooth(i, *when[0]) * (1 - smooth(i, *when[1])))[:, None]
            clips.turned(arm, x)
            clips.write(g, clip, arm)


def shared_roll(g):
    """Half of the upper arm's turn about itself goes to the bone at its head."""
    rest, names = clip_worlds(g, None)
    rest = {n: rest[0, i] for i, n in enumerate(names)}
    for clip in g.j["animations"]:
        w = clip_worlds(g, clip)[0]
        of = lambda b: w[:, names.index(b), :3, :3]
        for side in (".r", ".l"):
            head, arm = "c_arm_twist_offset" + side, "arm_stretch" + side
            axis = clips.unit(rest["forearm_stretch" + side][:3, 3] - rest[head][:3, 3])
            a, b = of(head) @ rest[head][:3, :3].T, of(arm) @ rest[arm][:3, :3].T
            q = Rot.from_matrix(np.swapaxes(a, 1, 2) @ b).as_quat()
            turn = np.unwrap(2 * np.arctan2(q[:, :3] @ axis, q[:, 3]))
            turn -= 2 * np.pi * np.round(turn[0] / (2 * np.pi))
            new = a @ Rot.from_rotvec(axis * turn[:, None] / 2).as_matrix() @ rest[head][:3, :3]
            keys(g, clip, head, np.swapaxes(of("spine_03.x"), 1, 2) @ new)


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


if __name__ == "__main__":
    file = Glb(sys.argv[1])
    clips.mended(file, RIGHT, LEFT, SWORD)
    file.b = bytearray(file.b)
    cleared(file)
    shared_roll(file)
    thumb_laid(file)
    file.b = bytes(file.b)
    clips.save(file, sys.argv[2])
