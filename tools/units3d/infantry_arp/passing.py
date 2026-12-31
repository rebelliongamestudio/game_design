"""The foot's clips for foot against foot: the charge, the advance, the outer files' side-walk and the closed formation,
with the blows given and taken as two lines go through each other, and the men run into and thrown down; made on the infantry's rigged source.

In the open Blender, on the clips' work file, with `__file__` set to this file's path: `exec()` this file, then
`run_past(names)` for names of `CLIPS`, then `falls["report"](names)`. 30 frames a second, a key a frame, from frame 1.

Nobody stops (issue #2259), so every clip here is ONE stride of the gait it is given in (`GAITS`): its legs are the
capture's, its first frame and its last are the gait's own, and any clip of a gait follows any other of it. The crouched
gaits are the guarded walk with the pelvis lowered over the same footprints. The captures are taken from the motion
folder once (`captured()`). What is made by hand is above the belt:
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

TWIST = 0.55                                            # how much of the run's turn of the shoulders is kept
RAISE = 13.0                                            # degrees his trunk is raised out of the sprint's lean
LOW = 0.21                                              # metres the pelvis is lowered in the crouched walk
PACK = "infantry/Pro Sword and Shield Pack/sword and shield "
CAPTURES = {"STRAFE_1": ("strafe", True), "STRAFE_2": ("strafe (2)", True)}

# A gait: the action its legs are; how the trunk is held over them: degrees of lean more, of yaw, the share of the
# capture's own turn that is kept (None: all of it), metres lower; "back" if it is walked backwards; "lock" if its planted
# feet are made to keep the ground (`_locked`).
GAITS = {
    "RUN": {"of": "RUN", "lean": -RAISE, "twist": TWIST},
    "WALK": {"of": "WALK", "lock": True, "low": 0.02},
    "RIGHT": {"of": "STRAFE_1", "lock": True, "yaw": 32.0},          # he faces the front and goes to his right
    "LEFT": {"of": "STRAFE_2", "lock": True, "yaw": 32.0},
    "ROOF": {"of": "WALK", "lock": True, "low": 0.07, "lean": 4.0},
    "ROOF_RIGHT": {"of": "STRAFE_1", "lock": True, "yaw": 40.0, "low": 0.04},
    "ROOF_LEFT": {"of": "STRAFE_2", "lock": True, "yaw": 40.0, "low": 0.04},
    "LOW": {"of": "WALK", "lock": True, "low": LOW, "lean": 12.0, "twist": 0.5},
    "LOW_BACK": {"of": "WALK", "lock": True, "low": LOW, "lean": 12.0, "twist": 0.5, "back": True},
}
# the men at the ends of a closed formation look out to their own side over the same legs
OUT = 38.0
for _g in ("LOW", "LOW_BACK"):
    GAITS[_g + "_L"] = {**GAITS[_g], "yaw": OUT, "eyes": OUT}
    GAITS[_g + "_R"] = {**GAITS[_g], "yaw": -OUT, "eyes": -OUT}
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


def captured(motion):
    """Retarget the captures the gaits need from the folder `motion`; once a work file."""
    SPEAR["captures"](motion, {n: (PACK + file, still) for n, (file, still) in CAPTURES.items()})


_gaits = {}


def gait(name):
    """The poses of a gait, a frame each, the last one before the first comes round again."""
    if name not in _gaits:
        G = GAITS[name]
        n = int(bpy.data.actions[G["of"]].frame_range[1]) - 1
        got = [falls["still"](G["of"], f) for f in range(1, n + 1)]
        if G.get("back"):
            got = [got[-i % n] for i in range(n)]
        for i, P in enumerate(got):
            front = _frame(P) @ -Y
            own = math.degrees(math.atan2(front.x, -front.y))
            yaw = G.get("yaw", 0.0) - (own * (1 - G["twist"]) if "twist" in G else 0.0)
            P = bent(P, lean=G.get("lean", 0.0), yaw=yaw)
            P["at"] = P["at"] - Vector((0, 0, G.get("low", 0.0)))
            got[i] = looking(P, yaw=G.get("eyes", 0.0))
        if G.get("low"):
            _kneed(got)
        _gaits[name] = _locked(got) if G.get("lock") else got
    return _gaits[name]


def _kneed(got):
    """The knees of a lowered walk, bent the way the toes point: a leg that is all but straight in the capture does not say
    which way its knee goes once the pelvis comes down."""
    rig = falls["_rig"]()
    W, pb = rig.matrix_world, rig.pose.bones
    falls["_scratch"]()
    for P in got:
        falls["write"](rig, P)
        for s in SIDES:
            H, K, A = (W @ pb[n + s].head for n in ("c_thigh_fk", "c_leg_fk", "c_foot_fk"))
            toes = P["c_foot_fk" + s] @ falls["_rest"](rig, "c_foot_fk" + s).inverted() @ -Y
            u, l1, l2 = (A - H).normalized(), (K - H).length, (A - K).length
            side = (toes - u * toes.dot(u)).normalized()
            along = (l1 * l1 - l2 * l2 + (A - H).length_squared) / (2 * (A - H).length)
            to = H + u * along + side * math.sqrt(max(l1 * l1 - along * along, 0.0))
            thigh = (K - H).rotation_difference(to - H) @ falls["_q"](rig, "c_thigh_fk" + s)
            shin = (A - K).rotation_difference(A - to) @ falls["_q"](rig, "c_leg_fk" + s)
            P["c_thigh_fk" + s] = P[ROOT].inverted() @ thigh
            P["c_leg_fk" + s] = thigh.inverted() @ shin


PACE = {}                                               # gait's first pose -> metres a frame the ground goes by under it


def _locked(got):
    """The poses of a loop with each foot, while it is down, going back over the ground at one speed and lying on it; what
    that moves it is eased away through its swing. A foot is down in the longest run of frames in which its ball goes the
    way the ground does."""
    rig, kind, n = falls["_rig"](), falls["_parts"](), len(got)
    falls["_scratch"]()
    ball = {s: [P["ankle" + s] + P["c_foot_fk" + s] @ falls["_ball"](rig, s) for P in got] for s in SIDES}
    step = {s: [ball[s][(i + 1) % n] - ball[s][i] for i in range(n)] for s in SIDES}
    # the ground goes the way both feet go for the greater part of the loop
    way = max((Vector(w) for w in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0))),
              key=lambda w: (max(abs(v.dot(w)) for v in step[".l"]) > 0.02, sum(v.dot(w) > 0.01 for s in SIDES for v in step[s])))
    down = {}
    for s in SIDES:
        goes = [v.dot(way) > 0.015 for v in step[s]]
        first = max(range(n), key=lambda i: next((k for k in range(n) if not goes[(i + k) % n]), n))
        down[s] = [(first + k) % n for k in range(next(k for k in range(n) if not goes[(first + k) % n]) + 1)]
    pace = sorted(step[s][i].dot(way) for s in SIDES for i in down[s][:-1])
    pace = pace[len(pace) // 2]
    low = []
    for P in got:
        falls["write"](rig, P)
        low.append(falls["lowest"](kind))
    out = [dict(P) for P in got]
    for s in SIDES:
        run = down[s]
        mean = sum(ball[s][i].dot(way) - pace * k for k, i in enumerate(run)) / len(run)
        off = {i: (mean + pace * k - ball[s][i].dot(way), -low[i]["foot" + s].z) for k, i in enumerate(run)}
        rest = [(run[-1] + k) % n for k in range(1, n - len(run) + 1)]
        a, b = off[run[-1]], off[run[0]]
        for k, i in enumerate(rest, 1):
            u = k / (len(rest) + 1)
            u = u * u * (3 - 2 * u)
            off[i] = tuple(p + (q - p) * u for p, q in zip(a, b))
            off[i] = (off[i][0], max(off[i][1], 0.012 * min(1.0, k / 2, (len(rest) + 1 - k) / 2) - low[i]["foot" + s].z))
        for i, (along, up) in off.items():
            out[i]["ankle" + s] = got[i]["ankle" + s] + (way * along + Vector((0, 0, up))) / falls["_size"]()
    PACE[id(out)] = (pace, tuple(way), {s: (down[s][0] + 1, down[s][-1] + 1) for s in SIDES})
    return out


def _mixed(a, b, u):
    """Between two holds of an arm."""
    way = lambda p, q: Vector(p).normalized().slerp(Vector(q).normalized(), u)
    return tuple(way(a[0], b[0])), tuple(way(a[1], b[1])), a[2] + (b[2] - a[2]) * u, tuple(p + (q - p) * u for p, q in zip(a[3], b[3]))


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


def _jolt(f, n, i, big=1.0):
    """How a carried arm gives to the footfalls: twice a stride of `n` frames, a few degrees."""
    return big * math.sin(4 * math.pi * (f - 1) / n + i)


NONE = (0.0,) * 6                                       # lean, yaw, tip, the head's own yaw, the pelvis down (m), the head bowed
LAST = 22                                               # the run's stride is 21 frames; the 22nd is the first again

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
    "CHARGE_PARRY": {
        "sword": ((1, HIGH, ""), (9, HIGH, "ease"), (11, ((-0.84, -0.48, -0.26), (-0.12, -0.06, 0.99), -52, (-4, 12)), "go"), (LAST, HIGH, "ease")),
        "shield": ((1, COVER, ""), (9, ((0.55, -0.83, 0.09), (-0.39, -0.30, 0.87), -45, (8, 4)), "ease"),
                   (11, ((0.56, -0.78, -0.28), (-0.80, -0.40, 0.45), -40, (6, 1)), "go"),
                   (15, ((0.40, -0.91, -0.10), (-0.70, -0.55, 0.46), -28, (5, 1)), "ease"), (LAST, COVER, "ease")),
        "trunk": ((1, NONE, ""), (9, (9.0, -8.0, 0.0, 4.0, 0.01, 4.0), "ease"), (11, (-22.0, 34.0, -10.0, -14.0, 0.07, 16.0), "go"),
                  (15, (-6.0, 20.0, -6.0, -14.0, 0.06, 8.0), "ease"), (LAST, NONE, "ease"))},
    # A foe's blow that gets past the shield, on the left shoulder: he is turned by it, the shield flung wide, and stumbles on.
    "CHARGE_STRUCK": {
        "sword": ((1, HIGH, ""), (8, HIGH, "ease"), (10, ((-0.86, -0.42, -0.28), (-0.30, -0.42, 0.86), -46, (-3, 10)), "go"),
                  (13, ((-0.72, -0.20, -0.66), (-0.45, -0.84, 0.30), -32, (0, 6)), "ease"), (LAST, HIGH, "ease")),
        "shield": ((1, COVER, ""), (8, COVER, "ease"), (10, ((0.86, -0.25, -0.44), (0.05, -0.92, 0.38), 0, (0, 0)), "go"),
                   (14, ((0.74, -0.30, -0.60), (-0.25, -0.92, 0.30), 0, (0, 0)), "ease"), (LAST, COVER, "ease")),
        "trunk": ((1, NONE, ""), (8, NONE, "ease"), (10, (-24.0, 36.0, -14.0, 34.0, 0.04, -14.0), "go"),
                  (14, (16.0, 24.0, -12.0, 10.0, 0.11, 18.0), "ease"), (LAST, NONE, "ease"))},
}


OWN = None                                              # an arm as the gait itself has it


def _shared(P, side, keys, f, shake):
    """The pose P with the arm of `side` as `keys` have it on frame f; from and to OWN it goes over by the joints."""
    how, share = None, 1.0
    for (f0, a, _p), (f1, b, pace) in zip(keys, keys[1:]):
        if f <= f1:
            u = max(0.0, (f - f0) / (f1 - f0))
            if a is OWN or b is OWN:
                u = u ** 1.6 if pace == "go" else u * u * (3 - 2 * u)
                how, share = (b, u) if a is OWN else (a, 1 - u)
            else:
                how = _at(keys, f)
            break
    if how is None or share == 0.0:
        return P
    up, fore, twist, bend = how
    q = Quaternion(X, math.radians(shake))
    Q = _armed(P, side, (q @ Vector(up), q @ Vector(fore), twist, bend))
    return Q if share == 1.0 else falls["mix"](P, Q, share, only=ARM[side])


def stance(name):
    """The frame of a gait on which he can stop: both feet are down, half way from the one's touch to the other's lift."""
    legs = gait(name)
    n, down = len(legs), PACE[id(legs)][2]
    on = {s: {(a - 1 + k) % n for k in range((b - a) % n + 1)} for s, (a, b) in down.items()}
    both = [i for i in range(n) if all(i in v for v in on.values())]
    first = next(i for i in both if (i - 1) % n not in both)
    run = next(k for k in range(1, n + 1) if (first + k) % n not in both)
    return (first + run // 2) % n + 1


def poses(name):
    """The poses of the clip `name`, its first and its last the gait's own; a clip that stands (`stand`: its frames) has
    the gait's legs as they are in its stance."""
    K, out = CLIPS[name], []
    legs = gait(K.get("gait", "RUN"))
    if "stand" in K:
        legs = [legs[stance(K["gait"]) - 1]] * (K["stand"] - 1)
    n = len(legs)
    steady = [(1, NONE, ""), (n + 1, NONE, "ease")]
    big = K.get("jolt", (7.0, 5.0))
    for f in range(1, n + 2):
        lean, yaw, tip, look, down, bow = _at(K.get("trunk", steady), f)
        P = looking(bent(legs[(f - 1) % n], lean, yaw, tip), K.get("eyes", 6.0) + bow, look * 0.6 + GAITS[K.get("gait", "RUN")].get("eyes", 0.0))
        P["at"] = P["at"] + Vector((0, _at(K["back"], f)[0] if "back" in K else 0.0, -down))
        for side, key, i, much in ((".r", "sword", 0.0, big[0]), (".l", "shield", 1.2, big[1])):
            keys = K.get(key, OWN)
            if keys is not OWN:
                keys = ((1, keys, ""), (n + 1, keys, "ease")) if isinstance(keys[0][0], float) else keys
                P = _shared(P, side, keys, f, _jolt(f, n, i, much))
        out.append(P)
    return out


