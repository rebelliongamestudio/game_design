"""The spearman's clips, made on his rigged source from the captures the project has and from hand keys.

In the open Blender, on the clips' source (`README.md` beside this file), with `__file__` set to this file's path:
`exec()` this file, then a call a step: `captures(folder)`, the grips (`grip.py`), then a clip a call (`idle()`,
`walk()`, and `clip(name)` for each name of `CLIPS`), then `gates(clips)`. Every clip is an action under the name
the foot soldiers' contract gives it (`tools/units3d/infantry_arp/README.md`) or, for what only a spearman does,
the name `README.md` gives it; the captures stay beside them as `CAP_*`, never shipped.

How a clip is put together:
- **The body** is a capture, or several laid end to end (`join()`): the legs, the pelvis and the trunk as the actor
  moved, a frame a key. A capture retargeted onto this body hangs over the ground, so each frame is set down on it
  (`settle()`).
- **The hands** take their fingers and their socket bone from a grip (`GRIP_*`). The fist may slide along the
  shaft and the pavise's hand may roll about its bar through a clip.
- **The gear** is where the clip's poses have it (`POSES`): held from the chest, or standing on the ground. Between
  two poses it goes the straight way, and what the clip lays over them (a thrust, a jolt) is added.
- **The arms** are placed: each frame says where the spear and the pavise are in the world, and the upper arm,
  forearm and hand that hold them there are found (two bones and an elbow that keeps its side, and may swing out to
  spare the wrist) and keyed on the FK controls. The spear may turn about its own shaft in the fist, so the turn
  that bends the wrist least is taken.
- **The feet** of a standing clip stay on the footprints of its first frame.
- **A man who falls** lets go: from that frame his arms are the capture's again, and the socket bones carry the
  spear and the pavise to the ground (`fall()`).

The figure faces -Y; his right is -X. Metres, degrees, 30 frames a second. `c_spine_03.x` is never keyed: no
capture keys it, so a key there would show in every clip.
"""
import math
from pathlib import Path

import bpy
from mathutils import Matrix, Quaternion, Vector
from mathutils.bvhtree import BVHTree

HERE = Path(__file__).resolve().parent
exec(open(HERE.parent / "soldier_arp" / "hit_clips.py").read())      # ease, curves, show, legs, reach, set_leg, turn, shift, sole
exec(open(HERE.parent / "soldier_arp" / "check_gear.py").read())     # _held_polys, _bvh

PACK = "infantry/Pro Sword and Shield Pack/sword and shield "
# The captures the clips are made of, name: (file in the motion folder, made in place).
CAPTURES = {"CAP_STAND": ("general/Start Walking", False), "CAP_KNEEL": ("general/Kneeling Inspecting", False),
            "CAP_WALK": (PACK + "walk", True), "CAP_ROAD": ("general/Standard Walk", True)}
CAPTURES.update({"CAP_" + name: (PACK + file, False) for name, file in (
    ("IDLE4", "idle (4)"), ("BLOCK", "block"), ("BLOCK2", "block (2)"), ("BLOCK_IDLE", "block idle"),
    ("CROUCH", "crouch"), ("CR_BLOCK", "crouch block"), ("CR_BLOCK_IDLE", "crouch block idle"), ("CR_IDLE", "crouch idle"),
    ("CROUCHING", "crouching"), ("CROUCHING2", "crouching (2)"), ("ATTACK4", "attack (4)"),
    ("IMPACT", "impact"), ("IMPACT2", "impact (2)"), ("IMPACT3", "impact (3)"),
    ("DEATH", "death"), ("DEATH2", "death (2)"), ("POWER", "power up"))})
GEAR = {".r": "Weapon", ".l": "Shield"}
SPEAR_GRIP = 1.15                         # metres from the butt to the spear's origin
TRUNK = ("c_root_master.x", "c_spine_01.x", "c_spine_02.x", "c_neck.x", "c_head.x", "c_shoulder.l", "c_shoulder.r")
ELBOW = {".r": (-0.45, 0.55, -0.70), ".l": (0.45, 0.55, -0.70)}        # where an elbow points: down, back and out
TURN_RATE = 24.0                          # degrees a frame the fist may turn about the shaft as it changes its grip
GRAVITY = 9.81 / 30 ** 2                  # metres a frame a frame
TOSS = 0.035                              # metres a frame the spear is going up as the fist lets it go
TOPPLE = 26                               # frames a pavise let go takes to lie flat
LET_GO = 6                                # frames the arms take from the gear they held back to the capture
_last = {}                                # the Euler angles a control was last keyed with, so the next key is near them


def captures(folder, names=CAPTURES):
    """Retarget the captures of `names` from the motion folder onto the rig, as `soldier_arp/retarget.py` does."""
    src = (HERE.parent / "soldier_arp" / "retarget.py").read_text()
    ns = {}
    exec(src, ns)
    ns["MOTION"] = Path(folder)
    ns["CLIPS"].clear()
    ns["IN_PLACE"].clear()
    for name, (file, in_place) in names.items():
        ns["CLIPS"][name] = file
        if in_place:
            ns["IN_PLACE"].add(name)
    rig = bpy.data.objects["rig"]
    for b in rig.pose.bones:
        b.matrix_basis.identity()
    return ns["retarget_all"](list(names))


def take(name, src, frames):
    """A new action `name`: its frame i holds what `src` holds at `frames[i - 1]`, a key a frame."""
    old = bpy.data.actions.get(name)
    if old:
        bpy.data.actions.remove(old)
    act = bpy.data.actions[src].copy()
    act.name, act.use_fake_user = name, True
    for fc in curves(act):
        vals = [fc.evaluate(f) for f in frames]
        fc.keyframe_points.clear()
        fc.keyframe_points.add(len(vals))
        fc.keyframe_points.foreach_set("co", [c for i, v in enumerate(vals, 1) for c in (i, v)])
        for kp in fc.keyframe_points:
            kp.interpolation = "LINEAR"
        fc.update()
    return act


def sway(act, src, share):
    """Add to the trunk of `act` what the trunk of `src` does about its own mean, frame for frame: a stance takes a
    capture's breathing and shifting without its posture."""
    theirs = {(fc.data_path, fc.array_index): fc for fc in curves(bpy.data.actions[src])}
    f0, f1 = map(int, bpy.data.actions[src].frame_range)
    for fc in curves(act):
        bone = fc.data_path.split('"')[1] if '"' in fc.data_path else ""
        other = theirs.get((fc.data_path, fc.array_index))
        if bone not in TRUNK or other is None or fc.data_path.endswith("scale"):
            continue
        mean = sum(other.evaluate(f) for f in range(f0, f1 + 1)) / (f1 - f0 + 1)
        for kp in fc.keyframe_points:
            kp.co.y += share * (other.evaluate(f0 + (kp.co.x - 1) % (f1 - f0)) - mean)
        fc.update()


