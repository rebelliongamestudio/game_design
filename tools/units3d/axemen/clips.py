"""The axemen's clips that the battle design and the king's rite ask for and their game file does not hold yet.

In the open Blender, on the axemen's rigged source (`README.md` beside this file), with `__file__` set to this
file's path: `exec()` this file, call `dress(folder)` with the folder `maps.py` wrote and `grip()` once, then
`guard()` and `untwist(clip, side)` for both arms of every clip the game file holds, `strikes()` and `cheer()`, then
`kneeling(folder)` with the local motion folder, then a call a clip (`wall_hit()`, `wall_chop()`, `turtle()`, `kneel()`), then
`gates(names)`, `arms(names)`, `wrung(names, side)` and `touches(name)`. Every clip is an action on the rig, 30
frames a second, from frame 1, beside the ones the source has. Of what the source holds, `dress()` changes two
images' files, `grip()` the axe hand's fingers and the axe's seat in the hand, in every clip alike, and `guard()`,
`untwist()`, `strikes()` and `cheer()` the arms of the clips they are called on: the wall's axe arm, the turn a
capture left at the elbows, the wrist a sword's cut left the axe hand, and the arm a cheering man throws up.

How a clip is put together:
- **It starts where the game's clips stand.** The wall clips start and end on the first frame of `DEFEND`, the wall
  the game's file holds, on its footprints; the kneel starts and ends on the first frame of `STANDBY`, and the
  turtle is `STANDBY`'s loop.
- **The body** is an actor's where the pack's actor does what the axeman does. A capture is not played from its
  own pose: what it does after its first frame is laid on the pose the clip stands in (`lay()`), so a blow taken on
  the shield is the actor's, on the axeman's own wall, and the kneeling actor's stir is on the axeman's own kneel.
- **A striking arm is one chain**, keyed joint by joint as the chest sees it (`_chain()`, `CHOP`): the trunk
  carries it, the shoulder leads, and the elbow and the wrist each follow the joint above.
- **A lifted arm takes the shoulder girdle with it**, the elbow out at his right (`CHOP`, `CHEERS`): the game's skin
  thins the sleeve as the upper arm turns against the girdle, to a point at 180 degrees.
- **An arm that holds a pose is posed first** and the gear follows the hand (`pose_arm()`): the upper arm and the
  forearm each point where the pose says, the hand lies in line with the forearm, and the forearm is turned
  about its own length, counted from the neutral turn (the thumb up with the forearm forward). A hand that is only
  moved keeps its bend and its turn (`carry()`).
- **The feet** of a standing clip stay on the footprints of its first frame (`stand()`). The kneel's legs are placed:
  no capture goes down on a knee from this guard, and two leg poses blended go through a man on tiptoe.

The figure faces -Y; his right is -X. Metres, degrees. `c_spine_03.x` is never keyed: no capture keys it, so a key
there would show in every clip.
"""
import math
from pathlib import Path

import bpy
from mathutils import Matrix, Quaternion, Vector

HERE = Path(__file__).resolve().parent
exec(open(HERE.parent / "soldier_arp" / "hit_clips.py").read())          # ease, curves, show, legs, reach, set_leg, SIDES
SPEAR = {"__file__": str(HERE.parent / "spearman" / "clips.py")}
exec(open(SPEAR["__file__"]).read(), SPEAR)                               # take, captures, settle, gates, _stand, _aim, _orient, _arm

GRIP = {"__file__": str(HERE.parent / "spearman" / "grip.py")}
exec(open(GRIP["__file__"]).read(), GRIP)                                 # hand, _finger, _thumb, _joints, _signed

TRUNK = ("c_root_master.x", "c_spine_01.x", "c_spine_02.x", "c_neck.x", "c_head.x", "c_shoulder.l", "c_shoulder.r")
ARM = {s: ("c_arm_fk" + s, "c_forearm_fk" + s, "c_hand_fk" + s) for s in SIDES}
PALM = Vector((0, 0, -1))                 # the palm's own way out of the hand, in the hand bone's frame


def _bone(fc):
    return fc.data_path.split('"')[1] if '"' in fc.data_path else ""


def kneeling(folder):
    """Retarget the kneeling actor from the motion folder onto the rig, as `CAP_KNEEL` (the spearman's captures())."""
    return SPEAR["captures"](folder, {"CAP_KNEEL": ("general/Kneeling Inspecting", False)})


def held(name, base, frames):
    """A new action `name`: its frame i holds what `base` holds on `frames[i - 1]`, a key a frame."""
    act = SPEAR["take"](name, base, list(frames))
    act.use_frame_range = False
    return act


def lay(act, src, frames, bones, share=1.0, zero=None):
    """Add to `bones` of `act` what `src` does after its frame `zero` (`frames[0]` when not given): frame i takes
    what `src` holds on `frames[i - 1]` less what it holds on `zero`, times `share` (a number, or one a frame)."""
    theirs = {(fc.data_path, fc.array_index): fc for fc in curves(bpy.data.actions[src])}
    frames = list(frames)
    for fc in curves(act):
        other = theirs.get((fc.data_path, fc.array_index))
        if _bone(fc) not in bones or other is None or fc.data_path.endswith("scale"):
            continue
        rest = other.evaluate(frames[0] if zero is None else zero)
        for kp in fc.keyframe_points:
            i = int(round(kp.co.x)) - 1
            kp.co.y += (share[i] if isinstance(share, (list, tuple)) else share) * (other.evaluate(frames[i]) - rest)
        fc.update()


def stand(act, home=None):
    """Keep both feet of `act` on the footprints `home` (legs() of its first frame when not given) under whatever
    the pelvis does; returns the most an ankle misses, metres."""
    rig, sc = bpy.data.objects["rig"], bpy.context.scene
    show(rig, act)
    f0, f1 = map(int, act.frame_range)
    sc.frame_set(f0)
    home = home or legs(rig)
    worst = 0.0
    for f in range(f0, f1 + 1):
        sc.frame_set(f)
        worst = max(worst, SPEAR["_stand"](rig, home, legs(rig), f))
    return worst


def _fig(v):
    """A direction of the figure's own (x to his right, y forward, z up) in the world's axes."""
    return Vector((-v[0], -v[1], v[2])).normalized()


def _wrist(rig, side):
    """What the arm of `side` does in the pose shown: degrees the elbow is bent; degrees the hand is bent off the
    forearm's line, toward the palm and toward the little finger; and degrees the forearm is turned from neutral (the palm
    to the body's middle with the elbow bent), + palm down, None for an arm too straight to count it from."""
    W, pb = rig.matrix_world, rig.pose.bones
    S, E, H = (W @ pb[n].head for n in ARM[side])
    up, fo = (E - S).normalized(), (H - E).normalized()
    hand = (W @ pb["hand" + side].matrix).to_3x3()
    y, palm = hand @ Vector((0, 1, 0)), hand @ PALM
    sign = 1 if side == ".l" else -1
    palm = (palm - fo * palm.dot(fo)).normalized()
    little = fo.cross(palm) * sign
    bend = (math.degrees(math.atan2(y.dot(palm), y.dot(fo))), math.degrees(math.atan2(y.dot(little), y.dot(fo))))
    hinge = up.cross(fo)
    if hinge.length < 0.2:
        return math.degrees(up.angle(fo)), bend, None
    middle = hinge.normalized() * sign
    return math.degrees(up.angle(fo)), bend, math.degrees(math.atan2(middle.cross(palm).dot(fo) * sign, middle.dot(palm)))


def _rolls(rig, side):
    """Degrees the upper arm and the forearm controls of `side` are turned about their own length from where the
    elbow's hinge alone would have them, in the pose shown. A capture leaves such turns in, and the sleeve's skin
    follows them."""
    A, pb = SPEAR["_arm"](rig, side), rig.pose.bones
    S, E, H = (pb[n].head for n in ARM[side])
    n = (E - S).cross(H - E)
    if n.length < 1e-6:
        return 0.0, 0.0
    out = []
    for name, local in zip(ARM[side][:2], (A["na"], A["nf"])):
        m = pb[name].matrix.to_3x3()
        along, has = (m @ Vector((0, 1, 0))).normalized(), m @ local
        flat, has = (n - along * n.dot(along)).normalized(), (has - along * has.dot(along)).normalized()
        out.append(math.degrees(math.atan2(flat.cross(has).dot(along), flat.dot(has))))
    return tuple(out)