# The arms of the slower gaits, in the chest's frame.
WIND = ((-0.84, -0.19, 0.50), (0.14, 0.45, 0.88), -60, (-3, 10))            # drawn back over the shoulder
DOWN = ((-0.66, -0.62, 0.42), (0.02, 0.10, 0.99), -46, (-2, 14))            # coming down
BLOW = ((-0.18, -0.92, 0.34), (-0.02, -0.95, 0.30), -46, (-3, 24))          # the cut lands, over his shield, on the man at his left
ACROSS = ((-0.09, -0.98, 0.19), (0.08, -0.98, 0.20), -17, (1, 24))          # and goes on down across his own left
CAUGHT = ((0.55, -0.83, 0.09), (-0.39, -0.30, 0.87), -45, (8, 4))           # the shield put up to a blow
DRIVEN = ((0.56, -0.78, -0.28), (-0.80, -0.40, 0.45), -40, (6, 1))          # and driven back by it
DROPPED = ((0.72, 0.06, -0.69), (0.57, -0.15, -0.81), 0, (6, 0))            # the shield arm knocked down and out
SIDE_SWORD = ((-0.46, -0.52, -0.72), (0.62, -0.65, 0.43), -35, (-1, 10))
SIDE_SHIELD = ((0.90, -0.44, -0.01), (-0.27, -0.93, 0.26), -51, (12, 1))
LOW_SHIELD = ((0.62, -0.79, -0.04), (-0.64, -0.74, 0.20), -38, (13, 0))    # its rim under his eyes, its foot at his shins
LOW_SWORD = ((-0.60, -0.03, -0.80), (0.18, -0.98, -0.04), -43, (0, 16))     # level past the shield's edge
ROOF_SHIELD = ((0.72, -0.28, 0.63), (-0.64, -0.08, 0.76), -54, (14, 3))     # overhead and forward, over the men in front
ROOF_SWORD = ((-0.48, -0.39, -0.78), (0.37, -0.93, -0.03), -39, (0, 16))
ROOF_DRAWN = ((-0.49, 0.36, -0.80), (0.03, -0.99, -0.16), -16, (-1, 3))
ROOF_THRUST = ((0.24, -0.96, -0.13), (0.30, -0.95, 0.03), -9, (-2, 24))
ROOF_STEADY = ((0.57, -0.04, 0.82), (-0.76, 0.00, 0.65), -59, (14, 1))      # the same roof over the trunk of the thrust
SIDE_ROOF_SHIELD = ((0.74, -0.03, 0.67), (-0.62, -0.15, 0.77), -58, (14, 0))
SIDE_ROOF_SWORD = ((-0.44, -0.51, -0.73), (0.45, -0.89, 0.07), -39, (0, 16))
OFF = ((0.69, -0.73, 0.03), (-0.49, -0.86, -0.15), -30, (12, 1))            # the shield low, out of the sword's way
HIP = ((-0.25, 0.71, -0.65), (-0.41, -0.64, -0.65), -18, (-1, 14))          # the sword kept low while the shield takes a blow
SOFT = (2.5, 2.0)