def _grip_values(side, name, roll=0.0):
    """The finger and socket values of a grip; the pavise's are read between its solved rolls."""
    if name == "shaft":
        return {(fc.data_path, fc.array_index): fc.evaluate(1) for fc in curves(bpy.data.actions["GRIP_shaft"])}
    rolls = sorted(int(a.name.rsplit("_", 1)[1]) for a in bpy.data.actions if a.name.startswith("GRIP_bar_"))
    lo = max([r for r in rolls if r <= roll] or [rolls[0]])
    hi = min([r for r in rolls if r >= roll] or [rolls[-1]])
    u = 0.0 if hi == lo else (roll - lo) / (hi - lo)
    a, b = ({(fc.data_path, fc.array_index): fc.evaluate(1) for fc in curves(bpy.data.actions["GRIP_bar_%d" % r])} for r in (lo, hi))
    out = {k: v + (b[k] - v) * u for k, v in a.items()}
    path = 'pose.bones["cc_weapon%s"].rotation_quaternion' % side
    q = Quaternion([a[(path, i)] for i in range(4)]).slerp(Quaternion([b[(path, i)] for i in range(4)]), u)
    for i in range(4):
        out[(path, i)] = q[i]
    return out


def _slid(rig, side, vals, slide):
    """The grip `vals` with the gear moved `slide` metres back through the fist along its own long axis, which the
    socket bone carries."""
    sock = rig.data.bones["cc_weapon" + side]
    q = Quaternion([vals[('pose.bones["cc_weapon%s"].rotation_quaternion' % side, i)] for i in range(4)])
    gear = bpy.data.objects[GEAR[side]]
    seat = (sock.matrix_local.inverted() @ rig.matrix_world.inverted() @ _rest_world(rig, gear)).to_3x3()
    move = q.to_matrix() @ seat @ Vector((0, 0, -slide))
    out = dict(vals)
    for i in range(3):
        out[('pose.bones["cc_weapon%s"].location' % side, i)] += move[i]
    return out


def grip(act, side, name, roll=0.0, slide=0.0):
    """Give `act` a grip from its first frame to its last. `roll`: degrees the pavise hand is turned about the grip
    bar (0 the forearm square to the board, 60 well down along it). `slide`: metres the fist holds the spear nearer
    its point than the spear's origin. Either may be a list, a value a frame: the hand then shifts on the gear
    through the clip."""
    rig = bpy.data.objects["rig"]
    f0, f1 = map(int, act.frame_range)
    moving = isinstance(roll, (list, tuple)) or isinstance(slide, (list, tuple))
    frames = list(range(f0, f1 + 1)) if moving else [f0, f1]
    at = lambda v, f: v[f - f0] if isinstance(v, (list, tuple)) else v
    per = [_slid(rig, side, _grip_values(side, name, at(roll, f)), at(slide, f)) for f in frames]
    bag = next(cb for l in act.layers for s in l.strips for cb in s.channelbags)
    for fc in [fc for fc in bag.fcurves if (fc.data_path, fc.array_index) in per[0]]:
        bag.fcurves.remove(fc)
    for path, i in per[0]:
        fc = bag.fcurves.new(path, index=i, group_name=path.split('"')[1])
        fc.keyframe_points.add(len(frames))
        fc.keyframe_points.foreach_set("co", [c for f, vals in zip(frames, per) for c in (f, vals[(path, i)])])
        for kp in fc.keyframe_points:
            kp.interpolation = "LINEAR"
        fc.update()
    return len(per[0])


def _rest_world(rig, gear):
    """Where the gear is when its socket bone is at rest: the socket's rest matrix and the gear's own offset on it."""
    bone = rig.data.bones[gear.parent_bone]
    return rig.matrix_world @ bone.matrix_local @ Matrix.Translation((0, bone.length, 0)) @ gear.matrix_parent_inverse @ gear.matrix_basis


def _arm(rig, side):
    B = rig.data.bones
    a, f, h = (B[n + side].matrix_local for n in ("c_arm_fk", "c_forearm_fk", "c_hand_fk"))
    s, e, w = a.translation, f.translation, h.translation
    n = (e - s).cross(w - e).normalized()                     # the elbow's hinge, as the rest pose bends it
    return dict(l1=(e - s).length, l2=(w - e).length, na=a.to_3x3().inverted() @ n, nf=f.to_3x3().inverted() @ n,
                nh=h.to_3x3().inverted() @ n)


def _orient(direction, normal, local):
    """The orientation of a bone that points along `direction` with its own `local` vector along `normal`."""
    y = Vector((0, 1, 0))
    local = (local - y * local.dot(y)).normalized()
    normal = (normal - direction * normal.dot(direction)).normalized()
    return Matrix((direction, normal, direction.cross(normal))).transposed() @ Matrix((y, local, y.cross(local)))


def _aim(rig, name, rot, f):
    """Turn control `name` to the armature-space orientation `rot`, where it stands, and key it."""
    p = rig.pose.bones[name]
    m = rot.to_4x4()
    m.translation = p.matrix.translation
    p.matrix = m
    bpy.context.view_layer.update()
    if p.rotation_mode == "QUATERNION":
        p.keyframe_insert("rotation_quaternion", frame=f, group=name)
    else:
        p.rotation_euler = p.matrix_basis.to_euler(p.rotation_mode, _last.get(name, p.rotation_euler))
        _last[name] = p.rotation_euler.copy()
        p.keyframe_insert("rotation_euler", frame=f, group=name)
    bpy.context.view_layer.update()


def _reach(rig, side, target, pole, swing=0.0):
    """The hand, elbow and wrist that hold the gear at the world matrix `target`, and what it costs the wrist:
    (hand matrix, elbow, wrist, metres short, degrees bent, degrees twisted). `swing`: degrees the elbow is swung
    about the line from shoulder to wrist, + out to the side and up."""
    pb, to_rig = rig.pose.bones, rig.matrix_world.inverted()
    sock, hand, gear = pb["cc_weapon" + side], pb["hand" + side], bpy.data.objects[GEAR[side]]
    on_socket = sock.matrix.inverted() @ to_rig @ gear.matrix_world
    H = to_rig @ target @ on_socket.inverted() @ sock.matrix.inverted() @ hand.matrix
    A = _arm(rig, side)
    S = pb["c_arm_fk" + side].head.copy()
    u = H.translation - S
    far = u.length
    u.normalize()
    d = max(min(far, 0.999 * (A["l1"] + A["l2"])), abs(A["l1"] - A["l2"]) + 1e-4)
    ca = (A["l1"] ** 2 + d * d - A["l2"] ** 2) / (2 * A["l1"] * d)
    v = to_rig.to_3x3() @ Vector(pole)
    v = Quaternion(u, math.radians(swing if side == ".l" else -swing)) @ v
    v = (v - u * v.dot(u)).normalized()
    E = S + (u * ca + v * math.sqrt(max(0.0, 1 - ca * ca))) * A["l1"]
    wrist = S + u * d
    fo = (wrist - E).normalized()
    n = (E - S).cross(fo).normalized()
    bend = math.degrees(fo.angle(H.to_3x3() @ Vector((0, 1, 0))))
    hn = H.to_3x3() @ A["nh"]
    hn = (hn - fo * hn.dot(fo)).normalized()
    twist = math.degrees(math.atan2(n.cross(hn).dot(fo), n.dot(hn)))
    return H, E, wrist, far - d, bend, twist