def _pose(rig, side, f, a, fo, twist, bend=(0.0, 0.0), rolls=(0.0, 0.0)):
    """Key the arm of `side` on frame f, the arm first: the upper arm along `a` and the forearm along `fo` (the
    world's directions), the hand turned `twist` degrees from neutral and bent `bend` off the forearm's line.
    `rolls`: degrees the two controls are turned about their own length (_rolls())."""
    A = SPEAR["_arm"](rig, side)
    to_rig = rig.matrix_world.inverted().to_3x3()
    a, fo = (to_rig @ a).normalized(), (to_rig @ fo).normalized()
    n = a.cross(fo).normalized()
    sign = 1 if side == ".l" else -1
    SPEAR["_aim"](rig, ARM[side][0], Matrix.Rotation(math.radians(rolls[0]), 3, a) @ SPEAR["_orient"](a, n, A["na"]), f)
    SPEAR["_aim"](rig, ARM[side][1], Matrix.Rotation(math.radians(rolls[1]), 3, fo) @ SPEAR["_orient"](fo, n, A["nf"]), f)
    across = Quaternion(fo, math.radians(twist) * sign) @ (n * sign)   # the palm's way, square to the forearm
    little = fo.cross(across) * sign
    y = (fo + across * math.tan(math.radians(bend[0])) + little * math.tan(math.radians(bend[1]))).normalized()
    back = -(across - fo * (y.dot(across) / y.dot(fo))).normalized()    # the hand bone's z is the back of the hand
    SPEAR["_aim"](rig, ARM[side][2], Matrix((y.cross(back), y, back)).transposed(), f)
    return _wrist(rig, side)


def pose_arm(rig, side, f, upper, fore, twist, bend=(0.0, 0.0)):
    """Key the arm of `side` on frame f, the arm first: the upper arm along `upper` and the forearm along `fore`
    (the figure's own directions), the hand in line with the forearm and turned `twist` degrees from neutral (+ palm
    down). `bend`: degrees the hand is bent off the forearm's line, toward the palm and toward the little finger, for the
    frames that wind up or strike."""
    W = rig.matrix_world.to_3x3()
    return _pose(rig, side, f, W @ _fig(upper), W @ _fig(fore), twist, bend)


def _elbow(S, H, side_of, l1, l2):
    """The elbow of an arm from shoulder S to wrist H, on the side of the line between them that `side_of` is on;
    returns it and the wrist the arm can reach."""
    u = H - S
    d = max(min(u.length, 0.999 * (l1 + l2)), abs(l1 - l2) + 1e-4)
    u.normalize()
    ca = (l1 * l1 + d * d - l2 * l2) / (2 * l1 * d)
    v = (side_of - u * side_of.dot(u)).normalized()
    return S + (u * ca + v * math.sqrt(max(0.0, 1 - ca * ca))) * l1, S + u * d


def carry(act, side, moves=None, steady=0.0):
    """Move the hand of `side` in `act`, the arm first. `moves`: on frame i the wrist goes `moves[i - 1]` (metres,
    the figure's own directions, turned with the chest as it turns after the first frame) from where `act` has it.
    `steady`: the share of the way the wrist is held back to where the first frame has it over the ground, whatever
    the trunk does. The elbow keeps the side `act` has it on, and the hand keeps its bend and its turn, so the gear
    goes with a forearm that bends only at its joints. Returns the least the elbow is bent, degrees."""
    rig, sc = bpy.data.objects["rig"], bpy.context.scene
    W, pb = rig.matrix_world, rig.pose.bones
    chest = lambda: (W @ pb["c_spine_02.x"].matrix).to_3x3()
    show(rig, act)
    SPEAR["_last"].clear()
    f0, f1 = map(int, act.frame_range)
    sc.frame_set(f0)
    first, home = chest().inverted(), W @ pb[ARM[side][2]].head
    least = 180.0
    for f in range(f0, f1 + 1):
        sc.frame_set(f)
        S, E, H = (W @ pb[n].head for n in ARM[side])
        (_flex, bend, twist), rolls = _wrist(rig, side), _rolls(rig, side)
        to = H + (home - H) * steady
        if moves:
            move = moves[f - f0]
            to += chest() @ first @ W.to_3x3() @ Vector((-move[0], -move[1], move[2]))
        E2, H2 = _elbow(S, to, E - S, (E - S).length, (H - E).length)
        least = min(least, _pose(rig, side, f, E2 - S, H2 - E2, twist if twist is not None else 0.0, bend, rolls)[0])
    return least


def arms(clips):
    """The arms of each clip, the worst of its frames a side: the most the hand is bent off the forearm's line, and
    how far the forearm is turned from neutral (least and most, + palm down), with the frame of each."""
    rig, sc, out = bpy.data.objects["rig"], bpy.context.scene, {}
    for clip in clips:
        act = bpy.data.actions[clip]
        show(rig, act)
        f0, f1 = map(int, act.frame_range)
        r = {}
        for s in SIDES:
            rows = []
            for f in range(f0, f1 + 1):
                sc.frame_set(f)
                rows.append((f,) + _wrist(rig, s))
            bent = max(rows, key=lambda x: math.hypot(*x[2]))
            turned = [x for x in rows if x[3] is not None]
            r[s] = dict(bend=(round(math.hypot(*bent[2]), 1), bent[0]), elbow=(round(min(x[1] for x in rows)), round(max(x[1] for x in rows))),
                        twist=(round(min(x[3] for x in turned)), round(max(x[3] for x in turned))) if turned else None)
        out[clip] = r
    return out


def gates(clips, loops=("TURTLE",)):
    """What a clip must pass, as the spearman's `gates()` reads it; its `spear` is the axe and its `pavise` the
    shield."""
    out = SPEAR["gates"](clips, loops=loops)
    for clip, r in out.items():
        if clip not in loops:
            r.pop("seam_deg", None)                 # a spearman's clip of the same name may be a loop

        r["gear"] = {k.replace("spear", "axe").replace("pavise", "shield"): v for k, v in r["gear"].items()}
    return out


def _path(keys, frames):
    """Eased (frame, (x, y, z)) keys as a vector a frame."""
    return [Vector([ease([(k[0], k[1][i]) for k in keys], f) for i in range(3)]) for f in frames]


def face(act, side, share):
    """Turn the hand of `side` in `act` at the wrist, about the upright, `share` of the way back to where the
    first frame has its gear facing: a shield that is driven back stays turned to the foe."""
    rig, sc = bpy.data.objects["rig"], bpy.context.scene
    gear = bpy.data.objects["Shield" if side == ".l" else "Weapon"]
    out = lambda: (gear.matrix_world.to_3x3() @ Vector((0, 0, 1))).to_2d().normalized()
    show(rig, act)
    f0, f1 = map(int, act.frame_range)
    sc.frame_set(f0)
    home = out()
    for f in range(f0 + 1, f1 + 1):
        sc.frame_set(f)
        now = out()
        turn(rig, ARM[side][2], Quaternion((0, 0, 1), math.atan2(now.cross(home), now.dot(home)) * share), f)