def _cut(sword, shield, share):
    """A cut at the man who goes by on his left, given at the walk: the blow on frame 16 of 34."""
    k = lambda *v: tuple(x * share for x in v[:3]) + v[3:]
    return {"sword": ((1, sword, ""), (8, WIND, "ease"), (11, DOWN, "ease"), (16, BLOW, "ease"), (20, ACROSS, "ease"),
                      (29, sword, "ease"), (34, sword, "ease")),
            "shield": ((1, shield, ""), (8, shield, "ease"), (16, OFF, "ease"), (26, OFF, "ease"), (33, shield, "ease"),
                       (34, shield, "ease")),
            "trunk": ((1, NONE, ""), (8, k(-9.0, -24.0, 0.0, 14.0, 0.0, 0.0), "ease"),
                      (16, k(16.0, 40.0, -3.0, -8.0, 0.03, 4.0), "go"), (20, k(20.0, 48.0, -3.0, -8.0, 0.05, 6.0), "ease"),
                      (30, NONE, "ease"), (34, NONE, "ease")), "jolt": SOFT}


def _struck(sword, shield, share):
    """A foe's blow on the shield at the walk, on frame 17 of 34."""
    k = lambda *v: tuple(x * share for x in v[:3]) + v[3:]
    return {"sword": ((1, sword, ""), (12, sword, "ease"), (16, HIP, "ease"), (22, HIP, "ease"), (31, sword, "ease"), (34, sword, "ease")),
            "shield": ((1, shield, ""), (13, CAUGHT, "ease"), (15, CAUGHT, "ease"), (17, DRIVEN, "go"),
                       (22, ((0.40, -0.91, -0.10), (-0.70, -0.55, 0.46), -28, (5, 1)), "ease"), (31, shield, "ease"), (34, shield, "ease")),
            "trunk": ((1, NONE, ""), (14, k(8.0, -8.0, 0.0, 4.0, 0.01, 4.0), "ease"), (17, k(-22.0, 32.0, -9.0, -14.0, 0.05, 16.0), "go"),
                      (22, k(-6.0, 20.0, -6.0, -14.0, 0.05, 8.0), "ease"), (32, NONE, "ease"), (34, NONE, "ease")), "jolt": SOFT}