def _swing(rig, side, target, pole, state):
    """The swing of the elbow that costs the wrist least, near the last frame's: an elbow lifted out to the side
    untwists the forearm, and is itself a cost."""
    def cost(sw):
        _H, _E, _w, short, bend, twist = _reach(rig, side, target, pole, sw)
        return bend ** 2 + 0.35 * twist ** 2 + 0.15 * sw ** 2 + 0.4 * (sw - state.get("swing" + side, sw)) ** 2 + 4e4 * short
    best = min(range(-40, 81, 10), key=cost)
    lo, mid, hi = cost(best - 5), cost(best), cost(best + 5)
    curve = lo - 2 * mid + hi
    return best + (max(-5.0, min(5.0, 2.5 * (lo - hi) / curve)) if curve > 1e-6 else 0.0)    # the low point of the curve through the three


def place(rig, side, target, f, pole=None, state=None):
    """Key side `side`'s arm so that its gear stands at the world matrix `target` on frame f. With a `state` the
    elbow may swing (_swing()), and the state carries its swing to the next frame."""
    pb, A = rig.pose.bones, _arm(rig, side)
    pole = pole or ELBOW[side]
    swing = 0.0
    if state is not None:
        swing = state["swing" + side] = _swing(rig, side, target, pole, state)
    H, E, wrist, short, bend, twist = _reach(rig, side, target, pole, swing)
    S = pb["c_arm_fk" + side].head.copy()
    a, fo = (E - S).normalized(), (wrist - E).normalized()
    n = a.cross(fo).normalized()
    _aim(rig, "c_arm_fk" + side, _orient(a, n, A["na"]), f)
    _aim(rig, "c_forearm_fk" + side, _orient(fo, n, A["nf"]), f)
    _aim(rig, "c_hand_fk" + side, H.to_3x3(), f)
    return dict(short=short, bend=bend, twist=twist, swing=swing)


def spear_at(point, direction, turn=0.0):
    """The spear's world matrix with its origin at `point`, its point along `direction`, turned `turn` degrees about its shaft."""
    z = Vector(direction).normalized()
    x = z.cross(Vector((0.37, 0.51, 0.78))).normalized()
    x = Quaternion(z, math.radians(turn)) @ x
    return Matrix.Translation(point) @ Matrix((x, z.cross(x), z)).transposed().to_4x4()


def pavise_at(point, facing, up=(0, 0, 1)):
    """The pavise's world matrix with its grip at `point`, its painted side to `facing`, its top to `up`."""
    y = -Vector(facing).normalized()
    z = Vector(up)
    z = (z - y * z.dot(y)).normalized()
    return Matrix.Translation(point) @ Matrix((y.cross(z), y, z)).transposed().to_4x4()


def place_spear(rig, point, direction, f, pole=None, state=None, swing=False):
    """Key the right arm so the spear's origin is at `point` and its point along `direction`. The shaft is round:
    of all the turns about it the fist takes the one that bends and twists the wrist least, near the last frame's.
    `swing`: the elbow may swing too (_swing()), and the fist then changes its grip no faster than TURN_RATE."""
    state = state if state is not None else {}
    pole = pole or ELBOW[".r"]

    def turned(sw):
        best = None
        for step, around in ((15, range(0, 360, 15)), (3, range(-12, 13, 3))):
            centre = best[1] if best and step == 3 else 0
            for t in around:
                t = (centre + t) % 360
                _H, _E, _w, short, bend, twist = _reach(rig, ".r", spear_at(point, direction, t), pole, sw)
                near = (t - state.get("turn", t) + 180) % 360 - 180
                cost = bend ** 2 + 0.35 * twist ** 2 + 0.6 * near ** 2 + 4e4 * short
                if best is None or cost < best[0]:
                    best = (cost, t)
        return best[1]

    turn = turned(state.get("swing.r", 0.0))
    if swing:
        turn = turned(_swing(rig, ".r", spear_at(point, direction, turn), pole, state))
        if "turn" in state:
            step = (turn - state["turn"] + 180) % 360 - 180
            turn = (state["turn"] + max(-TURN_RATE, min(TURN_RATE, step))) % 360
    state["turn"] = turn
    out = place(rig, ".r", spear_at(point, direction, turn), f, pole, state if swing else None)
    out["turn"] = turn
    return out


def _stand(rig, home, pose, f):
    """Keep both feet on the footprints `home` (legs() of the first frame) under whatever the pelvis does on frame f."""
    reach(rig, pose, {s: home[s][2] for s in SIDES})
    root = rig.pose.bones["c_root_master.x"]
    root.keyframe_insert("location", frame=f, group=root.name)
    return max(set_leg(rig, s, pose, home[s][2], home[s][3], f) for s in SIDES)


def _worst(log, key):
    return round(max(abs(r[key]) for r in log), 1)


def idle(length=76):
    """IDLE, the game's GARRISON: at ease. The spear upright in the right hand, its butt on the ground before the
    right foot; the pavise hanging at the left side, its painted side out. The body is the first frame of the
    capture that starts to walk (a man standing), with the trunk's sway of the pack's quiet idle laid on it."""
    rig, sc = bpy.data.objects["rig"], bpy.context.scene
    act = take("IDLE", "CAP_STAND", [1] * length)
    sway(act, "CAP_IDLE4", 0.5)
    hold = 1.32                                               # metres up the shaft the fist holds it
    grip(act, ".r", "shaft", slide=hold - SPEAR_GRIP)
    grip(act, ".l", "bar", roll=60)
    show(rig, act)
    _last.clear()
    sc.frame_set(1)
    home = legs(rig)
    W, pb = rig.matrix_world, rig.pose.bones
    chest0 = W @ pb["c_spine_02.x"].head
    butt = Vector((-0.30, -0.24, 0.0))
    fist0 = Vector((-0.33, -0.17, hold))
    grip0 = Vector((0.385, 0.00, 0.83))
    state, log = {}, []
    for f in range(1, length + 1):
        sc.frame_set(f)
        miss = _stand(rig, home, legs(rig), f)
        chest = W @ pb["c_spine_02.x"].head - chest0
        up = (fist0 + chest * 0.9 - butt).normalized()        # the shaft stands on its butt and leans with the hand
        r = place_spear(rig, butt + up * SPEAR_GRIP, up, f, state=state)
        l = place(rig, ".l", pavise_at(grip0 + chest * 0.8, (0.94, -0.34, 0.0), (0.05, 0.0, 1.0)), f)
        log.append(dict(miss=miss * 1000, r_short=r["short"] * 1000, r_bend=r["bend"], r_twist=r["twist"],
                        l_short=l["short"] * 1000, l_bend=l["bend"], l_twist=l["twist"], turn=r["turn"]))
    return {k: _worst(log, k) for k in log[0]}


def _track(rig, act, bone):
    """Where a bone's head is in the world on every frame of `act`."""
    sc, out = bpy.context.scene, []
    f0, f1 = map(int, act.frame_range)
    for f in range(f0, f1 + 1):
        sc.frame_set(f)
        out.append(rig.matrix_world @ rig.pose.bones[bone].head)
    return out