def wall_hit(share=1.0, back=0.14, steady=0.35, faced=0.7):
    """WALL_HIT: a blow lands on the raised shield and he gives behind it. The wall of `DEFEND`'s first frame, and
    on it what the trunk and head of the pack's actor do as a blow lands on his raised shield (`impact`, in the
    source as `HIT_mocap`), at `share` and eased out over the last seven frames so the clip ends on the wall. The
    actor holds his shield high at his left, so his arm is not the wall's: the shield hand is held `steady` of the
    way where the wall has it while the trunk gives, and is driven `back` metres to the chest and a little down
    by the blow, on the fifth frame, and pushed out again; the wrist keeps the shield `faced` of the way to the
    front as the elbow folds. The feet stay on the wall's footprints."""
    frames = range(1, 23)
    act = held("WALL_HIT", "DEFEND", [1] * 22)
    lay(act, "HIT_mocap", frames, TRUNK, [share * ease(((1, 1.0), (15, 1.0), (22, 0.0)), f) for f in frames])
    miss = stand(act)
    path = _path(((1, (0, 0, 0)), (3, (0, -0.3 * back, 0)), (5, (0.02, -back, -0.02)), (8, (0.01, -0.8 * back, -0.03)),
                  (13, (0, -0.3 * back, -0.01)), (18, (0, 0, 0)), (22, (0, 0, 0))), frames)
    least = carry(act, ".l", path, steady)
    face(act, ".l", faced)
    return {"ankle_mm": round(miss * 1000, 2), "elbow_least": round(least)}


# The axe arm through the chop, as one chain in the chest's own frame: (frame, degrees) keys of each joint.
# The shoulder leads and each joint down the arm follows it: the elbow is still closing when the upper arm starts
# down (frame 7 to 9) and opens only as the upper arm arrives; the wrist lets go last.
# In the wall he stands side-on, the shield's shoulder to the foe, and is drawn further round as the axe goes up.
# At the top the elbow stands out at his right and the shoulder girdle is lifted with the arm, so the upper arm is
# turned under 100 degrees against the girdle: the game's skin closes the sleeve to a point as that turn
# nears 180. The upper arm is 20 degrees above the level, the forearm upright, the fist beside the head and the
# axe laid back over the right shoulder, the wrist let go toward the thumb. The upper arm comes across, toward
# the foe, only as it comes down.
CHOP = {
    # the shoulder girdle: lifted with the raised arm, then brought forward (negative: back) with the blow
    "shrug": ((1, 0), (2, 0), (6, 24), (8, 22), (10, 6), (11, 0), (30, 0)),
    "reach": ((1, 0), (2, 0), (6, 0), (8, 0), (10, 8), (11, 14), (15, 14), (26, 0), (30, 0)),
    # the arm's upright plane, to his right of the chest's front
    "side": ((1, 40), (4, 30), (6, 12), (8, 8), (9, 2), (10, -8), (11, -18), (15, -18), (26, 40), (30, 40)),
    # the upper arm above the level
    "lift": ((1, -78), (6, 20), (7, 21), (8, 18), (9, 10), (10, -6), (11, -32), (13, -40), (15, -39), (26, -78), (30, -78)),
    # the elbow
    "bend": ((1, 126), (6, 76), (7, 82), (8, 94), (9, 90), (10, 74), (11, 52), (13, 50), (15, 52), (20, 90), (26, 126), (30, 126)),
    # the forearm about its length, from neutral: the axe stays near the arm's own plane, the thumb up, all the way
    "roll": ((1, -12), (6, -15), (8, -15), (10, -6), (11, 0), (15, 0), (26, -12), (30, -12)),
    # the wrist, + toward the little finger: toward the thumb in the wind-up, which lays the axe further back
    "cock": ((1, 20), (6, -20), (8, -16), (9, -8), (10, 6), (11, 30), (13, 34), (15, 34), (20, 20), (30, 20)),
}
CHOP_OWN = ((1, 0), (4, 1), (26, 1), (30, 0))      # how far the arm is the chain's and not the wall's


def _chest(rig):
    """The chest's own front, right and up in the world, in the pose shown."""
    W, pb = rig.matrix_world, rig.pose.bones
    right = W @ pb["c_arm_fk.r"].head - W @ pb["c_arm_fk.l"].head
    up = (W @ pb["c_neck.x"].head - W @ pb["c_spine_01.x"].head).normalized()
    front = up.cross(right).normalized()
    return front, front.cross(up).normalized(), up


def _chain(rig, f, shrug, reach, side, lift, bend, roll, cock):
    """Key the axe arm on frame f as one chain, as the chest sees it. The shoulder girdle is lifted `shrug` degrees
    and brought `reach` degrees forward from where the pose has it; the arm swings in an upright plane that stands
    `side` degrees to his right of the chest's front: the upper arm `lift` degrees above the level in it, the
    elbow bent `bend`, the forearm turned `roll` from neutral and the wrist let go `cock` toward the little finger."""
    front, right, up = _chest(rig)
    girdle = Quaternion(up, math.radians(reach)) @ Quaternion(front, -math.radians(shrug))
    turn(rig, "c_shoulder.r", girdle, f)
    ahead = front * math.cos(math.radians(side)) + right * math.sin(math.radians(side))
    way = lambda deg: ahead * math.cos(math.radians(deg)) + up * math.sin(math.radians(deg))
    return _pose(rig, ".r", f, way(lift), way(lift + bend), roll, (0.0, cock))


def wall_chop(body=0.5, steady=0.6, aside=0.06, draw=(24.0, 26.0, 0.13, -0.04), press=(9.0, 8.0, 0.09, 0.04), arm=None):
    """WALL_CHOP: a chop from behind the shield. From the wall of `DEFEND`'s first frame, where the axe stands
    upright before the shoulder: the axe goes up and back over the right shoulder, comes down past the shield's
    right edge and is drawn back to its guard. 30 frames, the blow on the eleventh.

    The arm is one chain, keyed in the chest's own frame (`arm`, `CHOP` by default), so the trunk carries it and
    each joint follows the one above it. The fist rises beside the head, the forearm upright and the axe laid
    back over the right shoulder; the upper arm starts down first and the elbow closes a little more behind it, the axe
    left behind; then the elbow opens as the upper arm arrives, and the wrist lets go last, on the blow. After the
    blow the arm sinks a little further, then the elbow folds and brings the axe back to its guard. The first and
    last frames are the wall's own: over the first and last four frames the arm goes over from the wall's to
    the chain's (`CHOP_OWN`).

    The body gathers the blow and then puts its weight in it. As the axe goes back he is drawn back with it,
    `draw`: degrees the trunk leans back, degrees the right shoulder goes back, metres the pelvis goes back
    over the rear foot and metres it goes up (negative: he sits), the chest more than the waist and the head
    left on the foe. As the axe comes down he presses in, `press`: degrees forward, degrees the right shoulder
    comes through, metres the pelvis goes forward and metres down onto the front foot; he settles a little in
    the hold. In the drive the trunk also takes `body` of what the trunk of the axeman's `ATTACK` does from
    its guard.

    The shield hand is held `steady` of the way where the wall has it, so the trunk turns behind the shield and
    does not carry it aside. It goes `aside` metres to his left and a little forward as the axe goes up, to
    give the arm room past its right edge, and further forward before the trunk as it presses in. The feet
    stay on the wall's footprints."""
    rig, sc = bpy.data.objects["rig"], bpy.context.scene
    pb = rig.pose.bones
    arm = arm or CHOP
    frames = range(1, 31)
    at = [ease(((1, 14), (6, 14), (11, 19), (15, 20), (30, 23)), f) for f in frames]
    act = held("WALL_CHOP", "DEFEND", [1] * 30)
    drive = [body * ease(((1, 0), (6, 0), (11, 1), (15, 1), (26, 0), (30, 0)), f) for f in frames]
    lay(act, "ATTACK", at, TRUNK[:5], drive, zero=1)
    show(rig, act)
    for f in frames:
        sc.frame_set(f)
        b, p = ease(((1, 0), (6, 1), (8, 0.7), (10, 0)), f), ease(((8, 0), (11, 1), (13, 0.82), (15, 0.86), (26, 0), (30, 0)), f)
        shift(rig, Vector((0, draw[2] * b - press[2] * p, draw[3] * b - press[3] * p)))
        pb["c_root_master.x"].keyframe_insert("location", frame=f, group="c_root_master.x")
        lean, yaw = press[0] * p - draw[0] * b, math.radians(press[1] * p - draw[1] * b)
        turn(rig, "c_root_master.x", Quaternion((0, 0, 1), yaw * 0.35), f)
        _nod(rig, "c_spine_01.x", lean * 0.35, f)
        _nod(rig, "c_spine_02.x", lean * 0.65, f)
        turn(rig, "c_spine_02.x", Quaternion((0, 0, 1), yaw * 0.65), f)
        _nod(rig, "c_neck.x", draw[0] * b * 0.5 - press[0] * p * 0.6, f)
        turn(rig, "c_neck.x", Quaternion((0, 0, 1), -yaw * 0.6), f)
        _nod(rig, "c_head.x", -press[0] * p * 0.8, f)
    miss = stand(act)
    for f in frames[1:-1]:
        sc.frame_set(f)
        wall = {n: pb[n].matrix_basis.to_quaternion() for n in ARM[".r"]}
        _chain(rig, f, *(ease(arm[k], f) for k in ("shrug", "reach", "side", "lift", "bend", "roll", "cock")))
        _share(rig, wall, ease(CHOP_OWN, f), f)
    gone, out = (-aside, 0.04, 0), (-aside, 0.04 + press[2] + 0.06, 0)     # aside for the arm, then out before the trunk
    room = _path(((1, (0, 0, 0)), (2, (0, 0, 0)), (6, gone), (8, gone), (11, out), (15, out), (24, (0, 0, 0)), (30, (0, 0, 0))), frames)
    least = carry(act, ".l", room, steady)
    return {"ankle_mm": round(miss * 1000, 2), "elbow_least": round(least)}