CLIPS = {
    **RUNS,
    # At the guarded walk (the game's MARCH).
    "ADVANCE_STRIKE": {"gait": "WALK", **_cut(OWN, OWN, 1.0)},
    "ADVANCE_PARRY": {"gait": "WALK", **_struck(OWN, OWN, 0.8)},
    "ADVANCE_STRUCK": {
        "gait": "WALK", "jolt": SOFT,
        "sword": ((1, OWN, ""), (14, OWN, "ease"), (17, ((-0.86, -0.42, -0.28), (-0.30, -0.42, 0.86), -46, (-3, 10)), "go"),
                  (22, ((-0.72, -0.20, -0.66), (-0.45, -0.84, 0.30), -32, (0, 6)), "ease"), (32, OWN, "ease"), (34, OWN, "ease")),
        "shield": ((1, OWN, ""), (14, OWN, "ease"), (17, DROPPED, "go"), (22, ((0.82, -0.18, -0.54), (0.46, -0.50, -0.73), 0, (6, 0)), "ease"),
                   (32, OWN, "ease"), (34, OWN, "ease")),
        "trunk": ((1, NONE, ""), (14, NONE, "ease"), (17, (-26.0, 34.0, 10.0, 62.0, 0.05, -24.0), "go"),
                  (22, (22.0, 30.0, 14.0, 24.0, 0.13, 24.0), "ease"), (33, NONE, "ease"), (34, NONE, "ease"))},
    # The outer files: they face out to their own side and go the way the unit goes.
    "SIDE_RIGHT": {"gait": "RIGHT", "sword": SIDE_SWORD, "shield": SIDE_SHIELD, "jolt": SOFT},
    "SIDE_LEFT": {"gait": "LEFT", "sword": SIDE_SWORD, "shield": SIDE_SHIELD, "jolt": SOFT},
    # The closed formation: its first rank and its last crouch behind the shield, the last going backwards.
    **{"LOW_WALK" + g[3:]: {"gait": g, "sword": LOW_SWORD, "shield": LOW_SHIELD, "jolt": SOFT}
       for g in ("LOW", "LOW_L", "LOW_R", "LOW_BACK", "LOW_BACK_L", "LOW_BACK_R")},
    "LOW_STRIKE": {"gait": "LOW", **_cut(LOW_SWORD, LOW_SHIELD, 0.85)},
    "LOW_PARRY": {"gait": "LOW", **_struck(LOW_SWORD, LOW_SHIELD, 0.6)},
    # Its second rank holds the shields over the first.
    "ROOF_WALK": {"gait": "ROOF", "sword": ROOF_SWORD, "shield": ROOF_SHIELD, "jolt": SOFT, "eyes": 10.0},
    "ROOF_RIGHT": {"gait": "ROOF_RIGHT", "sword": SIDE_ROOF_SWORD, "shield": SIDE_ROOF_SHIELD, "jolt": SOFT, "eyes": 10.0},
    "ROOF_LEFT": {"gait": "ROOF_LEFT", "sword": SIDE_ROOF_SWORD, "shield": SIDE_ROOF_SHIELD, "jolt": SOFT, "eyes": 10.0},
    "ROOF_STRIKE": {
        "gait": "ROOF", "jolt": SOFT, "eyes": 10.0,
        "shield": ((1, ROOF_SHIELD, ""), (11, ROOF_SHIELD, "ease"), (16, ROOF_STEADY, "go"), (19, ROOF_STEADY, "ease"),
                   (30, ROOF_SHIELD, "ease"), (34, ROOF_SHIELD, "ease")),
        "sword": ((1, ROOF_SWORD, ""), (10, ROOF_DRAWN, "ease"), (12, ROOF_DRAWN, "ease"), (16, ROOF_THRUST, "go"), (19, ROOF_THRUST, "ease"),
                  (29, ROOF_SWORD, "ease"), (34, ROOF_SWORD, "ease")),
        "trunk": ((1, NONE, ""), (11, (1.0, -5.0, 0.0, 4.0, 0.0, 0.0), "ease"), (16, (10.0, 16.0, 0.0, -14.0, 0.02, 0.0), "go"),
                  (19, (10.0, 16.0, 0.0, -14.0, 0.02, 0.0), "ease"), (30, NONE, "ease"), (34, NONE, "ease"))},
}


