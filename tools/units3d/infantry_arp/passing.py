"""The foot's charge and the blows given and taken as two lines run through each other, made on the infantry's rigged
source.

In the open Blender, on the clips' work file, with `__file__` set to this file's path: `exec()` this file, then
`run_past(names)` for names of `RUNS`, then `falls["report"](names)`. 30 frames a second, a key a frame, from frame 1.

Nobody stops (issue #2259), so every clip here is ONE stride of the run it is given in: its legs are the captured run's,
its first frame and its last are the charge's own, and any of them follows any other. What is made by hand is above the
belt:
- **The trunk** is the run's with its twist damped (`TWIST`) and its lean raised (`RAISE`), the head up on the foe; a
  blow bends it further (`bend` in a clip's keys).
- **An arm** is one chain keyed in the chest's frame, the hand in line with the forearm but where a key says otherwise.
- The foe goes by on his left, the shield's side: everybody keeps to his own right, as the horse do.

The figure faces -Y; his left is +X. Metres, degrees. `c_spine_03.x` is never keyed.
"""
import math
from pathlib import Path

import bpy
from mathutils import Quaternion, Vector

HERE = Path(__file__).resolve().parent
falls = {"__file__": str(HERE / "falls.py")}
exec(open(falls["__file__"]).read(), falls)
AXE, SPEAR, SIDES, ARM, ROOT = (falls[k] for k in ("AXE", "SPEAR", "SIDES", "ARM", "ROOT"))

RUN = "RUN"
STRIDE = 21                                             # frames of its loop; frame 22 is frame 1 again
TWIST = 0.55                                            # how much of the run's turn of the shoulders is kept
RAISE = 13.0                                            # degrees his trunk is raised out of the sprint's lean
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))

# An arm: the upper arm's way, the forearm's, the hand's turn from neutral, its bend (toward the palm, the little finger).
HIGH = ((-0.86, -0.38, 0.30), (0.0, 0.05, 1.0), -58, (-4, 14))      # the sword up over the right shoulder, its point back
COVER = ((0.36, -0.80, -0.50), (-0.70, -0.66, 0.30), 0, (0, 0))     # the shield before the chest


def _frame(P):
    """The chest of the pose P as it stands to the world: what an arm's ways are turned by."""
    return P[ROOT] @ P["c_spine_01.x"] @ P["c_spine_02.x"] @ falls["_rest"](falls["_rig"](), "c_spine_02.x").inverted()


def _turn(P, bone, q):
    """The pose P with `bone` and all it carries turned by q, as the world has it."""
    out = dict(P)
    over = Quaternion()
    for b in {ROOT: (), "c_spine_01.x": (ROOT,), "c_spine_02.x": (ROOT, "c_spine_01.x"),
              "c_neck.x": (ROOT, "c_spine_01.x", "c_spine_02.x"),
              "c_head.x": (ROOT, "c_spine_01.x", "c_spine_02.x", "c_neck.x")}[bone]:
        over = over @ P[b]
    out[bone] = over.inverted() @ q @ over @ P[bone]
    return out


def bent(P, lean=0.0, yaw=0.0, tip=0.0):
    """The trunk of P leant forward, turned to his left and tipped to his left, by degrees shared over the spine."""
    for bone, share in (("c_spine_01.x", 0.4), ("c_spine_02.x", 0.6)):
        q = (Quaternion(Z, math.radians(yaw * share)) @ Quaternion(X, math.radians(lean * share))
             @ Quaternion(Y, math.radians(tip * share)))
        P = _turn(P, bone, q)
    return P


def looking(P, down=6.0, yaw=0.0):
    """The head of P up on the foe, whatever the trunk does; the neck goes half of the way."""
    rest = falls["_rest"](falls["_rig"](), "c_head.x")
    want = Quaternion(Z, math.radians(yaw)) @ Quaternion(X, math.radians(down)) @ rest
    chest = P[ROOT] @ P["c_spine_01.x"] @ P["c_spine_02.x"]
    out = dict(P)
    head = chest @ P["c_neck.x"] @ P["c_head.x"]
    out["c_neck.x"] = chest.inverted() @ Quaternion().slerp(want @ head.inverted(), 0.5) @ chest @ P["c_neck.x"]
    out["c_head.x"] = (chest @ out["c_neck.x"]).inverted() @ want
    return out