# The axe arm of a man who cheers, at the top, as _chain() takes it: the shoulder girdle up with the arm, the upper arm
# out to his right and little over the level, the forearm upright, the axe's head up.
CHEERS = {"shrug": 25.0, "reach": 0.0, "side": 58.0, "lift": 20.0, "bend": 66.0, "roll": -10.0, "cock": 16.0}
UP = ((1, 0.0), (3, 0.0), (14, 1.0), (43, 1.0), (56, 0.0), (60, 0.0))       # how far up the arm is, frame by frame
SHAKE = ((15, 0.0), (20, -9.0), (26, 3.0), (32, -9.0), (38, 3.0), (43, 0.0))   # degrees the upper arm is let down and thrown up again


def cheer(arm=CHEERS, up=UP, shake=SHAKE):
    """Give `CHEER` its axe arm again; the trunk, the head, the legs and the shield arm stay the capture's. The
    capture throws the arm straight up over the head from the upper arm alone: the shoulder girdle stays down and
    the upper arm is turned 176 degrees against it, which no shoulder does, and the game's skin closes the sleeve to
    a point there. Here the arm goes from the first frame's to `arm`, `up` of the way: the girdle is lifted with
    it, the elbow stays out at his right, and the forearm and the hand follow the upper arm by one and two
    frames; twice in the hold he throws the axe up (`shake`). Reads nothing of the arm but its first frame, so
    calling it again changes nothing."""
    rig, sc = bpy.data.objects["rig"], bpy.context.scene
    pb, act = rig.pose.bones, bpy.data.actions["CHEER"]
    show(rig, act)
    first, last = map(int, act.frame_range)
    sc.frame_set(first)
    was = {n: pb[n].matrix_basis.to_quaternion() for n in ("c_shoulder.r",) + tuple(ARM[".r"])}
    for f in range(first, last + 1):
        sc.frame_set(f)
        for n, q in was.items():
            _set(rig, n, q, f)
        bpy.context.view_layer.update()
        if f in (first, last):
            continue
        _chain(rig, f, **{**arm, "lift": arm["lift"] + ease(shake, f)})
        for lag, name in enumerate(("c_shoulder.r",) + tuple(ARM[".r"])):
            to = pb[name].matrix_basis.to_quaternion()
            _set(rig, name, was[name].slerp(to, ease(up, max(first, f - max(0, lag - 1)))), f)
        bpy.context.view_layer.update()
    return wrung(["CHEER"])["CHEER"]


def _set(rig, name, q, f):
    """Key control `name` on frame f turned `q` from its rest."""
    p = rig.pose.bones[name]
    if p.rotation_mode == "QUATERNION":
        p.rotation_quaternion = q
        p.keyframe_insert("rotation_quaternion", frame=f, group=name)
    else:
        p.rotation_euler = q.to_euler(p.rotation_mode, p.rotation_euler)
        p.keyframe_insert("rotation_euler", frame=f, group=name)


def _share(rig, was, share, f):
    """Key the controls of `was` (name: the turn it had) on frame f `share` of the way from that turn to the one
    they have now."""
    if share >= 1:
        return
    pb = rig.pose.bones
    for n, q in was.items():
        _set(rig, n, q.slerp(pb[n].matrix_basis.to_quaternion(), share), f)
    bpy.context.view_layer.update()


def _twist(over, under, rest):
    """Degrees the bone with turn `under` is turned about its own length against the bone with turn `over`, from
    the rest pose's `rest` (all three in the armature's space, the last `under` as `over` sees it)."""
    q = (rest.inverted() @ (over.inverted() @ under)).to_quaternion()
    return (math.degrees(2 * math.atan2(q.y, q.w)) + 180) % 360 - 180


def _rests(rig, side):
    """The rest pose's forearm as the upper arm sees it, and its hand as the forearm sees it."""
    b = [rig.pose.bones[n].bone.matrix_local.to_3x3() for n in ARM[side]]
    return b[0].inverted() @ b[1], b[1].inverted() @ b[2]


def _turns(rig, side):
    """How far the arm of `side` is wrung in the pose shown, degrees from the rest pose's: the hand about the
    forearm, the forearm about itself at the elbow, the upper arm about itself at the shoulder."""
    pb = rig.pose.bones
    U, F, H = (pb[n].matrix.to_3x3() for n in ARM[side])
    over = pb[ARM[side][0]].parent
    rest = _rests(rig, side)
    return (_twist(F, H, rest[1]), _twist(U, F, rest[0]),
            _twist(over.matrix.to_3x3(), U, over.bone.matrix_local.to_3x3().inverted() @ pb[ARM[side][0]].bone.matrix_local.to_3x3()))


def wrung(clips, side=".r"):
    """The most each clip wrings the arm of `side`, with the frame: {clip: (hand about the forearm, forearm about
    itself, upper arm about itself)}, each (degrees, frame). The third is not to be read where the arm is lifted
    far from its rest: a turn about the arm's length cannot be told from the lift there."""
    rig, sc, out = bpy.data.objects["rig"], bpy.context.scene, {}
    for clip in clips:
        act = bpy.data.actions[clip]
        show(rig, act)
        rows = []
        for f in range(int(act.frame_range[0]), int(act.frame_range[1]) + 1):
            sc.frame_set(f)
            rows.append((f,) + _turns(rig, side))
        out[clip] = tuple((round(r[k]), r[0]) for k in (1, 2, 3) for r in [max(rows, key=lambda r: abs(r[k]))])
    return out


WRING = 70.0                              # degrees a forearm is let turn from the rest pose's; the spearman's TWIST is the wall
ROLL = (30.0, 45.0)                       # degrees of turn at the elbow a clip keeps as it is, and the most it is left with
SWINGS = tuple(range(-90, 91, 5))         # degrees the elbow is tried swung about the line from shoulder to wrist
GUARD = {"side": 40.0, "lift": -78.0, "bend": 126.0, "roll": -12.0, "cock": 20.0}     # the wall's axe arm, as _chain() takes it


def guard(clip="DEFEND", arm=GUARD):
    """Give the wall its axe arm again. The game file's `DEFEND` holds the axe upright by the helmet with the palm
    turned to his own face: the forearm is turned 145 degrees from the rest pose's, twice what a forearm does, and
    the sleeve is wrung with it. Here the arm is `arm` on the first frame: the elbow down by the ribs, the forearm
    forward and up, the thumb up, the axe upright before the shoulder with its bit to the front. Every other frame
    keeps what its arm did since the first, so the clip breathes as it did and its loop still closes.
    Returns the forearm's turn before and after."""
    rig, sc = bpy.data.objects["rig"], bpy.context.scene
    pb, act = rig.pose.bones, bpy.data.actions[clip]
    show(rig, act)
    frames = list(range(int(act.frame_range[0]), int(act.frame_range[1]) + 1))
    had = {}
    for f in frames:
        sc.frame_set(f)
        had[f] = {n: pb[n].matrix_basis.to_quaternion() for n in ARM[".r"]}
    sc.frame_set(frames[0])
    was = _turns(rig, ".r")[0]
    _chain(rig, frames[0], 0.0, 0.0, **arm)
    first, to = had[frames[0]], {n: pb[n].matrix_basis.to_quaternion() for n in ARM[".r"]}
    for f in frames[1:]:
        sc.frame_set(f)
        for n in ARM[".r"]:
            _set(rig, n, had[f][n] @ first[n].inverted() @ to[n], f)
    return round(was), wrung([clip])[clip][0][0]