def _shocked(gait, sword, shield, driven, share=1.0, **more):
    """A man of the closed formation run into, as he stands, on frame 10 of 44: the shield is driven in on him, he is thrown
    back off his guard over feet that keep their ground, doubles up, rocks back once more and comes up again."""
    k = lambda *v: tuple(x * share for x in v[:3]) + v[3:]
    return {"gait": gait, "stand": 44, "jolt": (0.0, 0.0), **more,
            "sword": ((1, sword, ""), (8, sword, "ease"), (12, HIP, "ease"), (24, HIP, "ease"), (38, sword, "ease"), (44, sword, "ease")),
            "shield": ((1, shield, ""), (8, shield, "ease"), (10, driven, "go"), (14, driven, ""), (20, _mixed(driven, shield, 0.3), "ease"),
                       (28, _mixed(driven, shield, 0.65), "ease"), (38, shield, "ease"), (44, shield, "ease")),
            "trunk": ((1, NONE, ""), (8, k(5.0, 0.0, 0.0, 0.0, 0.0, 0.0), "ease"), (11, k(-42.0, 38.0, -15.0, -16.0, 0.14, 18.0), "go"),
                      (14, k(-40.0, 36.0, -15.0, -14.0, 0.17, 16.0), "ease"), (22, k(28.0, 22.0, -10.0, -8.0, 0.19, 20.0), "ease"),
                      (30, k(-9.0, 8.0, -3.0, -4.0, 0.08, 6.0), "ease"), (37, k(4.0, 2.0, 0.0, 0.0, 0.03, 2.0), "ease"),
                      (42, NONE, "ease"), (44, NONE, "ease")),
            "back": ((1, (0.0,), ""), (8, (0.0,), "ease"), (11, (0.28,), "go"), (14, (0.30,), "ease"), (22, (0.15,), "ease"),
                     (30, (0.11,), "ease"), (39, (0.0,), "ease"), (44, (0.0,), "ease"))}