def _ride(path, n, f, lag, share):
    """How far a tracked point of a loop of n intervals is from its mean, `lag` frames before frame f: gear that
    rides with the body follows it a little late and a little less, which is what gives it weight."""
    mean = sum(path[:n], Vector()) / n
    t = (f - 1 - lag) % n
    i = int(t)
    return (path[i].lerp(path[(i + 1) % n], t - i) - mean) * share


def _close(act, bones):
    """Make the last key of these bones' curves equal the first, so a loop closes; returns the largest change."""
    worst = 0.0
    for fc in curves(act):
        if '"' in fc.data_path and fc.data_path.split('"')[1] in bones and len(fc.keyframe_points) > 1:
            first, last = fc.keyframe_points[0], fc.keyframe_points[-1]
            worst = max(worst, abs(last.co.y - first.co.y))
            last.co.y = first.co.y
            fc.update()
    return worst


ARMS = tuple(n + s for s in (".l", ".r") for n in ("c_arm_fk", "c_forearm_fk", "c_hand_fk"))


def walk():
    """WALK, the advance on a foe (the march is `ROAD`): the pack's guarded walk under the trunk, made in place.
    The spear levelled at the right hip, its point before him; the pavise upright before the left side on an arm
    reached down and forward, a hand's breadth clear of the knees. Both ride with their shoulder, late and less,
    and the spear's point dips as each step lands."""
    rig, sc = bpy.data.objects["rig"], bpy.context.scene
    act = take("WALK", "CAP_WALK", range(1, 35))
    grip(act, ".r", "shaft")
    grip(act, ".l", "bar", roll=55)
    show(rig, act)
    _last.clear()
    n = 33                                                    # the capture's last frame is its first again
    right, left = _track(rig, act, "c_arm_fk.r"), _track(rig, act, "c_arm_fk.l")
    fist, hold = Vector((-0.29, 0.0, 0.88)), Vector((0.30, -0.43, 0.90))    # the board stands clear of the knees
    state, log = {}, []
    for f in range(1, 35):
        sc.frame_set(f)
        pitch = math.radians(4.0) + 1.2 * _ride(right, n, f, 4.0, 1.0).z
        along = Vector((0.03, -math.cos(pitch), math.sin(pitch)))
        r = place_spear(rig, fist + _ride(right, n, f, 2.0, 0.7), along, f, state=state)
        l = place(rig, ".l", pavise_at(hold + _ride(left, n, f, 1.5, 0.7), (0.2, -0.98, 0.0)), f)
        log.append(dict(r_short=r["short"] * 1000, r_bend=r["bend"], r_twist=r["twist"], turn=r["turn"],
                        l_short=l["short"] * 1000, l_bend=l["bend"], l_twist=l["twist"]))
    out = {k: _worst(log, k) for k in log[0]}
    out["closed"] = round(_close(act, ARMS), 4)
    return out