def untwist(clip, side=".r", ok=WRING):
    """Take the wring out of the arm of `side` in `clip`. A capture laid on this rig leaves the forearm's control
    turned about its own length at the elbow, up to 104 degrees in `ATTACK`, which no elbow does: the sleeve is
    wrung there. On every frame the shoulder, the wrist and the hand's turn in the world stay where the clip has
    them, so the gear does not move, and a frame that needs nothing keeps its keys. The elbow's turn past `ROLL`
    is handed down the forearm to the wrist, where the rig's twist bone spreads it as a forearm turns. Where the
    hand would then be turned more than `ok` about the forearm, the whole arm is swung about the line from
    shoulder to wrist, as a man lifts or drops his elbow to turn his hand: the least that will do, changing little
    from frame to frame (the cheapest path through the whole clip, not each frame's own best), none on the first
    and the last frame, and never bringing the elbow nearer the trunk than the clip has it.
    Returns None for a clip that needs nothing; else the most the hand and the elbow were turned and are, the
    swings, and the frames keyed."""
    rig, sc = bpy.data.objects["rig"], bpy.context.scene
    pb, act, rest = rig.pose.bones, bpy.data.actions[clip], _rests(rig, side)
    show(rig, act)
    rows = []
    for f in range(int(act.frame_range[0]), int(act.frame_range[1]) + 1):
        sc.frame_set(f)
        T = SPEAR["_torso"](rig)
        S, E, W = (pb[n].head.copy() for n in ARM[side])
        U, F, H = (pb[n].matrix.to_3x3() for n in ARM[side])
        rows.append(dict(f=f, S=S, E=E, W=W, U=U, F=F, H=H, trunk=(T["hips"], T["mid"]), hand=_twist(F, H, rest[1]), elbow=_twist(U, F, rest[0])))
    was = max(abs(r["hand"]) for r in rows), max(abs(r["elbow"]) for r in rows)
    if was[0] <= ok and was[1] <= ROLL[0]:
        return None

    def off(E, trunk):                                     # the elbow's distance from the trunk's middle line
        along = (trunk[1] - trunk[0]).normalized()
        d = E - trunk[0]
        return (d - along * max(0.0, min((trunk[1] - trunk[0]).length, d.dot(along)))).length

    step = [[((a - b) / 10.0) ** 2 for b in SWINGS] for a in SWINGS]
    totals, back, found = [], [], []
    for i, r in enumerate(rows):
        over = abs(r["elbow"]) - ROLL[0]
        keep = r["elbow"] if over <= 0 else math.copysign(ROLL[0] + (ROLL[1] - ROLL[0]) * math.tanh(over / (ROLL[1] - ROLL[0])), r["elbow"])
        F = r["F"] @ Matrix.Rotation(math.radians(keep - r["elbow"]), 3, "Y")
        axis, clear = (r["W"] - r["S"]).normalized(), min(0.19, off(r["E"], r["trunk"]))
        costs, gots = [], []
        for swing in SWINGS:
            R = Matrix.Rotation(math.radians(swing), 3, axis)
            E = r["S"] + R @ (r["E"] - r["S"])
            twist = _twist(R @ F, r["H"], rest[1])
            cost = ((max(0.0, abs(twist) - ok) / 4) ** 2 + ((E - r["E"]).length / 0.10) ** 2 + (swing / 90.0) ** 2
                    + (max(0.0, clear - off(E, r["trunk"])) / 0.02) ** 2)
            costs.append(cost if swing == 0 or 0 < i < len(rows) - 1 else float("inf"))
            gots.append(dict(U=R @ r["U"], F=R @ F, twist=twist, moved=swing != 0 or keep != r["elbow"]))
        if totals:
            last, came = totals[-1], []
            for k in range(len(SWINGS)):
                j = min(range(len(SWINGS)), key=lambda j: last[j] + step[j][k])
                costs[k] += last[j] + step[j][k]
                came.append(j)
            back.append(came)
        totals.append(costs)
        found.append(gots)
    k = min(range(len(SWINGS)), key=lambda j: totals[-1][j])
    picks = [k]
    for came in reversed(back):                            # back along the cheapest path
        k = came[k]
        picks.append(k)
    picks.reverse()
    keyed = 0
    for r, gots, k in zip(rows, found, picks):
        if not gots[k]["moved"]:
            continue
        sc.frame_set(r["f"])
        SPEAR["_last"].clear()                             # each control's angles stay near the clip's own on this frame
        for n, M in zip(ARM[side], (gots[k]["U"], gots[k]["F"], r["H"])):
            SPEAR["_aim"](rig, n, M, r["f"])
        keyed += 1
    now = wrung([clip], side)[clip]
    return dict(hand=(round(was[0]), now[0]), elbow=(round(was[1]), now[1]), swing=(min(SWINGS[k] for k in picks), max(SWINGS[k] for k in picks)),
                frames=keyed)


WRIST = (18.0, 8.0)                       # degrees a striking hand bends off the forearm's line, whichever way, and the most it is let past that
TURN = 0.35                               # the share of a wrist's mend that the axe takes, turning about its head
HEAD = Vector((0, 0.45, 0))               # the middle of the axe's head, in the axe's own frame
STRIKES = ("ATTACK", "ATTACK_2", "ATTACK_VAR1", "SLASH", "SLASH_2", "SLASH_3")   # the game's clips that swing the axe
SWING = 45.0                              # degrees a striking forearm is let turn from the rest pose's: a swing shows the sleeve all round


def _soft(x, most, give):
    """x, which is not negative, kept under `most`: as it is under it, and past it at most `give` further."""
    return x if x <= most else most + give * math.tanh((x - most) / give)