PRESSED = ((0.86, -0.10, 0.16), (-0.58, -0.06, 0.81), -50, (12, 2))        # the roof beaten down on the head and the shoulder under it
# The closed formation stopped: each man of it held in his gait's stance, and run into as he stands.
for _name, _g, _sword, _shield, _more in (
        ("LOW_HOLD", "LOW", LOW_SWORD, LOW_SHIELD, {}), ("LOW_HOLD_L", "LOW_L", LOW_SWORD, LOW_SHIELD, {}),
        ("LOW_HOLD_R", "LOW_R", LOW_SWORD, LOW_SHIELD, {}), ("ROOF_HOLD", "ROOF", ROOF_SWORD, ROOF_SHIELD, {"eyes": 10.0}),
        ("ROOF_HOLD_RIGHT", "ROOF_RIGHT", SIDE_ROOF_SWORD, SIDE_ROOF_SHIELD, {"eyes": 10.0}),
        ("ROOF_HOLD_LEFT", "ROOF_LEFT", SIDE_ROOF_SWORD, SIDE_ROOF_SHIELD, {"eyes": 10.0})):
    CLIPS[_name] = {"gait": _g, "sword": _sword, "shield": _shield, "stand": 34, "jolt": (0.0, 0.0), "breathes": 0.6, **_more}
    CLIPS[_name + "_STRUCK"] = _shocked(_g, _sword, _shield, *((DRIVEN, 1.0) if _g.startswith("LOW") else (PRESSED, 0.95)), **_more)