PAVISE_FOOT = 0.656                       # metres from the pavise's foot to its grip bar
SOCKETS = ("cc_weapon.l", "cc_weapon.r")
# The poses the pack's captures start and end on, and the captures that lead to each from the guard.
WAYS = {"guard": (), "wall": ("CAP_BLOCK",), "brace": ("CAP_CROUCH", "CAP_CR_BLOCK")}
# Where the gear is in a pose. `fist` and `hold` are metres from the chest (the head of c_spine_02.x) to the fist
# on the shaft and to the pavise's grip; `butt` and `foot` are metres over the ground from the point between the
# ankles of the pose `on` to the spear's butt and to the pavise's foot, for gear that stands on the ground (the
# shaft then runs from the butt through the fist, the board from its foot toward `hold`). `aim`: where the point
# goes. `face`: where the painted side looks. `up`: where the board's top goes. `roll`, `slide`: grip().
POSES = {
    "guard": dict(fist=(-0.31, 0.13, -0.30), aim=(0.06, -1.0, 0.10), hold=(0.16, -0.53, -0.25), face=(0.15, -0.99, 0.0), roll=40),
    "wall": dict(fist=(-0.27, 0.16, 0.45), aim=(0.0, -1.0, -0.10), hold=(0.01, -0.58, -0.20), face=(0.0, -1.0, 0.0),
                 roll=35),
    "brace": dict(on="brace", butt=(-0.62, 0.49), fist=(-0.54, -0.14, -0.31), foot=(-0.05, -1.00), hold=(-0.07, -0.86, -0.02),
                  face=(0.0, -1.0, 0.0), roll=10),
    "wide": dict(fist=(-0.56, 0.05, -0.28), aim=(0.25, -1.0, 0.40)),
    "aside": dict(fist=(-0.40, 0.10, -0.30), aim=(-0.12, -1.0, 0.15)),
    "raised": dict(fist=(-0.42, -0.12, 0.32), aim=(0.10, -0.20, 1.0)),
    "high": dict(fist=(-0.42, 0.18, 0.14), aim=(0.02, -1.0, 0.0)),
    "kneel": dict(on="guard", butt=(-0.56, -0.30), fist=(-0.50, -0.25, 0.25), foot=(0.41, -0.22), hold=(0.34, -0.24, 0.0),
                  face=(1.0, 0.0, 0.0), roll=20),
    "turtle": dict(on="wall", butt=(-0.48, -0.17), fist=(-0.44, -0.02, 0.05), hold=(-0.07, -0.16, 0.60), face=(0.0, -0.35, 0.94),
                   up=(0.0, -0.94, -0.35), roll=20),
    "slope": dict(fist=(-0.32, -0.24, -0.02), aim=(0.0, 0.30, 1.0), slide=-0.25, hold=(0.375, -0.06, -0.39),
                  face=(0.94, -0.34, 0.0), up=(0.05, 0.0, 1.0), roll=60),
}
# A clip: the captures its body is, end to end (`parts`); the pose it starts in (`start`); the poses the gear is in
# and the frame each is reached (`keys`; `spear` or `pavise` gives one of the two its own). `sway`: a capture whose
# trunk sway is laid on a held pose, and its share. `blend`: frames over which one capture eases into the next
# (join()). `stand`: the feet stay on the first frame's footprints. `turned`: degrees the trunk is turned to his
# left over the feet, and degrees the gear is turned with it about the upright through the chest. `over`: what is
# laid on the poses, each (frame, value) keys: `thrust` metres the spear goes along its own shaft, `lift` metres it
# rises, `pitch` degrees its point rises; `back` metres the pavise comes toward him, `rise` metres it rises, `tilt`
# degrees its top comes toward him. `fall`: the frame `at` which both hands let go, and where the gear then lies,
# metres over the ground from where the clip started: `spear` the spear's origin and the way its point lies,
# `pavise` the board's foot and the way its top lies (fall()).
CLIPS = {
    "STANDBY": dict(parts=(("CAP_IDLE4", range(1, 77)),), start="guard", keys=((1, "guard"),), loop=True),
    "DEFEND": dict(parts=(("CAP_BLOCK_IDLE", range(1, 43)),), start="wall", keys=((1, "wall"),), loop=True),
    "TURTLE": dict(parts=(("CAP_BLOCK_IDLE", range(1, 43)),), start="wall", keys=((1, "turtle"),), loop=True),
    "BRACE": dict(parts=(("CAP_CR_BLOCK_IDLE", [1] * 73),), start="brace", keys=((1, "brace"),), loop=True,
                  sway=("CAP_CR_IDLE", 0.8), stand=True),
    "BRACE_L": dict(parts=(("CAP_CR_BLOCK_IDLE", [1] * 73),), start="brace", keys=((1, "brace"),), loop=True,
                    sway=("CAP_CR_IDLE", 0.8), stand=True, turned=(20, 30)),
    "BRACE_R": dict(parts=(("CAP_CR_BLOCK_IDLE", [1] * 73),), start="brace", keys=((1, "brace"),), loop=True,
                    sway=("CAP_CR_IDLE", 0.8), stand=True, turned=(-15, -25)),
    "ATTACK": dict(parts=(("CAP_BLOCK", range(1, 19)), ("CAP_BLOCK2", range(1, 17))), start="guard", keys=((1, "guard"),),
                   over=dict(thrust=((1, 0.0), (9, -0.14), (12, -0.12), (18, 0.24), (22, 0.24), (31, 0.0)),
                             pitch=((1, 0.0), (10, 2.0), (18, -9.0), (23, -9.0), (31, 0.0)),
                             back=((1, 0.0), (6, -0.12), (13, -0.12), (18, -0.04), (23, -0.04), (26, -0.12), (30, -0.12), (33, 0.0)),
                             rise=((1, 0.0), (6, 0.06), (30, 0.06), (33, 0.0)))),
    "ATTACK_2": dict(parts=(("CAP_ATTACK4", range(1, 32)),), start="guard", keys=((1, "guard"),),
                     spear=((1, "guard"), (10, "high"), (21, "high"), (30, "guard")),
                     over=dict(thrust=((1, 0.0), (9, 0.0), (12, -0.10), (16, 0.34), (18, 0.34), (23, 0.0)),
                               pitch=((1, 0.0), (12, 0.0), (16, -3.0), (19, -3.0), (24, 0.0)),
                               back=((1, 0.0), (5, -0.08), (11, -0.08), (15, 0.0)),
                               rise=((1, 0.0), (5, 0.10), (11, 0.10), (15, 0.0)))),
    "WALL_HIT": dict(parts=(("CAP_IMPACT", range(1, 23)),), start="wall", keys=((1, "wall"),),
                     over=dict(rise=((1, 0.0), (4, 0.05), (16, 0.0)),
                               tilt=((1, 0.0), (4, 15.0), (8, 6.0), (18, 0.0)),
                               pitch=((1, 0.0), (4, 8.0), (9, 3.0), (18, 0.0)),
                               lift=((1, 0.0), (5, 0.04), (16, 0.0)))),
    "KNEEL": dict(parts=(("CAP_IDLE4", [1] * 8), ("CAP_KNEEL", range(1, 62)), ("CAP_IDLE4", [1] * 26)), start="guard", blend=20,
                  keys=((6, "guard"), (28, "kneel"), (68, "kneel"), (90, "guard")),
                  over=dict(back=((1, 0.0), (12, -0.22), (20, -0.22), (28, 0.0), (68, 0.0), (75, -0.22), (83, -0.22), (90, 0.0)),
                            rise=((1, 0.0), (12, 0.10), (20, 0.10), (28, 0.0), (68, 0.0), (75, 0.10), (83, 0.10), (90, 0.0)))),
    "BLOCK": dict(parts=(("CAP_BLOCK", range(1, 19)), ("CAP_BLOCK_IDLE", [1] * 6), ("CAP_BLOCK2", range(1, 17))), start="guard",
                  keys=((1, "guard"), (14, "wall"), (24, "wall"), (38, "guard")),
                  spear=((1, "guard"), (12, "aside"), (26, "aside"), (38, "guard")),
                  over=dict(back=((1, 0.0), (7, -0.12), (13, 0.0), (26, 0.0), (32, -0.12), (38, 0.0)))),
    "BLOCK_2": dict(parts=(("CAP_BLOCK", range(1, 19)), ("CAP_IMPACT", range(1, 23)), ("CAP_BLOCK2", range(1, 17))), start="guard",
                    keys=((1, "guard"), (14, "wall"), (40, "wall"), (54, "guard")),
                    spear=((1, "guard"), (12, "aside"), (42, "aside"), (54, "guard")),
                    over=dict(back=((1, 0.0), (7, -0.12), (13, 0.0), (42, 0.0), (48, -0.12), (54, 0.0)),
                              rise=((19, 0.0), (22, 0.05), (34, 0.0)), tilt=((19, 0.0), (22, 15.0), (26, 6.0), (36, 0.0)),
                              pitch=((19, 0.0), (22, 8.0), (27, 3.0), (36, 0.0)))),
    "HIT": dict(parts=(("CAP_IMPACT2", range(1, 31)),), start="guard", keys=((1, "guard"),),
                over=dict(lift=((1, 0.0), (5, 0.10), (13, -0.10), (24, -0.03), (30, 0.0)),
                          pitch=((1, 0.0), (5, 10.0), (13, -6.0), (24, 0.0)),
                          rise=((1, 0.0), (5, 0.06), (13, -0.04), (24, -0.02), (30, 0.0)),
                          back=((1, 0.0), (8, 0.0), (14, -0.10), (20, -0.06), (28, 0.0)),
                          tilt=((1, 0.0), (6, 8.0), (14, -5.0), (26, 0.0)))),
    "HIT_2": dict(parts=(("CAP_IMPACT3", range(1, 23)),), start="guard", keys=((1, "guard"),),
                  over=dict(lift=((1, 0.0), (8, 0.08), (18, 0.0)), pitch=((1, 0.0), (7, 14.0), (13, 6.0), (21, 0.0)),
                            rise=((1, 0.0), (8, 0.10), (12, 0.20), (18, 0.05), (22, 0.0)), tilt=((1, 0.0), (5, 10.0), (10, 0.0)),
                            back=((1, 0.0), (6, 0.0), (12, -0.10), (17, -0.05), (22, 0.0)))),
    "DEATH": dict(parts=(("CAP_DEATH", range(1, 71)),), start="guard", keys=((1, "guard"),),
                  fall=dict(at=7, spear=((-0.55, -0.50), (0.2, -1.0)), pavise=((0.18, -0.60), (0.05, -1.0)))),
    "DEATH_2": dict(parts=(("CAP_DEATH2", range(1, 119)),), start="guard", keys=((1, "guard"),),
                    fall=dict(at=12, spear=((-0.95, -0.45), (-0.1, -1.0)), pavise=((0.50, -0.45), (0.87, -0.5)))),
    "CHEER": dict(parts=(("CAP_POWER", range(1, 73)),), start="guard", keys=((1, "guard"),),
                  spear=((1, "guard"), (20, "raised"), (52, "raised"), (70, "guard")),
                  over=dict(lift=((20, 0.0), (25, 0.08), (30, 0.0), (35, 0.08), (40, 0.0), (45, 0.08), (50, 0.0)))),
    # The game's MARCH: a man walking upright, the spear sloped back at his side.
    "ROAD": dict(parts=(("CAP_ROAD", range(1, 37)),), start="guard", keys=((1, "slope"),), loop=True),
    "CROUCH_IN": dict(parts=(("CAP_CROUCH", range(1, 19)), ("CAP_CR_BLOCK", range(1, 16))), start="guard",
                      keys=((1, "guard"), (26, "brace")), spear=((1, "guard"), (14, "wide"), (28, "brace"))),
    "CROUCH_OUT": dict(parts=(("CAP_CROUCHING2", range(1, 14)), ("CAP_CROUCHING", range(1, 17))), start="brace",
                       keys=((4, "brace"), (26, "guard")), spear=((2, "brace"), (11, "wide"), (18, "wide"), (27, "guard"))),
}