def unhook(clip, side=".r", limits=WRIST, turn=TURN):
    """Give the strikes of `clip` an axeman's wrist. The game file's strikes are captures of a sword: at the end
    of a cut the arm is straight and the hand is bent 55 to 80 degrees off the forearm's line, toward its little
    finger, so that the axe lies along the forearm as a blade would; no wrist bends so, and the forearm looks
    broken at the hand. Here the hand is brought back until it is bent off the forearm's line no further than
    `limits` let it (`WRIST`), which leaves the haft across the forearm as an axe is held. `turn` of the way the
    axe turns, about its head, so the head stays where the cut has it; the rest of the way the forearm is brought
    round behind the hand, and the elbow folds to let it: the upper arm points where the elbow then has to be,
    and the wrist, with the axe, comes the little nearer the shoulder that the folded arm is shorter. The forearm
    keeps the turn about itself it has at the elbow, so what the hand's turn then asks goes down the forearm,
    where the rig's twist bone spreads it. Nothing is solved over the clip: each frame is its own, the limit is
    soft, and the mend grows over a clip's first three frames and goes over its last three, so the clip starts
    and ends where it did. A frame that is within the limits keeps its keys, and so does a clip.
    Returns None for a clip that needs nothing; else the most the hand was bent off the forearm and is, the
    least and the most the elbow was bent and is, the most the axe's head is moved (mm) and its haft turned, and
    the frames keyed."""
    rig, sc, act = bpy.data.objects["rig"], bpy.context.scene, bpy.data.actions[clip]
    pb, rest, axe = rig.pose.bones, _rests(rig, side)[0], bpy.data.objects["Weapon"]
    show(rig, act)
    f0, f1 = map(int, act.frame_range)
    rows = []
    for f in range(f0, f1 + 1):
        sc.frame_set(f)
        S, E, H = (pb[n].head.copy() for n in ARM[side])
        U, F, hand = (pb[n].matrix.to_3x3().normalized() for n in ARM[side])
        a, fo, y = (E - S).normalized(), (H - E).normalized(), (hand @ Vector((0, 1, 0))).normalized()
        bend = math.degrees(fo.angle(y))
        rows.append(dict(f=f, S=S, H=H, U=U, F=F, hand=hand, a=a, fo=fo, y=y, l1=(E - S).length, l2=(H - E).length, bend=bend,
                         head=rig.matrix_world.inverted() @ (axe.matrix_world @ HEAD),
                         bent=math.degrees(a.angle(fo)), back=(bend - _soft(bend, *limits)) * min(1.0, (f - f0) / 3.0, (f1 - f) / 3.0)))
    if all(r["bend"] - _soft(r["bend"], *limits) < 0.5 for r in rows):
        return None
    out = dict(bend=[0.0, 0.0], elbow=[(180.0, 0.0), (180.0, 0.0)], moved=0.0, turned=0.0, frames=0)
    for r in rows:
        fo, a, y, to = r["fo"], r["a"], r["y"], Vector((0, 0, 0))
        if r["back"] > 0.05:
            axis = r["fo"].cross(r["y"]).normalized()
            turned = Quaternion(axis, -math.radians(r["back"] * turn)).to_matrix()        # the axe a little toward the forearm's line, about its head
            fo = Quaternion(axis, math.radians(r["back"] * (1 - turn))) @ r["fo"]         # the forearm round behind the hand
            H = r["head"] + turned @ (r["H"] - r["head"])
            a = (H - fo * r["l2"] - r["S"]).normalized()                                  # the elbow as near where that puts it as the upper arm reaches
            to = r["S"] + a * r["l1"] + fo * r["l2"] - H
            U, F = r["a"].rotation_difference(a).to_matrix() @ r["U"], r["fo"].rotation_difference(fo).to_matrix() @ r["F"]
            F, y = F @ Matrix.Rotation(math.radians(_twist(r["U"], r["F"], rest) - _twist(U, F, rest)), 3, "Y"), turned @ r["y"]
            sc.frame_set(r["f"])
            SPEAR["_last"].clear()                         # each control's angles stay near the clip's own on this frame
            for n, M in zip(ARM[side], (U, F, turned @ r["hand"])):
                SPEAR["_aim"](rig, n, M, r["f"])
            out["frames"] += 1
            out["turned"] = max(out["turned"], r["back"] * turn)
        bent = math.degrees(a.angle(fo))
        out["bend"] = [max(out["bend"][0], r["bend"]), max(out["bend"][1], math.degrees(fo.angle(y)))]
        out["elbow"] = [(min(out["elbow"][0][0], r["bent"]), max(out["elbow"][0][1], r["bent"])), (min(out["elbow"][1][0], bent), max(out["elbow"][1][1], bent))]
        out["moved"] = max(out["moved"], to.length * 1000)
    return dict(bend=tuple(round(v) for v in out["bend"]), elbow=tuple(tuple(round(v) for v in e) for e in out["elbow"]),
                head_mm=round(out["moved"]), haft=round(out["turned"]), frames=out["frames"])


def strikes(clips=STRIKES):
    """Mend the axe arm of the game's strikes, after `untwist()` has been through every clip: the forearm's turn
    down to `SWING` (`untwist()`), then the wrist (`unhook()`). {clip: (what `untwist()` returns, what `unhook()`
    returns)}."""
    return {clip: (untwist(clip, ".r", SWING), unhook(clip)) for clip in clips}


def _lift(rig, name, degrees, f):
    """Turn control `name` so that its far end rises `degrees` toward straight up, keyed."""
    p, W = rig.pose.bones[name], rig.matrix_world
    along = (W.to_3x3() @ (p.tail - p.head)).normalized()
    turn(rig, name, Quaternion(along.cross(Vector((0, 0, 1))).normalized(), math.radians(degrees)), f)


def _nod(rig, name, degrees, f):
    """Turn control `name` about its own side-to-side line so that the face goes down `degrees`, keyed."""
    p = rig.pose.bones[name]
    side = (rig.matrix_world @ p.matrix).to_3x3() @ Vector((1, 0, 0))
    turn(rig, name, Quaternion(side, math.radians(degrees) * (1 if side.x > 0 else -1)), f)


def turtle(low=0.10, shrug=28.0, duck=(18.0, 18.0), upper=(-0.133, 0.754, 0.643), fore=(0.75, -0.433, 0.5), twist=-38.0, give=2.0,
           axe=((-0.04, 0.07, -1.0), (0.57, 0.79, -0.22), 0.0)):
    """TURTLE: the shield overhead, a loop. The guard of `STANDBY`, breath and all: the pelvis `low` metres lower,
    the left shoulder shrugged `shrug` degrees, the neck and the head ducked `duck` degrees, and the shield arm
    posed first: the upper arm up, out and forward along `upper`, the forearm in over the head along `fore` (the
    figure's own directions), the hand in line with it and turned `twist` from neutral, so the shield lies face up
    over the helmet. The arm gives `give` degrees under the shield's weight and takes it up again once a loop, the
    forearm a sixth of the loop after the upper arm. The axe arm is posed first too, `axe` (the upper arm's way,
    the forearm's way, the turn from neutral): the upper arm down along the side, the elbow bent, the forearm
    before him with the thumb up, so that the axe stands ready at his right, its head forward and under the
    shield's rim; it gives half as much, a third of the loop after the shield arm. The
    feet stay on the guard's footprints."""
    rig, sc = bpy.data.objects["rig"], bpy.context.scene
    n = int(bpy.data.actions["STANDBY"].frame_range[1])
    act = held("TURTLE", "STANDBY", range(1, n + 1))
    show(rig, act)
    SPEAR["_last"].clear()
    sc.frame_set(1)
    home, worst = legs(rig), 0.0
    for f in range(1, n + 1):
        sc.frame_set(f)
        pose = legs(rig)
        shift(rig, Vector((0, 0, -low)))
        worst = max(worst, SPEAR["_stand"](rig, home, pose, f))
        _lift(rig, "c_shoulder.l", shrug, f)
        _nod(rig, "c_neck.x", duck[0], f)
        _nod(rig, "c_head.x", duck[1], f)
        t = 2 * math.pi * (f - 1) / (n - 1)
        sag = [Quaternion((1, 0, 0), math.radians(give) * math.sin(t - lag)) for lag in (0.0, math.pi / 3)]
        flex, bend, turned = pose_arm(rig, ".l", f, sag[0] @ Vector(upper), sag[1] @ Vector(fore), twist)
        sway = Quaternion((1, 0, 0), math.radians(give) / 2 * math.sin(t - 2 * math.pi / 3))
        pose_arm(rig, ".r", f, sway @ Vector(axe[0]), sway @ Vector(axe[1]), axe[2])
    return {"ankle_mm": round(worst * 1000, 2), "elbow": round(flex), "bend": [round(b, 1) for b in bend], "twist": round(turned)}


KNEEL = ((1, 0.0), (6, 0.0), (30, 1.0), (64, 1.0), (90, 0.0), (93, 0.0))      # how far down he is, frame by frame


def _frame(along, up):
    """The orientation of a foot that points `along` with its instep to `up`."""
    along, up = along.normalized(), up.normalized()
    return Matrix((along, up, along.cross(up))).transposed()