# A man thrown down: the clip he is in, the fall of falls.py he goes over into, the frame of it he is in
# when he has lost his feet, and whether he is stopped at the shield before he does. The end is that fall's own, so its
# rise takes him up.
MET = 10                                                # the frame he runs into the other, or is run into
LOST = 10                                               # frames from there till he has lost his feet
SLOWER = 1.35                                           # how much longer than under a horse he takes to go down
FELLED = {
    "CHARGE_FALL_BACK": ("CHARGE_STRIKE", "STANDBY_FALL_BACK", 8, True),
    "CHARGE_FALL_SIDE": ("CHARGE_STRIKE", "STANDBY_FALL_SIDE", 6, True),
    "LOW_FALL_BACK": ("LOW_HOLD_STRUCK", "BRACE_FALL_BACK", 6, False),
    "ROOF_FALL_BACK": ("ROOF_HOLD_STRUCK", "STANDBY_FALL_BACK", 6, False),
}
JAMMED = ((0.42, -0.45, -0.79), (-0.86, -0.42, 0.28), -8, (3, 0))           # the shield arm folded between the two of them


def _braced(P, u):
    """The last of his run: he puts the shield shoulder forward and his weight behind it."""
    return bent(P, 9.0 * u, 14.0 * u, 0.0)


def _stopped(P, u):
    """A runner who has run into the other: the shield and the shoulder behind it stand, the rest of him comes on over them."""
    Q = bent(P, 24.0 * u, 24.0 * u, -8.0 * u)
    Q["at"] = Q["at"] + Vector((0, -0.13, -0.09)) * u
    return falls["mix"](Q, _armed(Q, ".l", JAMMED), min(u, 1.0), only=ARM[".l"])