def _between(rig):
    """The point on the ground between the two ankles, in the pose shown."""
    W, pb = rig.matrix_world, rig.pose.bones
    p = sum((W @ pb["c_foot_fk" + s].head for s in SIDES), Vector()) / 2
    return Vector((p.x, p.y, 0.0))


def _stood(src, f):
    """Where the man of capture `src` stands on its frame f."""
    rig = bpy.data.objects["rig"]
    show(rig, bpy.data.actions[src])
    bpy.context.scene.frame_set(f)
    return _between(rig)


def anchor(pose):
    """Where a man in `pose` stands: the guard where its capture has him, another pose where the captures that
    lead to it from the guard leave him. Every clip starts on its pose's anchor, so one clip ends where the next
    begins."""
    at = _stood("CAP_IDLE4", 1)
    for src in WAYS[pose]:
        f0, f1 = map(int, bpy.data.actions[src].frame_range)
        at += _stood(src, f1) - _stood(src, f0)
    return at


def join(name, parts, start=None, blend=6):
    """A new action `name` of captures laid end to end; `parts` are (capture, frames). Each part after the first is
    moved over the ground so that its first frame stands where the part before left him, and that frame is dropped:
    it is the pose the part before ended on. Two captures never meet on quite the same pose (the chest a few
    centimetres off), so what is left of the difference is carried into the later part and eased out over `blend`
    frames. `start`: where the first frame stands (anchor()); None leaves the first part where it was captured."""
    rig = bpy.data.objects["rig"]
    old = bpy.data.actions.get(name)
    if old:
        bpy.data.actions.remove(old)
    to_bone = (rig.matrix_world.to_3x3() @ rig.data.bones["c_root_master.x"].matrix_local.to_3x3()).inverted()
    laid, at = [], None
    for k, (src, frames) in enumerate(parts):
        frames = list(frames)
        move = (start - _stood(src, frames[0]) if start is not None else Vector()) if k == 0 else at - _stood(src, frames[0])
        at = _stood(src, frames[-1]) + move
        laid.append((src, frames, to_bone @ move))
    act = bpy.data.actions[parts[0][0]].copy()
    act.name, act.use_fake_user = name, True
    theirs = {src: {(fc.data_path, fc.array_index): fc for fc in curves(bpy.data.actions[src])} for src, _f, _m in laid}
    mine = {(fc.data_path, fc.array_index): fc for fc in curves(act)}
    vals = {}
    for key in mine:
        path, i = key
        root = path == 'pose.bones["c_root_master.x"].location'
        out = []
        for k, (src, frames, move) in enumerate(laid):
            part = [theirs[src][key].evaluate(f) + (move[i] if root else 0.0) for f in frames]
            if k:
                left = out[-1] - part[0]
                if path.endswith("rotation_euler"):
                    left = (left + math.pi) % (2 * math.pi) - math.pi          # the same turn, a whole circle apart
                    part = [v + (out[-1] - part[0] - left) for v in part]
                part = [v + left * (1 - ease(((0, 0.0), (blend, 1.0)), j)) for j, v in enumerate(part)][1:]
            out.extend(part)
        vals[key] = out
    for key, fc in mine.items():
        fc.keyframe_points.clear()
        fc.keyframe_points.add(len(vals[key]))
        fc.keyframe_points.foreach_set("co", [c for j, v in enumerate(vals[key], 1) for c in (j, v)])
        for kp in fc.keyframe_points:
            kp.interpolation = "LINEAR"
        fc.update()
    return act


def settle(act):
    """Set the lowest skin of every frame on the ground: a capture retargeted onto this body hangs over it, and the
    lower the pose the more (4 cm in the guard, 11 in the crouch). The pelvis is moved; returns the most it was."""
    rig, sc = bpy.data.objects["rig"], bpy.context.scene
    body = next(o for o in bpy.data.objects if o.name.endswith("_body"))
    to_bone = (rig.matrix_world.to_3x3() @ rig.data.bones["c_root_master.x"].matrix_local.to_3x3()).inverted()
    show(rig, act)
    f0, f1 = map(int, act.frame_range)
    down = []
    for f in range(f0, f1 + 1):
        sc.frame_set(f)
        ev = body.evaluated_get(bpy.context.evaluated_depsgraph_get())
        down.append(to_bone @ Vector((0, 0, -min((body.matrix_world @ v.co).z for v in ev.to_mesh().vertices))))
        ev.to_mesh_clear()
    for fc in curves(act):
        if fc.data_path == 'pose.bones["c_root_master.x"].location':
            for kp in fc.keyframe_points:
                kp.co.y += down[int(round(kp.co.x)) - f0][fc.array_index]
            fc.update()
    return round(max(d.length for d in down), 4)


def _spear(pose, chest, at):
    """Where `pose` has the spear for a chest at `chest`: its origin, its direction, how far the fist has slid
    toward the point, and where the elbow points. `at`: the anchors."""
    P = POSES[pose]
    fist = chest + Vector(P["fist"])
    pole = Vector(P.get("pole.r", ELBOW[".r"]))
    if "butt" in P:
        butt = at[P["on"]] + Vector(P["butt"]).to_3d()
        along = (fist - butt).normalized()
        return [butt + along * SPEAR_GRIP, along, (fist - butt).length - SPEAR_GRIP, pole]
    along = Vector(P["aim"]).normalized()
    return [fist - along * P.get("slide", 0.0), along, P.get("slide", 0.0), pole]


def _pavise(pose, chest, at):
    """Where `pose` has the pavise: its grip, its facing, its top, the hand's roll, and where the elbow points."""
    P = POSES[pose]
    hold = chest + Vector(P["hold"])
    pole = Vector(P.get("pole.l", ELBOW[".l"]))
    if "foot" in P:
        foot = at[P["on"]] + Vector(P["foot"]).to_3d()
        up = (hold - foot).normalized()
        return [foot + up * PAVISE_FOOT, Vector(P["face"]).normalized(), up, float(P["roll"]), pole]
    return [hold, Vector(P["face"]).normalized(), Vector(P.get("up", (0, 0, 1))).normalized(), float(P["roll"]), pole]


def _mix(a, b, u, turns):
    """Between two answers of _spear() or of _pavise(): points and numbers go straight, the directions (the
    places `turns`) turn."""
    out = []
    for i, (x, y) in enumerate(zip(a, b)):
        if i in turns:
            out.append(x.slerp(y, u) if x.angle(y) > 1e-4 else x.copy())
        else:
            out.append(x.lerp(y, u) if isinstance(x, Vector) else x + (y - x) * u)
    return out