_strides = {}


def stride():
    """The run's own poses, a frame each, the trunk steadied and raised."""
    if not _strides:
        got = [falls["still"](RUN, f) for f in range(1, STRIDE + 1)]
        rest = falls["_rest"](falls["_rig"](), "c_spine_02.x")
        for i, P in enumerate(got):
            chest = P[ROOT] @ P["c_spine_01.x"] @ P["c_spine_02.x"] @ rest.inverted()
            front = chest @ -Y
            yaw = math.degrees(math.atan2(front.x, -front.y))
            got[i] = looking(bent(P, lean=-RAISE, yaw=-yaw * (1 - TWIST)))
        _strides[RUN] = got
    return _strides[RUN]


def _mixed(a, b, u):
    """Between two holds of an arm."""
    way = lambda p, q: Vector(p).normalized().slerp(Vector(q).normalized(), u)
    return way(a[0], b[0]), way(a[1], b[1]), a[2] + (b[2] - a[2]) * u, tuple(p + (q - p) * u for p, q in zip(a[3], b[3]))


def _at(keys, f):
    """What `keys` ((frame, value, pace into it)) hold on frame f; pace: "ease", or "go" for a blow, which speeds up all
    the way and is not slowed before it lands."""
    for (f0, a, _p), (f1, b, pace) in zip(keys, keys[1:]):
        if f <= f1:
            u = max(0.0, (f - f0) / (f1 - f0))
            u = u ** 1.6 if pace == "go" else u * u * (3 - 2 * u)
            return _mixed(a, b, u) if isinstance(a[0], tuple) else tuple(p + (q - p) * u for p, q in zip(a, b))
    return keys[-1][1]


def _armed(P, side, how):
    """The pose P with the arm of `side` as `how` has it in the chest's frame."""
    C = _frame(P)
    return falls["arm"](P, side, (C @ Vector(how[0]), C @ Vector(how[1]), how[2], how[3]))


def _jolt(f, i, big=1.0):
    """How a carried arm gives to the footfalls: twice a stride, a few degrees."""
    return big * math.sin(4 * math.pi * (f - 1) / STRIDE + i)


NONE = (0.0,) * 6                                       # lean, yaw, tip, the head's own yaw, the pelvis down (m), the head bowed
LAST = STRIDE + 1

