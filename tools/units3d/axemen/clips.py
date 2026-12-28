"""The axemen's clips that the battle design and the king's rite ask for and their game file does not hold yet.

In the open Blender, on the axemen's rigged source (`README.md` beside this file), with `__file__` set to this
file's path: `exec()` this file, call `kneeling(folder)` once with the local motion folder, then a call a clip
(`wall_hit()`, `wall_chop()`, `turtle()`, `kneel()`), then `gates(names)`, `arms(names)` and `touches(name)`.
Every clip is an action on the rig, 30 frames a second, from frame 1, beside the ones the source has; nothing the
source holds is changed.

How a clip is put together:
- **It starts where the game's clips stand.** The wall clips start and end on the first frame of `DEFEND`, the wall
  the game plays, on its footprints; the kneel starts and ends on the first frame of `STANDBY`, and the turtle is
  `STANDBY`'s loop.
- **The body** is an actor's where the pack's actor does what the axeman does. A capture is not played from its
  own pose: what it does after its first frame is laid on the pose the clip stands in (`lay()`), so a blow taken on
  the shield is the actor's, on the axeman's own wall, and the kneeling actor's stir is on the axeman's own kneel.
- **The arms** are an actor's too where one exists: the chop is the arm of the axeman's own `ATTACK`, led in from
  the cocked axe of the wall and back to it (`lead()`). Where no capture holds the pose (a shield overhead, a
  shield lowered beside a knee), the arm is posed first and the gear follows the hand (`pose_arm()`): the upper arm
  and the forearm each point where the pose says, the hand lies in line with the forearm, and the forearm is turned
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
from mathutils import Euler, Matrix, Quaternion, Vector

HERE = Path(__file__).resolve().parent
exec(open(HERE.parent / "soldier_arp" / "hit_clips.py").read())          # ease, curves, show, legs, reach, set_leg, SIDES
SPEAR = {"__file__": str(HERE.parent / "spearman" / "clips.py")}
exec(open(SPEAR["__file__"]).read(), SPEAR)                               # take, captures, settle, gates, _stand, _aim, _orient, _arm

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


def lead(act, src, frames, bones, weight):
    """Lead `bones` of `act` toward what `src` holds: frame i goes the share `weight[i - 1]` of the way to `src`'s
    frame `frames[i - 1]`, a rotation the short way round and a place straight."""
    rig = bpy.data.objects["rig"]
    theirs = {(fc.data_path, fc.array_index): fc for fc in curves(bpy.data.actions[src])}
    mine = {(fc.data_path, fc.array_index): fc for fc in curves(act)}
    for bone in bones:
        order = rig.pose.bones[bone].rotation_mode
        for prop, n in (("location", 3), ("rotation_euler", 3), ("rotation_quaternion", 4)):
            path = 'pose.bones["%s"].%s' % (bone, prop)
            a_fc, b_fc = [mine.get((path, i)) for i in range(n)], [theirs.get((path, i)) for i in range(n)]
            if None in a_fc or None in b_fc:
                continue
            last = None
            for k, (f, w) in enumerate(zip(frames, weight)):
                a, b = [fc.keyframe_points[k].co.y for fc in a_fc], [fc.evaluate(f) for fc in b_fc]
                if prop == "rotation_euler":
                    q = Euler(a, order).to_quaternion().slerp(Euler(b, order).to_quaternion(), w)
                    v = last = q.to_euler(order, last or Euler(a, order))
                elif prop == "rotation_quaternion":
                    v = Quaternion(a).slerp(Quaternion(b), w)
                else:
                    v = [x + (y - x) * w for x, y in zip(a, b)]
                for i, fc in enumerate(a_fc):
                    fc.keyframe_points[k].co.y = v[i]
            for fc in a_fc:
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
    forearm's line, toward the palm and toward the thumb; and degrees the forearm is turned from neutral (the palm
    to the body's middle with the elbow bent), + palm down, None for an arm too straight to count it from."""
    W, pb = rig.matrix_world, rig.pose.bones
    S, E, H = (W @ pb[n].head for n in ARM[side])
    up, fo = (E - S).normalized(), (H - E).normalized()
    hand = (W @ pb["hand" + side].matrix).to_3x3()
    y, palm = hand @ Vector((0, 1, 0)), hand @ PALM
    sign = 1 if side == ".l" else -1
    palm = (palm - fo * palm.dot(fo)).normalized()
    thumb = fo.cross(palm) * sign
    bend = (math.degrees(math.atan2(y.dot(palm), y.dot(fo))), math.degrees(math.atan2(y.dot(thumb), y.dot(fo))))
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
    thumb = fo.cross(across) * sign
    y = (fo + across * math.tan(math.radians(bend[0])) + thumb * math.tan(math.radians(bend[1]))).normalized()
    back = -(across - fo * (y.dot(across) / y.dot(fo))).normalized()    # the hand bone's z is the back of the hand
    SPEAR["_aim"](rig, ARM[side][2], Matrix((y.cross(back), y, back)).transposed(), f)
    return _wrist(rig, side)