def _flung(P, u):
    """And is flung back off them: head and shoulders first, the hips after."""
    Q = bent(P, -30.0 * u, -16.0 * u, 7.0 * u)
    Q["at"] = Q["at"] + Vector((0, 0.10, 0.03)) * u
    return Q


def felled(name):
    """The keys of a clip of FELLED: a pose a frame up to the blow and through what he does against it, then he goes."""
    of, fall, into, stopped = FELLED[name]
    own = poses(of)
    last = int(bpy.data.actions[fall].frame_range[1])
    if stopped:
        ease = lambda f: min(max((f - 3) / 6.0, 0.0), 1.0) ** 2
        keys = [(f, _braced(own[f - 1], ease(f))) for f in range(1, MET + 1)]
        keys += [(MET + 1, _stopped(own[MET], 0.8)), (MET + 3, _stopped(own[MET + 1], 1.0))]
        held, gone = own[MET + 1], falls["still"](fall, into)
        off = _flung(_stopped(held, 0.25), 0.8)
        keys += [(MET + 5, off), (MET + 7, _flung(falls["mix"](off, gone, 0.6), 0.45))]
        lost, slower = MET + 9, 1.1
    else:
        keys = [(f, own[f - 1]) for f in range(1, MET + 1)] + [(MET + 1, own[MET]), (MET + 3, own[MET + 2])]
        held, gone = keys[-1][1], falls["still"](fall, into)
        for k, u in ((5, 0.22), (7, 0.55)):             # the hips are pushed back under him, the arms fly up after
            going = falls["mix"](held, gone, u)
            for s in SIDES:
                going.update({b: held[b].slerp(gone[b], u * u) for b in ARM[s]})
            keys.append((MET + k, going))
        lost, slower = MET + LOST, SLOWER
    for f in [*range(into, last, 2), last]:
        keys.append((lost + round((f - into) * slower), falls["still"](fall, f)))
    return keys, {}


def run_past(names=None):
    """Make the clips `names` (all of CLIPS and FELLED when not given); returns how far an ankle misses its place in each, mm."""
    rig, out = falls["_rig"](), {}
    shown = [(o, o.hide_viewport) for o in bpy.data.objects if o.type == "MESH" and o.name not in ("Shield", "Weapon")]
    for o, _h in shown:
        o.hide_viewport = True
    try:
        for name in names or [*CLIPS, *FELLED]:
            if name in FELLED:
                keys, hard = felled(name)
                out[name] = falls["bake"](name, keys, hard=hard, clear=True)
                continue
            K = CLIPS[name]
            if "breathes" in K:                         # a loop as long as the guard's, breathing as it does, the feet kept
                K = CLIPS[name] = {**K, "stand": int(bpy.data.actions["STANDBY"].frame_range[1])}
            made = poses(name)
            if "back" in CLIPS[name]:
                falls["_part"](made)                    # the shield driven in stops at the man
            act = AXE["held"](name, "STANDBY", [1] * len(made))
            falls["show"](rig, act)
            falls["_near"].clear()
            worst = 0.0
            for f, P in enumerate(made, 1):
                bpy.context.scene.frame_set(f)
                worst = max(worst, falls["write"](rig, P, f))
            if "breathes" in K:
                bpy.context.scene.frame_set(1)
                home = falls["legs"](rig)
                SPEAR["sway"](bpy.data.actions[name], "STANDBY", K["breathes"])
                worst = max(worst, AXE["stand"](bpy.data.actions[name], home))
            out[name] = round(worst * 1000, 1)
    finally:
        for o, h in shown:
            o.hide_viewport = h
    return out