def kneel(turned=34.0, bow=(0.0, 10.0, 14.0, 12.0), shield=((-0.30, 0.25, -0.92), (-0.10, 0.93, -0.35), 0.0),
          axe=((0.03, -0.11, -0.99), (0.35, 0.68, -0.65), 0.0), life=0.5):
    """KNEEL: down on the right knee, held, and up again, for the king's rite. 93 frames from the guard of
    `STANDBY`'s first frame and back to it; the knee is down from frame 30 to frame 64, and he takes two frames
    longer to rise than to go down.

    The legs are placed, not blended: the left foot never leaves its footprint and its knee comes over its ankle;
    the right foot turns on the ball from the guard's turned-out foot to a foot on its toes, the heel up behind
    them, and the right knee comes down ahead of it. The pelvis goes down between them, forward of the straight
    line (further forward on the way up, with the trunk leant over the front foot), and turns `turned` degrees
    to square him to the front. The trunk keeps the guard's set and is turned by `bow` (the two spine controls,
    the neck and the head, degrees the face goes down; the head two frames after the neck), and through the hold
    it takes `life` of what the trunk of the kneeling actor (`Kneeling Inspecting`, retargeted as `CAP_KNEEL`)
    does. Both arms are posed first, each (the upper arm's way, the forearm's way, the turn from neutral), the
    figure's own directions, the hand in line with the forearm: `shield` lowers the shield to stand beside the
    raised knee, and `axe` lowers the axe arm, the elbow bent and the thumb up, the axe low before him and clear of
    his thighs."""
    rig, sc = bpy.data.objects["rig"], bpy.context.scene
    W, pb = rig.matrix_world, rig.pose.bones
    n = KNEEL[-1][0]
    act = held("KNEEL", "STANDBY", [1] * n)
    show(rig, act)
    SPEAR["_last"].clear()
    sc.frame_set(1)
    home = legs(rig)
    root0 = W @ pb["c_root_master.x"].head
    (H0, K0, A0, F0), left = home[".r"], home[".l"]
    thigh, shin = (K0 - H0).length, (A0 - K0).length
    ball = W @ pb["toes_01.r"].head                                    # the joint the foot turns on; it stays where it is
    toes0 = (W.to_3x3() @ (pb["c_toes_fk.r"].tail - pb["c_toes_fk.r"].head)).normalized()
    g0 = (ball - A0).normalized()
    g1 = Vector((0, -0.35, -0.94)).normalized()                         # the heel up over the ball and behind it
    foot1 = _frame(g1, Vector((0, -0.94, 0.35))) @ _frame(g0, Vector((0, 0, 1)) - g0 * g0.z).inverted() @ F0
    q0, q1 = F0.to_quaternion(), foot1.to_quaternion()
    in_foot = F0.inverted() @ (ball - A0)
    A1 = ball - foot1 @ in_foot
    K1 = Vector((A1.x + 0.06, 0.0, 0.09))
    K1.y = A1.y - math.sqrt(shin ** 2 - (K1.x - A1.x) ** 2 - (K1.z - A1.z) ** 2)
    yaw = Matrix.Rotation(math.radians(turned), 3, "Z")
    P1 = K1 + Vector((0.07, -0.12, 1.0)).normalized() * thigh - yaw @ (H0 - root0)
    way1 = (K1 - (P1 + yaw @ (H0 - root0))).normalized()
    was = {}
    for side in SIDES:
        S, E, H = (W @ pb[b].head for b in ARM[side])
        was[side] = (_wrist(rig, side), (E - S).normalized(), (H - E).normalized(), _rolls(rig, side))
    to = {side: (W.to_3x3() @ _fig(arm[0]), W.to_3x3() @ _fig(arm[1]), arm[2]) for side, arm in ((".l", shield), (".r", axe))}
    worst = 0.0
    for f in range(1, n + 1):
        sc.frame_set(f)
        u, rising = ease(KNEEL, f), f > 47
        if u > 0:
            over = math.sin(math.pi * u)
            shift(rig, (P1 - root0) * u + Vector((0, -0.09 if rising else -0.05, 0)) * over)
            pb["c_root_master.x"].keyframe_insert("location", frame=f, group="c_root_master.x")
            turn(rig, "c_root_master.x", Quaternion((0, 0, 1), math.radians(turned) * u), f)
            for name, deg, lag in zip(("c_spine_01.x", "c_spine_02.x", "c_neck.x", "c_head.x"), bow, (0, 0, 0, 2)):
                lean = (10.0 if rising else 4.0) * over if name == "c_spine_01.x" else 0.0
                _nod(rig, name, deg * ease(KNEEL, f - lag) + lean, f)
            foot = q0.slerp(q1, u).to_matrix()
            H, Hl = W @ pb["c_thigh_fk.r"].head, W @ pb["c_thigh_fk.l"].head
            way = (K0 - H0).normalized().lerp(way1, u).normalized()
            up = (left[1] - left[0]).normalized().lerp((left[2] + Vector((0, 0, shin)) - Hl).normalized(), u).normalized()
            pose = {".r": (H, H + way * thigh, H + way * thigh + Vector((0, 0, -shin)), None),
                    ".l": (Hl, Hl + up * thigh, Hl + up * thigh + Vector((0, 0, -shin)), None)}
            worst = max(worst, set_leg(rig, ".r", pose, ball - foot @ in_foot, foot, f), set_leg(rig, ".l", pose, left[2], left[3], f))
            toes = (W.to_3x3() @ (pb["c_toes_fk.r"].tail - pb["c_toes_fk.r"].head)).normalized()
            # the toes stay on the ground as the heel comes up
            turn(rig, "c_toes_fk.r", toes.rotation_difference(toes0.slerp(Vector((0, -1, 0)), u)), f)
        # the shield goes aside before the knee comes up under it; the axe arm follows the pelvis
        for side, w in ((".l", ease(KNEEL, f - 2 if rising else f + 4)), (".r", ease(KNEEL, f - 3 if rising else f - 2))):
            if w > 0:
                (_flex, bend, twist), a, fo, rolls = was[side]
                _pose(rig, side, f, a.slerp(to[side][0], w), fo.slerp(to[side][1], w), twist + (to[side][2] - twist) * w,
                      [b * (1 - w) for b in bend], [r * (1 - w) for r in rolls])
    much = [life * min(ease(KNEEL, f), ease(((30, 0.0), (36, 1.0), (58, 1.0), (64, 0.0)), f)) for f in range(1, n + 1)]
    lay(act, "CAP_KNEEL", [max(1, min(61, f - 29)) for f in range(1, n + 1)], TRUNK[1:5], much, zero=1)
    return {"ankle_mm": round(worst * 1000, 2), "ball_mm": round((W @ pb["toes_01.r"].head - ball).length * 1000, 1)}


MAPS = {"body_mr_new": "body_mr.png", "HandAxe_mr": "HandAxe_mr.png"}     # the source's images, and the maps of maps.py


def dress(folder):
    """Point the body's and the axe's roughness and metal images at the maps `maps.py` wrote into `folder`."""
    for name, f in MAPS.items():
        im = bpy.data.images[name]
        if im.packed_file:
            im.unpack(method="REMOVE")
        im.filepath, im.source = str(Path(folder) / f), "FILE"
        im.reload()
    return {name: tuple(bpy.data.images[name].size) for name in MAPS}


HAFT = Vector((-0.005, 0, 0))             # the haft's middle line in the axe's own frame: along Y through this point
SWELL = -0.010                            # where the haft starts to swell to its butt knob, on the axe's own Y
GIVE = 0.007                              # metres the hand's flesh gives on the wood
BACKS = (0.0, 0.005, 0.010, 0.015, 0.020, 0.025, 0.030, 0.035)   # metres from the knuckles toward the wrist a haft may lie


def _in_hand(rig, axe, clip, f):
    """The axe as `clip` holds it on frame `f`, carried to the hand at rest (its matrix in the armature's space),
    and where the clip has the axe's socket then."""
    show(rig, bpy.data.actions[clip])
    bpy.context.scene.frame_set(f)
    pb = rig.pose.bones
    return (rig.data.bones["hand.r"].matrix_local @ pb["hand.r"].matrix.inverted() @ rig.matrix_world.inverted() @ axe.matrix_world,
            pb["cc_weapon.r"].location.copy())