RUNS = {
    # The sword up, the shield before him, shouting: the last stretch before the foe.
    "CHARGE": {"sword": ((1, HIGH, ""), (LAST, HIGH, "ease")), "shield": ((1, COVER, ""), (LAST, COVER, "ease")),
               "trunk": ((1, NONE, ""), (LAST, NONE, "ease"))},
    # A cut from over the shoulder at the man who goes by on his left, over the rim of his own shield, which goes out and
    # down before it; the trunk is drawn back first and thrown in with the blow, the blade follows the man as he passes.
    "CHARGE_STRIKE": {
        "sword": ((1, HIGH, ""), (5, ((-0.84, -0.19, 0.50), (0.14, 0.45, 0.88), -60, (-3, 10)), "ease"),
                  (7, ((-0.66, -0.62, 0.42), (0.02, 0.10, 0.99), -46, (-2, 14)), "ease"),
                  (10, ((-0.30, -0.89, 0.33), (-0.23, -0.84, 0.48), -14, (0, 26)), "go"),
                  (13, ((0.11, -0.97, 0.24), (0.27, -0.92, 0.29), -34, (0, 24)), "ease"),
                  (17, ((-0.55, -0.50, -0.30), (-0.05, -0.45, 0.88), -30, (0, 8)), "ease"), (LAST, HIGH, "ease")),
        "shield": ((1, COVER, ""), (5, ((0.40, -0.80, -0.45), (-0.62, -0.74, 0.28), 0, (0, 0)), "ease"),
                   (10, ((0.62, -0.78, 0.02), (-0.60, -0.80, -0.03), -16, (3, 0)), "ease"),
                   (13, ((0.80, -0.58, -0.10), (-0.42, -0.90, -0.10), -12, (3, 0)), "ease"), (LAST, COVER, "ease")),
        "trunk": ((1, NONE, ""), (5, (-9.0, -22.0, 0.0, 14.0, 0.0, 0.0), "ease"), (10, (12.0, 24.0, -3.0, -20.0, 0.03, 4.0), "go"),
                  (13, (14.0, 30.0, -3.0, -16.0, 0.04, 4.0), "ease"), (LAST, NONE, "ease"))},
    # A foe's blow caught on the shield, put up to it on his left: it is driven back on him, his left shoulder gives and he
    # ducks behind the rim.
    "CHARGE_BLOCK": {
        "sword": ((1, HIGH, ""), (9, HIGH, "ease"), (11, ((-0.84, -0.48, -0.26), (-0.12, -0.06, 0.99), -52, (-4, 12)), "go"), (LAST, HIGH, "ease")),
        "shield": ((1, COVER, ""), (9, ((0.55, -0.83, 0.09), (-0.39, -0.30, 0.87), -45, (8, 4)), "ease"),
                   (11, ((0.56, -0.78, -0.28), (-0.80, -0.40, 0.45), -40, (6, 1)), "go"),
                   (15, ((0.40, -0.91, -0.10), (-0.70, -0.55, 0.46), -28, (5, 1)), "ease"), (LAST, COVER, "ease")),
        "trunk": ((1, NONE, ""), (9, (9.0, -8.0, 0.0, 4.0, 0.01, 4.0), "ease"), (11, (-22.0, 34.0, -10.0, -14.0, 0.07, 16.0), "go"),
                  (15, (-6.0, 20.0, -6.0, -14.0, 0.06, 8.0), "ease"), (LAST, NONE, "ease"))},
    # A foe's blow that gets past the shield, on the left shoulder: he is turned by it, the shield flung wide, and stumbles on.
    "CHARGE_HIT": {
        "sword": ((1, HIGH, ""), (8, HIGH, "ease"), (10, ((-0.86, -0.42, -0.28), (-0.30, -0.42, 0.86), -46, (-3, 10)), "go"),
                  (13, ((-0.72, -0.20, -0.66), (-0.45, -0.84, 0.30), -32, (0, 6)), "ease"), (LAST, HIGH, "ease")),
        "shield": ((1, COVER, ""), (8, COVER, "ease"), (10, ((0.86, -0.25, -0.44), (0.05, -0.92, 0.38), 0, (0, 0)), "go"),
                   (14, ((0.74, -0.30, -0.60), (-0.25, -0.92, 0.30), 0, (0, 0)), "ease"), (LAST, COVER, "ease")),
        "trunk": ((1, NONE, ""), (8, NONE, "ease"), (10, (-24.0, 36.0, -14.0, 34.0, 0.04, -14.0), "go"),
                  (14, (16.0, 24.0, -12.0, 10.0, 0.11, 18.0), "ease"), (LAST, NONE, "ease"))},
}


def poses(name):
    """The poses of the clip `name`, its first and its last the charge's own."""
    K, run, out = RUNS[name], stride(), []
    for f in range(1, LAST + 1):
        P = dict(run[(f - 1) % STRIDE])
        lean, yaw, tip, look, down, bow = _at(K["trunk"], f)
        P = looking(bent(P, lean, yaw, tip), 6.0 + bow, look * 0.6)
        P["at"] = P["at"] - Vector((0, 0, down))
        for side, key, i in ((".r", "sword", 0.0), (".l", "shield", 1.2)):
            up, fore, twist, bend = _at(K[key], f)
            q = Quaternion(X, math.radians(_jolt(f, i, 7.0 if key == "sword" else 5.0)))
            P = _armed(P, side, (q @ Vector(up), q @ Vector(fore), twist, bend))
        out.append(P)
    return out


def run_past(names=None):
    """Make the clips `names` (all when not given); returns how far an ankle misses its place in each, mm."""
    rig, out = falls["_rig"](), {}
    shown = [(o, o.hide_viewport) for o in bpy.data.objects if o.type == "MESH" and o.name not in ("Shield", "Weapon")]
    for o, _h in shown:
        o.hide_viewport = True
    try:
        for name in names or RUNS:
            made = poses(name)
            act = AXE["held"](name, "STANDBY", [1] * LAST)
            falls["show"](rig, act)
            falls["_near"].clear()
            worst = 0.0
            for f, P in enumerate(made, 1):
                bpy.context.scene.frame_set(f)
                worst = max(worst, falls["write"](rig, P, f))
            out[name] = round(worst * 1000, 1)
    finally:
        for o, h in shown:
            o.hide_viewport = h
    return out
