"""The spearman's clips, made on his rigged source from the captures the project has and from hand keys.

In the open Blender, on the clips' source (`README.md` beside this file), with `__file__` set to this file's path:
`exec()` this file, then a call a step: `captures(folder)`, the grips (`grip.py`), then a clip a call
(`idle()`, `walk()`), then `gates(clips)`. Every clip is an action under the name the foot soldiers' contract
gives it (`tools/units3d/infantry_arp/README.md`); the captures stay beside them as `CAP_*`, never shipped.

How a clip is put together:
- **The body** is a capture: the legs, the pelvis and the trunk as the actor moved, a frame a key.
- **The hands** take their fingers and their socket bone from a grip (`GRIP_*`), the same from first frame to last.
- **The arms** are placed: each frame says where the spear and the pavise are in the world, and the upper arm,
  forearm and hand that hold them there are found (two bones and an elbow that keeps its side) and keyed on the FK
  controls. The spear may turn about its own shaft in the fist, so the turn that bends the wrist least is taken.
- **The feet** of a standing clip stay on the footprints of its first frame.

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
CAPTURES = {"CAP_STAND": ("general/Start Walking", False), "CAP_IDLE4": (PACK + "idle (4)", False),
            "CAP_WALK": (PACK + "walk", True)}                           # name: (file, made in place)
GEAR = {".r": "Weapon", ".l": "Shield"}
SPEAR_GRIP = 1.15                         # metres from the butt to the spear's origin
TRUNK = ("c_root_master.x", "c_spine_01.x", "c_spine_02.x", "c_neck.x", "c_head.x", "c_shoulder.l", "c_shoulder.r")
ELBOW = {".r": (-0.45, 0.55, -0.70), ".l": (0.45, 0.55, -0.70)}        # where an elbow points: down, back and out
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


def grip(act, side, name, roll=0.0, slide=0.0):
    """Give `act` a grip from its first frame to its last. `roll`: degrees the pavise hand is turned about the grip
    bar (0 the forearm square to the board, 60 well down along it). `slide`: metres the fist holds the spear nearer
    its point than the spear's origin."""
    rig = bpy.data.objects["rig"]
    vals = _grip_values(side, name, roll)
    f0, f1 = map(int, act.frame_range)
    bag = next(cb for l in act.layers for s in l.strips for cb in s.channelbags)
    for fc in [fc for fc in bag.fcurves if (fc.data_path, fc.array_index) in vals]:
        bag.fcurves.remove(fc)
    if slide:
        # the gear moves back through the fist along its own long axis, which the socket bone carries
        sock = rig.data.bones["cc_weapon" + side]
        q = Quaternion([vals[('pose.bones["cc_weapon%s"].rotation_quaternion' % side, i)] for i in range(4)])
        gear = bpy.data.objects[GEAR[side]]
        seat = (sock.matrix_local.inverted() @ rig.matrix_world.inverted() @ _rest_world(rig, gear)).to_3x3()
        move = q.to_matrix() @ seat @ Vector((0, 0, -slide))
        for i in range(3):
            vals[('pose.bones["cc_weapon%s"].location' % side, i)] += move[i]
    for (path, i), v in vals.items():
        fc = bag.fcurves.new(path, index=i, group_name=path.split('"')[1])
        fc.keyframe_points.insert(f0, v)
        fc.keyframe_points.insert(f1, v)
    return len(vals)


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


def _reach(rig, side, target, pole):
    """The hand, elbow and wrist that hold the gear at the world matrix `target`, and what it costs the wrist:
    (hand matrix, elbow, wrist, metres short, degrees bent, degrees twisted)."""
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


def place(rig, side, target, f, pole=None):
    """Key side `side`'s arm so that its gear stands at the world matrix `target` on frame f."""
    pb, A = rig.pose.bones, _arm(rig, side)
    H, E, wrist, short, bend, twist = _reach(rig, side, target, pole or ELBOW[side])
    S = pb["c_arm_fk" + side].head.copy()
    a, fo = (E - S).normalized(), (wrist - E).normalized()
    n = a.cross(fo).normalized()
    _aim(rig, "c_arm_fk" + side, _orient(a, n, A["na"]), f)
    _aim(rig, "c_forearm_fk" + side, _orient(fo, n, A["nf"]), f)
    _aim(rig, "c_hand_fk" + side, H.to_3x3(), f)
    return dict(short=short, bend=bend, twist=twist)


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


def place_spear(rig, point, direction, f, pole=None, state=None):
    """Key the right arm so the spear's origin is at `point` and its point along `direction`. The shaft is round:
    of all the turns about it the fist takes the one that bends and twists the wrist least, near the last frame's."""
    state = state if state is not None else {}
    best = None
    for step, around in ((15, range(0, 360, 15)), (3, range(-12, 13, 3))):
        centre = best[1] if best and step == 3 else 0
        for t in around:
            t = (centre + t) % 360
            _H, _E, _w, short, bend, twist = _reach(rig, ".r", spear_at(point, direction, t), pole or ELBOW[".r"])
            near = (t - state.get("turn", t) + 180) % 360 - 180
            cost = bend ** 2 + 0.35 * twist ** 2 + 0.6 * near ** 2 + 4e4 * short
            if best is None or cost < best[0]:
                best = (cost, t)
    state["turn"] = best[1]
    out = place(rig, ".r", spear_at(point, direction, best[1]), f, pole)
    out["turn"] = best[1]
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
    """WALK, the game's MARCH: the pack's guarded walk under the trunk, made in place. The spear levelled at the
    right hip, its point before him; the pavise upright before the left side on an arm reached down and forward, a hand's
    breadth clear of the knees. Both ride with their shoulder, late and less, and the spear's point dips as each
    step lands."""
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


def gates(clips, loops=("IDLE", "WALK", "STANDBY", "DEFEND", "BRACE", "BRACE_L", "BRACE_R", "TURTLE"), stance=None):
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
