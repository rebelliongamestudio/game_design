"""The hands and elbows of a foot soldier on every clip, read off the skeleton:

  python3 tools/units3d/scale_soldier/angles.py UNIT.glb [CLIP:FRAME ...]
Degrees, for the right (sword) and left (shield) arm: how far the hand is bent off the forearm's line, how far the
forearm is turned from the thumb up (palm down is +90, palm up is -90), and how far the elbow is bent (0: straight).
Without frames: each clip's worst and its middle value; with them: those frames, as the art review wants them.
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "mail_soldier"))
from glb import Glb, clip_worlds  # noqa: E402

unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


def between(a, b):
    return np.degrees(np.arccos(np.clip((unit(a) * unit(b)).sum(-1), -1, 1)))


def arm(w, at, side):
    """Wrist, forearm's turn and elbow over the frames `w` (n x joints x 4 x 4)."""
    p = lambda n: w[:, at[n + side], :3, 3]
    shoulder, elbow, wrist = p("c_arm_twist_offset"), p("forearm_stretch"), p("hand")
    knuckles = (p("index1") + p("middle1") + p("ring1") + p("pinky1")) / 4
    fore, upper = unit(wrist - elbow), unit(elbow - shoulder)
    bend = between(knuckles - wrist, fore)
    # across the palm, from the little finger to the index: where the thumb points, square to the forearm
    thumb = p("index1") - p("pinky1")
    thumb = unit(thumb - (thumb * fore).sum(-1, keepdims=True) * fore)
    # thumb up is where the elbow's own bend carries it: along the plane of the arm, away from the upper arm
    up = -upper - (-upper * fore).sum(-1, keepdims=True) * fore
    elbow_bend = between(upper, fore)
    up = unit(up)
    s = -1.0 if side == ".r" else 1.0
    turn = s * np.degrees(np.arctan2((np.cross(up, thumb) * fore).sum(-1), (up * thumb).sum(-1)))
    return bend, turn, elbow_bend


def main(path, *stills):
    g = Glb(path)
    clips = {a["name"]: a for a in g.j["animations"]}
    print("clip".ljust(22) + "right: wrist  turn  elbow | left: wrist  turn  elbow")
    jobs = [q.split(":") for q in stills] or [(c, None) for c in clips]
    for clip, frame in jobs:
        w, names = clip_worlds(g, clips[clip])
        at = {n: i for i, n in enumerate(names)}
        row = []
        for side in (".r", ".l"):
            a = arm(w if frame is None else w[[min(int(frame), len(w) - 1)]], at, side)
            if frame is None:
                row.append("%3.0f/%3.0f %4.0f..%4.0f %3.0f..%3.0f" % (np.median(a[0]), a[0].max(), a[1].min(), a[1].max(), a[2].min(), a[2].max()))
            else:
                row.append("%4.0f %6.0f %6.0f" % tuple(x[0] for x in a))
        print((clip if frame is None else "%s:%s" % (clip, frame)).ljust(22), " | ".join(row))


if __name__ == "__main__":
    main(*sys.argv[1:])