def grip(clips=None, holds=(("DEFEND", 1), ("ATTACK", 1)), give=GIVE):
    """The axe hand closed on the haft, in every clip (`clips`: names, or every action that keys the axe's socket).

    The source's clips hold the axe in one open fist, the haft through the knuckles and 23 mm inside the palm's
    skin. Here the haft is laid across the palm, turned as the clips have it and as near the palm as its skin lets
    it, and the fingers and the thumb close on it by the spearman's solver (`spearman/grip.py`).

    The haft is 40 mm thick and the model's fingers are 73 mm long and 22 mm thick, so fingers that only touch
    the wood come a third of the way round it and read as a hand laid on the haft. The hand's flesh gives `give`
    metres on the wood instead: the palm and the pads press that far into it, which no camera sees, and the
    fingers come half round. The thumb cannot lie over fingers that end on the far side of the haft; it comes
    round the other way and ends on the wood before the index and middle fingers' tips.

    The clips hold the haft at two places, a third up it and at its butt (`holds`: a clip and frame of each). At
    the butt the source has the two last fingers on the swell of the knob; the hand goes up the haft until the
    little finger is off it (`SWELL`), a key by its share of the way between the two holds. The fingers close on
    the thicker of the two places, so one fist serves every clip and no cut between clips moves a finger. Every
    clip gets the same fist and the same seat, so a clip still starts where another ends. Calling it again
    changes nothing. Returns what was found."""
    rig, axe = bpy.data.objects["rig"], bpy.data.objects["Weapon"]
    keep = rig.animation_data.action
    h = GRIP["hand"](".r")
    (choke, at_choke), (butt, at_butt) = (_in_hand(rig, axe, c, f) for c, f in holds)
    little = h["chains"]["pinky"]
    up = max(0.0, SWELL - ((butt.inverted() @ little["first"].translation).y - little["radii"][0]))
    butt = butt @ Matrix.Translation((0, -up, 0))                            # the hand that far up the haft
    wood = GRIP["_signed"]([v.co.copy() for v in axe.data.vertices], [tuple(p.vertices) for p in axe.data.polygons])
    other = butt.inverted() @ choke
    both = lambda q: min(wood(q), wood(other @ q))
    pressed = lambda q: both(q) + give
    turn3, sink = choke.to_3x3(), GRIP["SINK"] + give
    mid = Vector((HAFT.x, (choke.inverted() @ h["knuckle"]).y, HAFT.z))      # the haft's middle line beside the knuckles
    axis, r3 = turn3 @ Vector((0, 1, 0)), h["chains"]["thumb"]["radii"][2]
    best = None
    for back in BACKS:
        origin = None
        for step in range(71):                                               # nearer the palm until its skin is in the wood
            at = h["knuckle"] - h["to_tips"] * back + h["out"] * (0.070 - 0.001 * step) - turn3 @ mid
            at += axis * (choke.translation - at).dot(axis)                  # where along the haft is the clips'
            to_gear = (Matrix.Translation(at) @ turn3.to_4x4()).inverted()
            if origin is not None and min(both(to_gear @ p) for p in h["palm_points"]) < -sink:
                break
            origin = at
        to_gear = (Matrix.Translation(origin) @ turn3.to_4x4()).inverted()
        fingers = {f: GRIP["_finger"](h, h["chains"][f], to_gear, pressed, both, sink) for f in GRIP["FINGERS"]}
        others = {}
        for f in GRIP["FINGERS"]:
            ch, a = h["chains"][f], fingers[f][1]
            others[f] = (ch["radii"], GRIP["_joints"](ch, ((ch["closes"] * a[0], 0, a[3]), ch["closes"] * a[1], ch["closes"] * a[2])))
        # the thumb comes round the other way and ends on the wood before the index and middle fingers' tips
        tips = (others["index"][1][3] + others["middle"][1][3]) / 2
        foot = to_gear.inverted() @ mid
        foot = foot + axis * (tips - foot).dot(axis)
        out, round_it = (tips - foot).normalized(), axis.cross(tips - foot).normalized()
        if round_it.dot(h["chains"]["thumb"]["first"].translation - tips) < 0:
            round_it = -round_it
        on = (others["index"][0][2] + r3) / (tips - foot).length                # a finger's and the thumb's thickness on
        out = out * math.cos(on) + round_it * math.sin(on)
        near, far = 0.0, 0.08
        for _ in range(24):
            half = (near + far) / 2
            near, far = (half, far) if pressed(to_gear @ (foot + out * half)) < r3 else (near, half)
        thumb = GRIP["_thumb"](h, to_gear, both, others, sink, foot + out * far)
        total = sum(c for c, _a in fingers.values())
        if best is None or total + thumb[0] < best[0] + best[5][0]:
            best = (total, back, origin, to_gear, fingers, thumb)
    total, back, origin, to_gear, fingers, thumb = best
    turns = {}
    for f in GRIP["FINGERS"]:
        ch, a = h["chains"][f], fingers[f][1]
        for n, x in zip(ch["names"], a):
            turns[n] = (ch["closes"] * x, 0.0, a[3] if n == ch["names"][0] else 0.0)
    ch, a = h["chains"]["thumb"], thumb[1]
    turns[ch["names"][0]], turns[ch["names"][1]], turns[ch["names"][2]] = tuple(a[:3]), (a[3], 0, 0), (a[4], 0, 0)
    to_socket = rig.data.bones["cc_weapon.r"].matrix_local.to_3x3().inverted()
    moved, lifted = to_socket @ (origin - choke.translation), to_socket @ (turn3 @ Vector((0, -up, 0)))
    span = at_butt - at_choke
    socket, done = 'pose.bones["cc_weapon.r"].location', []
    for act in bpy.data.actions:
        mine = sorted((fc for fc in curves(act) if fc.data_path == socket), key=lambda fc: fc.array_index)
        if len(mine) != 3 or (clips is not None and act.name not in clips):
            continue
        share = lambda x: max(0.0, min(1.0, (Vector([fc.evaluate(x) for fc in mine]) - at_choke).dot(span) / span.length_squared))
        shares = {round(k.co.x, 3): share(k.co.x) for fc in mine for k in fc.keyframe_points}
        for fc in curves(act):
            n = _bone(fc)
            if fc.data_path != socket and not (n in turns and fc.data_path.endswith("rotation_euler")):
                continue
            for k in fc.keyframe_points:
                if fc.data_path == socket:
                    y = k.co.y + moved[fc.array_index] + lifted[fc.array_index] * shares[round(k.co.x, 3)]
                else:
                    y = turns[n][fc.array_index]
                k.handle_left.y, k.handle_right.y, k.co.y = k.handle_left.y + y - k.co.y, k.handle_right.y + y - k.co.y, y
            fc.update()
        done.append(act.name)
    show(rig, keep)
    return dict(clips=len(done), back_mm=round(back * 1000), moved_mm=[round(x * 1000, 1) for x in origin - choke.translation],
                up_mm=round(up * 1000, 1), cost=round(total, 2), thumb=round(thumb[0], 2),
                bends={f: [round(math.degrees(x)) for x in fingers[f][1]] for f in GRIP["FINGERS"]},
                thumb_turns=[round(math.degrees(x)) for x in thumb[1]])


def touches(clip):
    """The frames of `clip` in which gear stands in the body or in the other gear: {what: [frames]}."""
    rig, sc = bpy.data.objects["rig"], bpy.context.scene
    body = next(o for o in bpy.data.objects if o.name.endswith("_body"))
    axe, shield = bpy.data.objects["Weapon"], bpy.data.objects["Shield"]
    skip = {".r": SPEAR["_held_polys"](body, ".r"), ".l": SPEAR["_held_polys"](body, ".l")}
    act = bpy.data.actions[clip]
    show(rig, act)
    out = {}
    for f in range(int(act.frame_range[0]), int(act.frame_range[1]) + 1):
        sc.frame_set(f)
        dg = bpy.context.evaluated_depsgraph_get()
        tb, ta, ts = SPEAR["_bvh"](body, dg), SPEAR["_bvh"](axe, dg), SPEAR["_bvh"](shield, dg)
        for what, hit in (("axe_body", any(b not in skip[".r"] for _a, b in ta.overlap(tb))),
                          ("shield_body", any(b not in skip[".l"] for _a, b in ts.overlap(tb))), ("axe_shield", bool(ta.overlap(ts)))):
            if hit:
                out.setdefault(what, []).append(f)
    return out