def _span(keys, f):
    """The pose before frame f, the pose after it and the eased share of the way between them."""
    if f <= keys[0][0] or len(keys) == 1:
        return keys[0][1], keys[0][1], 0.0
    if f >= keys[-1][0]:
        return keys[-1][1], keys[-1][1], 0.0
    i = next(i for i in range(len(keys) - 1) if f <= keys[i + 1][0])
    u = (f - keys[i][0]) / (keys[i + 1][0] - keys[i][0])
    return keys[i][1], keys[i + 1][1], u * u * (3 - 2 * u)


def _rests(gear, world, low=0.0):
    """The gear's world matrix `world`, lifted or lowered until its lowest corner is `low` over the ground."""
    return Matrix.Translation((0, 0, low - min((world @ Vector(c)).z for c in gear.bound_box))) @ world


def _let_go(rig, hold, u, f):
    """Key the arms on frame f between the pose `hold` they held the gear in and the capture's, the share `u` of the
    way to the capture."""
    u = u * u * (3 - 2 * u)
    for name, q in hold.items():
        p = rig.pose.bones[name]
        q = q.slerp(p.matrix_basis.to_quaternion(), u)
        if p.rotation_mode == "QUATERNION":
            p.rotation_quaternion = q
            p.keyframe_insert("rotation_quaternion", frame=f, group=name)
        else:
            p.rotation_euler = q.to_euler(p.rotation_mode, _last.get(name, p.rotation_euler))
            _last[name] = p.rotation_euler.copy()
            p.keyframe_insert("rotation_euler", frame=f, group=name)


def fall(rig, spec, home, f1):
    """The gear let go on frame `spec["at"]` and lying on the ground by the end: the socket bones are keyed, a frame
    a key, so that the spear is tossed, drops and lies where `spec["spear"]` has it, and the pavise drops on its foot
    and topples to where `spec["pavise"]` has it. `home`: where the clip started."""
    sc, W, pb = bpy.context.scene, rig.matrix_world, rig.pose.bones
    at = spec["at"]
    sc.frame_set(at)
    gear = {s: bpy.data.objects[GEAR[s]] for s in GEAR}
    was = {s: g.matrix_world.copy() for s, g in gear.items()}
    seat = {s: (W @ pb["cc_weapon" + s].matrix).inverted() @ was[s] for s in GEAR}
    (x, y), (dx, dy) = spec["spear"]
    spear = _rests(gear[".r"], spear_at(home + Vector((x, y, 0)), (dx, dy, 0)))
    (x, y), (dx, dy) = spec["pavise"]
    flat = pavise_at(Vector(), (0, 0, -1), (dx, dy, 0))
    foot_end = home + Vector((x, y, 0))
    foot_was = was[".l"] @ Vector((0, 0, -PAVISE_FOOT))
    low_was = min((was[".l"] @ Vector(c)).z for c in gear[".l"].bound_box)
    z0, z1 = was[".r"].translation.z, spear.translation.z
    flight = (TOSS + math.sqrt(TOSS ** 2 + 2 * GRAVITY * max(0.0, z0 - z1))) / GRAVITY
    last = {}
    for f in range(at + 1, f1 + 1):
        t = f - at
        u = min(1.0, t / flight)
        p = was[".r"].translation.lerp(spear.translation, u)
        p.z = max(z1, z0 + TOSS * t - GRAVITY * t * t / 2) if u < 1 else z1
        m = Matrix.Translation(p) @ was[".r"].to_quaternion().slerp(spear.to_quaternion(), u).to_matrix().to_4x4()
        want = {".r": _rests(gear[".r"], m, max(0.0, min((m @ Vector(c)).z for c in gear[".r"].bound_box)))}
        u = min(1.0, t / TOPPLE)
        turn_to = was[".l"].to_quaternion().slerp(flat.to_quaternion(), u * u).to_matrix()
        foot = foot_was.lerp(foot_end, u * u * (3 - 2 * u))
        m = Matrix.Translation(foot + turn_to @ Vector((0, 0, PAVISE_FOOT))) @ turn_to.to_4x4()
        want[".l"] = _rests(gear[".l"], m, max(0.0, low_was - GRAVITY * t * t / 2))
        sc.frame_set(f)
        for s, m in want.items():
            sock = pb["cc_weapon" + s]
            sock.matrix = W.inverted() @ m @ seat[s].inverted()
            bpy.context.view_layer.update()
            if s in last and sock.rotation_quaternion.dot(last[s]) < 0:
                sock.rotation_quaternion.negate()
            last[s] = sock.rotation_quaternion.copy()
            sock.keyframe_insert("location", frame=f, group=sock.name)
            sock.keyframe_insert("rotation_quaternion", frame=f, group=sock.name)