def pose_arm(rig, side, f, upper, fore, twist, bend=(0.0, 0.0)):
    """Key the arm of `side` on frame f, the arm first: the upper arm along `upper` and the forearm along `fore`
    (the figure's own directions), the hand in line with the forearm and turned `twist` degrees from neutral (+ palm
    down). `bend`: degrees the hand is bent off the forearm's line, toward the palm and toward the thumb, for the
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
    for r in out.values():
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


def wall_chop(body=0.5, steady=0.6, aside=0.06, inward=8.0, top=14.0, back=0.6, elbow=((0.6, 0.55, 0.58), 0.7), aim=0.05,
              draw=(24.0, 26.0, 0.13, -0.04), press=(9.0, 8.0, 0.09, 0.04), cock=42.0):
    """WALL_CHOP: a chop from behind the shield. From the wall of `DEFEND`'s first frame, where the axe is cocked on
    the shoulder: the axe goes up and back, comes down past the shield's right edge and is drawn back to the
    shoulder. 30 frames, the blow on the eleventh.

    The arm is the arm of the axeman's own `ATTACK` at its chop: led from the cocked axe `back` of the way to
    that chop's frame `top` (all the way, the actor's arm swings wide of a man in a rank), where the elbow is
    bent and the axe lies back over the shoulder, and the whole arm turned at the shoulder until the upper arm
    points `elbow[1]` of the way to `elbow[0]` (the figure's own directions), the elbow up before him and not
    out at his side; then all the way into its drive (to frame 19) in four frames and its blow held four, then
    led back. The elbow is kept `cock` degrees more bent over the top than the actor's and straightens in the
    drive, so the forearm is thrown and the arm is not a stiff lever. The arm is turned `inward` degrees about
    the upright through the shoulder for the turn the trunk does not make. Through the blow the hand is turned
    at the wrist about the upright until the haft points `aim` to his left of straight ahead (a share of its
    length), so the axe lands on the man before him and stays there.

    The body gathers the blow and then puts its weight in it. As the axe goes back he is drawn back with it,
    `draw`: degrees the trunk leans back, degrees the right shoulder goes back, metres the pelvis goes back
    over the rear foot and metres it goes up (negative: he sits), the chest more than the waist and the head
    left on the foe. As the axe comes down he presses in, `press`: degrees forward, degrees the right shoulder
    comes through, metres the pelvis goes forward and metres down onto the front foot; he settles a little in
    the hold. In the drive the trunk also takes `body` of what `ATTACK`'s trunk does from its guard.

    The shield hand is held `steady` of the way where the wall has it, so the trunk turns behind the shield and
    does not carry it aside. It goes `aside` metres to his left and a little forward as the axe goes up, to
    give the arm room past its right edge, and further forward before the trunk as it presses in. The feet
    stay on the wall's footprints."""
    rig, sc = bpy.data.objects["rig"], bpy.context.scene
    W, pb = rig.matrix_world, rig.pose.bones
    axe = bpy.data.objects["Weapon"]
    frames = range(1, 31)
    at = [ease(((1, top), (6, top), (7, top + 0.3), (11, 19), (15, 20), (30, 23)), f) for f in frames]
    much = [ease(((1, 0), (6, back), (9, 1), (15, 1), (26, 0), (30, 0)), f) for f in frames]
    act = held("WALL_CHOP", "DEFEND", [1] * 30)
    lead(act, "ATTACK", at, ARM[".r"] + ("c_shoulder.r", "cc_weapon.r"), much)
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
    for f in frames:
        sc.frame_set(f)
        share = ease(((1, 0), (7, 0.3), (11, 1), (15, 1), (26, 0), (30, 0)), f)
        turn(rig, "c_arm_fk.r", Quaternion((0, 0, 1), math.radians(inward) * share), f)
        w = elbow[1] * ease(((1, 0), (5, 1), (8, 1), (10, 0)), f)
        if w > 0:
            S, E = (W @ pb[n].head for n in ARM[".r"][:2])
            turn(rig, "c_arm_fk.r", Quaternion().slerp((E - S).rotation_difference(W.to_3x3() @ _fig(elbow[0])), w), f)
        more = cock * ease(((6, 0), (8, 1), (9, 1), (10, 0.6), (11, 0)), f)
        if more > 0:
            S, E, H = (W @ pb[n].head for n in ARM[".r"])
            turn(rig, "c_forearm_fk.r", Quaternion((E - S).cross(H - E).normalized(), math.radians(more)), f)
    gone, out = (-aside, 0.04, 0), (-aside, 0.04 + press[2] + 0.06, 0)     # aside for the arm, then out before the trunk
    room = _path(((1, (0, 0, 0)), (2, (0, 0, 0)), (6, gone), (8, gone), (11, out), (15, out), (24, (0, 0, 0)), (30, (0, 0, 0))), frames)
    least = carry(act, ".l", room, steady)
    show(rig, act)
    for f in frames:
        w = ease(((8, 0), (11, 1), (16, 1), (23, 0)), f)
        if w > 0:
            sc.frame_set(f)
            haft = (axe.matrix_world.to_3x3() @ Vector((0, 1, 0))).to_2d().normalized()
            to = Vector((aim, -1)).normalized()
            turn(rig, "c_hand_fk.r", Quaternion((0, 0, 1), math.atan2(haft.cross(to), haft.dot(to)) * w), f)
    return {"ankle_mm": round(miss * 1000, 2), "elbow_least": round(least)}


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


def turtle(low=0.10, shrug=28.0, duck=(18.0, 18.0), upper=(-0.133, 0.754, 0.643), fore=(0.75, -0.433, 0.5), twist=-60.0, give=2.0,
           axe=((0.40, 0.0, -0.92), (0.0, 0.75, -0.66), -20.0)):
    """TURTLE: the shield overhead, a loop. The guard of `STANDBY`, breath and all: the pelvis `low` metres lower,
    the left shoulder shrugged `shrug` degrees, the neck and the head ducked `duck` degrees, and the shield arm
    posed first: the upper arm up, out and forward along `upper`, the forearm in over the head along `fore` (the
    figure's own directions), the hand in line with it and turned `twist` from neutral, so the shield lies face up
    over the helmet. The arm gives `give` degrees under the shield's weight and takes it up again once a loop, the
    forearm a sixth of the loop after the upper arm. The axe arm is posed first too, `axe` (the upper arm's way,
    the forearm's way, the turn from neutral): the upper arm down along the side, the forearm forward and down,
    so that the axe lies low before the right thigh, its head forward, inside his own width (upright before the
    chest it would stand in the shield); it gives half as much, a third of the loop after the shield arm. The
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
          axe=((0.12, -0.30, -0.95), (0.05, 0.40, -0.91), 0.0), life=0.5):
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
    raised knee, and `axe` lets the axe arm hang, the axe low and level beside the knee that is down."""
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