def clip(name, lag=1.5, rows=None):
    """Build the clip `name` of CLIPS: the body of its captures, both grips, and the arms that hold the gear where
    its poses have it. The gear follows the chest `lag` frames late. Returns the worst the arms had to do; a list
    given as `rows` takes what they did on each frame."""
    C = CLIPS[name]
    rig, sc = bpy.data.objects["rig"], bpy.context.scene
    at = {pose: anchor(pose) for pose in WAYS}
    act = join(name, C["parts"], at[C["start"]], C.get("blend", 6))
    if "sway" in C:
        sway(act, *C["sway"])
    settle(act)
    show(rig, act)
    _last.clear()
    f0, f1 = map(int, act.frame_range)
    W, pb = rig.matrix_world, rig.pose.bones
    if C.get("stand"):
        sc.frame_set(f0)
        home = legs(rig)
        for f in range(f0, f1 + 1):
            sc.frame_set(f)
            _stand(rig, home, legs(rig), f)
    trunk, about = C.get("turned", (0.0, 0.0))
    chest = []
    for f in range(f0, f1 + 1):
        sc.frame_set(f)
        for name in ("c_spine_01.x", "c_spine_02.x") if trunk else ():
            turn(rig, name, Quaternion((0, 0, 1), math.radians(trunk / 2)), f)
        chest.append(W @ pb["c_spine_02.x"].head)
    n, loop, over = f1 - f0, C.get("loop"), C.get("over", {})

    def late(f):
        t = (f - f0 - lag) % n if loop else max(0.0, f - f0 - lag)
        i = int(t)
        return chest[i].lerp(chest[min(i + 1, n)], t - i)

    wanted = []
    for f in range(f0, f1 + 1):
        a, b, u = _span(C.get("spear", C["keys"]), f)
        spear = _mix(_spear(a, late(f), at), _spear(b, late(f), at), u, (1,))
        a, b, u = _span(C.get("pavise", C["keys"]), f)
        pavise = _mix(_pavise(a, late(f), at), _pavise(b, late(f), at), u, (1, 2))
        if about:
            round_chest = Matrix.Translation(late(f)) @ Matrix.Rotation(math.radians(about), 4, "Z") @ Matrix.Translation(-late(f))
            spear[0], pavise[0] = round_chest @ spear[0], round_chest @ pavise[0]
            spear[1], pavise[1], pavise[2] = (round_chest.to_3x3() @ v for v in (spear[1], pavise[1], pavise[2]))
        o = {k: ease(v, f) for k, v in over.items()}
        level = spear[1].cross(Vector((0, 0, 1))).normalized()
        spear[1] = Quaternion(level, math.radians(o.get("pitch", 0.0))) @ spear[1]
        spear[0] = spear[0] + spear[1] * o.get("thrust", 0.0) + Vector((0, 0, o.get("lift", 0.0)))
        across = pavise[2].cross(pavise[1]).normalized()
        pavise[2] = Quaternion(across, math.radians(-o.get("tilt", 0.0))) @ pavise[2]
        pavise[1] = Quaternion(across, math.radians(-o.get("tilt", 0.0))) @ pavise[1]
        pavise[0] = pavise[0] - pavise[1] * o.get("back", 0.0) + Vector((0, 0, o.get("rise", 0.0)))
        wanted.append((spear, pavise))
    grip(act, ".r", "shaft", slide=[w[0][2] for w in wanted])
    grip(act, ".l", "bar", roll=[w[1][3] for w in wanted])
    show(rig, act)
    state, log, hold = {}, [], {}
    held = C["fall"]["at"] if "fall" in C else f1
    for f, (spear, pavise) in zip(range(f0, f1 + 1), wanted):
        sc.frame_set(f)
        if f > held:
            if f <= held + LET_GO:
                _let_go(rig, hold, (f - held) / LET_GO, f)
            continue
        r = place_spear(rig, spear[0], spear[1], f, pole=spear[3], state=state, swing=True)
        l = place(rig, ".l", pavise_at(pavise[0], pavise[1], pavise[2]), f, pole=pavise[4], state=state)
        log.append(dict(r_short=r["short"] * 1000, r_bend=r["bend"], r_twist=r["twist"], r_swing=r["swing"], turn=r["turn"],
                        l_short=l["short"] * 1000, l_bend=l["bend"], l_twist=l["twist"], l_swing=l["swing"]))
        if f == held:
            hold = {n: pb[n].matrix_basis.to_quaternion() for n in ARMS}
    if "fall" in C:
        settle(act)                       # the arms are the capture's again, and a hand may be the lowest of him
        fall(rig, C["fall"], at[C["start"]], f1)
    if rows is not None:
        rows.extend(log)
    out = {k: _worst(log, k) for k in log[0]}
    out["frames"] = f1 - f0 + 1
    if loop:
        out["closed"] = round(_close(act, ARMS + SOCKETS), 4)
    return out


def gates(clips, loops=("IDLE", "WALK", "ROAD", "STANDBY", "DEFEND", "BRACE", "BRACE_L", "BRACE_R", "TURTLE"), stance=None):
    """What a clip must pass, a line a clip: the lowest skin over the ground (min and max over the frames, mm), the
    most a foot slides a frame while it is down (mm), the largest turn any deform bone makes in one frame (degrees,
    with its bone and frame), how far the last frame is from the first (a loop, degrees), and the frames in which
    gear stands in the body or in the other gear (frames, and the most faces in one).

    A clip made in place has no still foot: its soles go back under it. `stance` names, for such a clip, the part
    of the loop each foot is down, `{clip: {".l": (from, to), ".r": (from, to)}}` in shares of the loop, as the
    export's `LOCK` does (`tools/units3d/infantry_arp/game_export.py`). What is measured then is how far each
    frame's step is from the median step (`slide_mm`) and the stride that median makes over the loop (`stride_m`);
    the export sets those soles on the ground and on one speed."""
    stance = stance or {}
    rig, sc = bpy.data.objects["rig"], bpy.context.scene
    body = next(o for o in bpy.data.objects if o.name.endswith("_body"))
    spear, pavise = bpy.data.objects["Weapon"], bpy.data.objects["Shield"]
    deform = [b.name for b in rig.data.bones if b.use_deform]
    skip = {"spear": _held_polys(body, ".r"), "pavise": _held_polys(body, ".l")}
    out = {}
    for clip in clips:
        act = bpy.data.actions[clip]
        show(rig, act)
        f0, f1 = map(int, act.frame_range)
        quats, soles, ankles, low = [], [], [], []
        hits = {"spear_body": [0, 0], "pavise_body": [0, 0], "spear_pavise": [0, 0]}
        for f in range(f0, f1 + 1):
            sc.frame_set(f)
            dg = bpy.context.evaluated_depsgraph_get()
            quats.append([rig.pose.bones[b].matrix.to_quaternion() for b in deform])
            ankles.append([rig.matrix_world @ rig.pose.bones["foot" + s].head for s in SIDES])
            ev = body.evaluated_get(dg)
            me = ev.to_mesh()
            pts = [body.matrix_world @ v.co for v in me.vertices]
            tb = BVHTree.FromPolygons(pts, [tuple(p.vertices) for p in me.polygons])
            ev.to_mesh_clear()
            low.append(min(p.z for p in pts))
            soles.append([min((p.z for p in pts if (p - a).length < 0.25 and p.z < a.z), default=1.0) for a in ankles[-1]])
            ts, tp = _bvh(spear, dg), _bvh(pavise, dg)
            for key, n in (("spear_body", sum(1 for _a, b in ts.overlap(tb) if b not in skip["spear"])),
                           ("pavise_body", sum(1 for _a, b in tp.overlap(tb) if b not in skip["pavise"])),
                           ("spear_pavise", len(ts.overlap(tp)))):
                if n:
                    hits[key][0] += 1
                    hits[key][1] = max(hits[key][1], n)
        jump = (0.0, "", 0)
        for i in range(1, len(quats)):
            for k, b in enumerate(deform):
                d = math.degrees(quats[i][k].rotation_difference(quats[i - 1][k]).angle)
                d = min(d, 360 - d)
                if d > jump[0]:
                    jump = (round(d, 1), b, f0 + i)
        steps, n = [], f1 - f0
        for s, side in enumerate(SIDES):
            for i in range(1, len(soles)):
                if clip in stance:
                    a, b = stance[clip][side]
                    down = all((a <= t <= b) if a <= b else (t >= a or t <= b) for t in ((i - 1) / n, i / n))
                else:
                    down = soles[i][s] < 0.012 and soles[i - 1][s] < 0.012     # within 12 mm of the ground
                if down:
                    steps.append(ankles[i][s] - ankles[i - 1][s])
        median = sorted(d.y for d in steps)[len(steps) // 2] if steps and clip in stance else 0.0
        slide = max(((d.xy - Vector((0, median))).length for d in steps), default=0.0)
        r = dict(frames=f1 - f0 + 1, sole_mm=(round(min(low) * 1000, 1), round(max(low) * 1000, 1)), slide_mm=round(slide * 1000, 1),
                 jump=jump, gear={k: tuple(v) for k, v in hits.items() if v[0]})
        if clip in stance:
            r["stride_m"] = round(median * (f1 - f0), 4)
        if clip in loops:
            seam = max(min(a, 360 - a) for a in (math.degrees(x.rotation_difference(y).angle) for x, y in zip(quats[0], quats[-1])))
            r["seam_deg"] = round(seam, 2)
        out[clip] = r
    return out
