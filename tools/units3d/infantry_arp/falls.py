"""The foot's fall under a horse, the rise from it, and the kneeling guard, made on the infantry's rigged source.

In the open Blender, on the clips' work file (`README.md` beside this file, "Knocked down and up again"), with
`__file__` set to this file's path: `exec()` this file, then `build(names)` for names of `CLIPS`, then
`report(names)`. Every clip is an action on the rig, 30 frames a second, a key a frame, from frame 1.

How a clip is put together:
- **A pose** is what every control is turned against the one it hangs from, the pelvis's place, and where each ankle
  stands and how its foot lies (`read()`, `write()`). It is read off a frame of an action (a guard's, a capture's), or
  posed by hand (`pose()`): the pelvis, chest and head by the way they face and the way up, a leg by its ankle, its
  foot and the side its knee is on, an arm by the ways of its upper arm and forearm.
- **A clip** is poses on frames, with a smooth way through them that never overshoots a place that is held, so a
  planted foot stands still; the legs are set on their ankles after (two bones, the knee on the side the pose has it).
- **A blow and a landing are not eased** (`HARD`): the way into them keeps its speed and stops there.
- **The hands keep their gear**: fingers and sockets are the guard's from the first frame to the last.

Any source on the infantry's contract takes it (the heavy infantry, the axemen, the militia): the places are the
infantryman's metres, made longer or shorter by the legs of the man (`_size()`).

The figure faces -Y; his left is +X. Metres, degrees. `c_spine_03.x` is never keyed.
"""
import math
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

HERE = Path(__file__).resolve().parent
AXE = {"__file__": str(HERE.parent / "axemen" / "clips.py")}
exec(open(AXE["__file__"]).read(), AXE)                 # _pose, _wrist, held, ARM; hit_clips.py's show, legs, set_leg, SIDES
SPEAR, SIDES, ARM = AXE["SPEAR"], AXE["SIDES"], AXE["ARM"]
show, legs, set_leg = AXE["show"], AXE["legs"], AXE["set_leg"]

ROOT = "c_root_master.x"
# each control and the one its turn is counted from, from the pelvis out
CHAIN = [("c_spine_01.x", ROOT), ("c_spine_02.x", "c_spine_01.x"), ("c_neck.x", "c_spine_02.x"), ("c_head.x", "c_neck.x")]
for _s in SIDES:
    CHAIN += [("c_shoulder" + _s, "c_spine_02.x"), ("c_arm_fk" + _s, "c_spine_02.x"), ("c_forearm_fk" + _s, "c_arm_fk" + _s),
              ("c_hand_fk" + _s, "c_forearm_fk" + _s), ("c_thigh_fk" + _s, ROOT), ("c_leg_fk" + _s, "c_thigh_fk" + _s)]
KEYED = [ROOT] + [b for b, _p in CHAIN] + [n + s for s in SIDES for n in ("c_foot_fk", "c_toes_fk")]
UP, FRONT = Vector((0, 0, 1)), Vector((0, -1, 0))


LEG = 0.810                                             # the infantryman's thigh and shin, metres


def _rig():
    return bpy.data.objects["rig"]


def _body():
    """The skinned body of the source that is open."""
    return next(o for o in bpy.data.objects if o.name.endswith("_body") and any(m.type == "ARMATURE" for m in o.modifiers))


def _size():
    """How long this man's legs are against the infantryman's: the places of a pose are the infantryman's metres."""
    B, W = _rig().data.bones, _rig().matrix_world
    h, k, a = (W @ B[n + ".l"].head_local for n in ("c_thigh_fk", "c_leg_fk", "c_foot_fk"))
    return ((k - h).length + (a - k).length) / LEG


def _q(rig, name):
    return (rig.matrix_world @ rig.pose.bones[name].matrix).to_quaternion()


def _rest(rig, name):
    return (rig.matrix_world @ rig.data.bones[name].matrix_local).to_quaternion()


def read(rig=None):
    """The pose shown."""
    rig = rig or _rig()
    W, pb = rig.matrix_world, rig.pose.bones
    size = _size()
    out = {"at": W @ pb[ROOT].head / size, ROOT: _q(rig, ROOT)}
    for b, p in CHAIN:
        out[b] = _q(rig, p).inverted() @ _q(rig, b)
    for s in SIDES:
        out["ankle" + s] = W @ pb["c_foot_fk" + s].head / size
        out["c_foot_fk" + s] = _q(rig, "c_foot_fk" + s)
        out["c_toes_fk" + s] = out["c_foot_fk" + s].inverted() @ _q(rig, "c_toes_fk" + s)
    return out


def still(clip, f=1):
    """The pose of `clip` on frame f."""
    show(_rig(), bpy.data.actions[clip])
    bpy.context.scene.frame_set(int(f))
    return read()


def _turned(rig, name, q):
    """Turn control `name` where it stands to the world orientation q, not keyed."""
    p = rig.pose.bones[name]
    m = (rig.matrix_world.to_quaternion().inverted() @ q).to_matrix().to_4x4()
    m.translation = p.matrix.translation
    p.matrix = m
    bpy.context.view_layer.update()


def write(rig, P, f=None):
    """Put the rig in the pose P, the legs on their ankles; keyed on frame f if given. Returns the ankles' miss, m."""
    W, pb, size = rig.matrix_world, rig.pose.bones, _size()
    _turned(rig, ROOT, P[ROOT])
    m = pb[ROOT].matrix.copy()
    m.translation = W.inverted() @ (P["at"] * size)
    pb[ROOT].matrix = m
    bpy.context.view_layer.update()
    world = {ROOT: P[ROOT]}
    for b, p in CHAIN:
        world[b] = world[p] @ P[b]
        _turned(rig, b, world[b])
    worst, now = 0.0, legs(rig)
    for s in SIDES:
        # set_leg() keys as it goes; the keys below are the ones that stay
        worst = max(worst, set_leg(rig, s, now, P["ankle" + s] * size, P["c_foot_fk" + s].to_matrix(), f or 1))
        _turned(rig, "c_toes_fk" + s, P["c_foot_fk" + s] @ P["c_toes_fk" + s])
    if f is not None:
        for name in KEYED:
            b = pb[name]
            b.rotation_euler = b.matrix_basis.to_euler(b.rotation_mode, _near.get(name, b.rotation_euler))
            _near[name] = b.rotation_euler.copy()
            b.keyframe_insert("rotation_euler", frame=f, group=name)
        pb[ROOT].keyframe_insert("location", frame=f, group=ROOT)
    return worst


_hands = []                                             # a clip whose hands shift on the gear: (pose bone, property, index) -> value, a frame
_near = {}                                              # the angles each control was last keyed with


def facing(front, up):
    """What turns a figure that stands facing the front so that his up is `up` and his front as near `front` as that leaves."""
    up = Vector(up).normalized()
    front = Vector(front)
    front = (front - up * front.dot(up)).normalized()
    return Matrix((up.cross(front), -front, up)).transposed().to_quaternion()


def _scratch():
    act = bpy.data.actions.get("_POSE") or AXE["held"]("_POSE", "STANDBY", [1])
    show(_rig(), act)
    bpy.context.scene.frame_set(1)


def hands(clip, end, n):
    """How the hands shift on the gear through a clip of `n` frames that starts or ends in the guard `end`: a list for
    _hands, or nothing. An arm whose guards have grips of their own says it (the spearman's)."""
    return []


def _shift(k):
    """The hands on the gear as they are on the clip's frame `k` (from 0), in the pose shown."""
    if _hands:
        for (bone, prop, i), v in _hands[k].items():
            getattr(_rig().pose.bones[bone], prop)[i] = v


def _key_hands(act):
    """What _hands says, keyed into the clip."""
    if _hands:
        at = {(fc.data_path, fc.array_index): fc for fc in SPEAR["curves"](act)}
        for bone, prop, i in _hands[0]:
            fc = at['pose.bones["%s"].%s' % (bone, prop), i]
            for kp, now in zip(fc.keyframe_points, _hands):
                kp.co.y = now[bone, prop, i]
            fc.update()


def pose(at, pelvis, chest, head, legs, arms, shrug=None):
    """A pose by hand. `at`: where the pelvis control is. `pelvis`, `chest`, `head`: (the way it faces, the way up).
    `legs`: side -> (ankle, the toes' way, the sole's back way (up on flat ground), the knee's side, degrees the toes
    bend up). `arms`: side -> (the upper arm's way, the forearm's, the hand's turn from neutral, its bend). `shrug`:
    side -> a turn of the collarbone against the chest (axis, degrees)."""
    rig = _rig()
    _scratch()
    base = read()
    R = {n: _rest(rig, n) for n in KEYED}
    O = {ROOT: facing(*pelvis), "c_spine_02.x": facing(*chest), "c_head.x": facing(*head)}
    O["c_spine_01.x"] = O[ROOT].slerp(O["c_spine_02.x"], 0.5)
    O["c_neck.x"] = O["c_spine_02.x"].slerp(O["c_head.x"], 0.5)
    P = dict(base)
    P["at"] = Vector(at)
    world = {n: o @ R[n] for n, o in O.items()}
    P[ROOT] = world[ROOT]
    for s in SIDES:
        n = "c_shoulder" + s
        more = Quaternion(*((shrug or {}).get(s, ((0, 0, 1), 0.0))[0:1]), math.radians((shrug or {}).get(s, (0, 0.0))[1]))
        world[n] = O["c_spine_02.x"] @ more @ R[n]
        for b in ("c_arm_fk", "c_forearm_fk", "c_hand_fk"):
            world[b + s] = O["c_spine_02.x"] @ R[b + s]
        ankle, toes, back, knee_side, curl = legs[s]
        P["ankle" + s] = Vector(ankle)
        foot = facing(toes, back)
        P["c_foot_fk" + s] = foot @ R["c_foot_fk" + s]
        P["c_toes_fk" + s] = R["c_foot_fk" + s].inverted() @ Quaternion((1, 0, 0), math.radians(-curl)) @ R["c_toes_fk" + s]
        # the leg from its hinge: the rest pose's own bend carried onto the plane the knee's side gives
        B = rig.data.bones
        h, k, a, o = (rig.matrix_world @ B[n].head_local / _size() for n in ("c_thigh_fk" + s, "c_leg_fk" + s, "c_foot_fk" + s, ROOT))
        l1, l2 = (k - h).length, (a - k).length
        H = Vector(at) + O[ROOT] @ (h - o)
        line = P["ankle" + s] - H
        d = min(line.length, l1 + l2 - 0.002)
        u = line.normalized()
        side = Vector(knee_side)
        side = (side - u * side.dot(u)).normalized()
        x = (l1 * l1 - l2 * l2 + d * d) / (2 * d)
        K = H + u * x + side * math.sqrt(max(l1 * l1 - x * x, 0.0))
        P["ankle" + s] = A = H + u * d
        hinge = side.cross(u).normalized()              # the figure's left when he stands with the knee before him
        for n, way, was in (("c_thigh_fk", K - H, k - h), ("c_leg_fk", A - K, a - k)):
            y, w = way.normalized(), was.normalized()
            left = Vector((1, 0, 0))
            left = (left - w * left.dot(w)).normalized()
            hy = (hinge - y * hinge.dot(y)).normalized()
            turn_to = Matrix((y, hy, y.cross(hy))).transposed() @ Matrix((w, left, w.cross(left)))
            world[n + s] = turn_to.to_quaternion() @ R[n + s]
    for b, p in CHAIN:
        P[b] = world[p].inverted() @ world[b]
    write(rig, P)
    SPEAR["_last"].clear()
    for s in SIDES:
        up, fore, twist, bend = arms[s]
        AXE["_pose"](rig, s, 1, Vector(up).normalized(), Vector(fore).normalized(), twist, bend)
    out = read()
    for s in SIDES:
        out["ankle" + s], out["c_foot_fk" + s] = P["ankle" + s], P["c_foot_fk" + s]
    return out


def moved(P, by=(0, 0, 0), yaw=0.0, about=(0, 0, 0)):
    """The pose P carried over the ground: turned `yaw` degrees about the upright through `about`, then moved `by`."""
    q, c, by = Quaternion((0, 0, 1), math.radians(yaw)), Vector(about), Vector(by)
    out = dict(P)
    for k, v in P.items():
        if k == "at" or k.startswith("ankle"):
            out[k] = c + q @ (v - c) + by
        elif k == ROOT or k.startswith("c_foot_fk"):
            out[k] = q @ v
    return out


def mix(A, B, u, only=None):
    """Between two poses, the share u of the way; `only`: the keys of the pose that go, the others stay A's."""
    out = {}
    for k, a in A.items():
        if only is not None and k not in only:
            out[k] = a
        else:
            out[k] = a.lerp(B[k], u) if isinstance(a, Vector) else a.slerp(B[k], u)
    return out


def _slopes(ts, vs, hard):
    """Slopes at the keys: none at a place that is held or turned back from, none at either end; at a hard key the
    slope in is the way's own and the slope out starts again."""
    n = len(ts)
    d = [(vs[i + 1] - vs[i]) / (ts[i + 1] - ts[i]) for i in range(n - 1)]
    into, out = [0.0] * n, [0.0] * n
    for i in range(1, n - 1):
        a, b = d[i - 1], d[i]
        m = 0.0 if a * b <= 0 else 2 * a * b / (a + b)
        into[i], out[i] = m, m
    for i in range(n):
        if ts[i] in hard:
            if i > 0:
                into[i] = d[i - 1]
            if i < n - 1:
                out[i] = d[i] if ts[i] in hard and hard[ts[i]] == "go" else out[i] if i else d[i]
    return into, out


def _through(keys, hard):
    """The poses of every frame from the first key to the last. `keys`: (frame, pose)."""
    ts = [k[0] for k in keys]
    frames = range(ts[0], ts[-1] + 1)
    out = [dict() for _ in frames]
    for name, v0 in keys[0][1].items():
        vals, last = [], None
        for _f, P in keys:
            v = P[name].copy()
            if last is not None and isinstance(v, Quaternion) and v.dot(last) < 0:
                v.negate()
            vals.append(v)
            last = v
        parts = []
        for c in range(len(v0)):
            vs = [v[c] for v in vals]
            into, away = _slopes(ts, vs, hard)
            row, i = [], 0
            for f in frames:
                while i < len(ts) - 2 and f > ts[i + 1]:
                    i += 1
                h = ts[i + 1] - ts[i]
                u = (f - ts[i]) / h
                row.append((1 + 2 * u) * (1 - u) ** 2 * vs[i] + u * (1 - u) ** 2 * h * away[i]
                           + u * u * (3 - 2 * u) * vs[i + 1] + u * u * (u - 1) * h * into[i + 1])
            parts.append(row)
        for j in range(len(out)):
            v = [p[j] for p in parts]
            out[j][name] = Vector(v) if isinstance(v0, Vector) else Quaternion(v).normalized()
    return out


GEAR = {".l": "Shield", ".r": "Weapon"}                 # what each hand holds; "" for an empty one
PARTS = ("trunk", "foot.l", "foot.r", "arm.l", "arm.r")
CLOTH = 9                                              # a cloth on bones of its own: baked after, on the clip as it is then


def _parts():
    """Which of PARTS each vertex of the body goes with: the one of its heaviest bone."""
    body = _body()
    bones = _rig().data.bones                           # a body may carry groups that are no bones (the militia's parts)
    names = {g.index: g.name for g in body.vertex_groups if g.name in bones}
    out = np.zeros(len(body.data.vertices), np.int8)
    for v in body.data.vertices:
        n = names[max((g for g in v.groups if g.group in names), key=lambda g: g.weight).group]
        side = n[-2:]
        if n.startswith("skirt"):
            out[v.index] = CLOTH
        elif n.startswith(("foot", "toes")):
            out[v.index] = PARTS.index("foot" + side)
        elif side in SIDES and n.startswith(("forearm", "hand", "thumb", "index", "middle", "ring", "pinky", "c_thumb", "c_index", "c_middle", "c_ring", "c_pinky")):
            out[v.index] = PARTS.index("arm" + side)
    return out


def _points(ob):
    ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
    me = ev.to_mesh()
    co = np.empty(len(me.vertices) * 3, np.float32)
    me.vertices.foreach_get("co", co)
    M = np.array(ev.matrix_world)
    ev.to_mesh_clear()
    return co.reshape(-1, 3) @ M[:3, :3].T + M[:3, 3]


_SKIN = {}                                              # the open source's body as arrays, and its gear's


def _skin():
    """The body's vertices, their bones and weights, and each piece of gear's vertices."""
    body, rig = _body(), _rig()
    key = (bpy.data.filepath, body.name, len(body.data.vertices))
    if _SKIN.get("key") != key:
        bones = [b.name for b in rig.data.bones if b.use_deform and b.name in body.vertex_groups]
        at = {body.vertex_groups[n].index: i for i, n in enumerate(bones)}
        co = np.array([(*v.co, 1.0) for v in body.data.vertices]) @ np.array(rig.matrix_world.inverted() @ body.matrix_world).T
        w = np.zeros((len(co), len(bones)))
        for v in body.data.vertices:
            for g in v.groups:
                if g.group in at:
                    w[v.index, at[g.group]] = g.weight
        w /= np.maximum(w.sum(1, keepdims=True), 1e-9)
        inv = [np.array(rig.data.bones[n].matrix_local.inverted()) for n in bones]
        gear = {n: np.array([(*v.co, 1.0) for v in bpy.data.objects[n].data.vertices]) for n in GEAR.values() if n in bpy.data.objects}
        _SKIN.update(key=key, bones=bones, co=co, w=w, inv=inv, gear=gear)
    return _SKIN


def _drawn():
    """The body's points as the game blends them, and each piece of gear's, in the pose shown."""
    K, rig = _skin(), _rig()
    pts = np.zeros((len(K["co"]), 3))
    for i, n in enumerate(K["bones"]):
        M = np.array(rig.matrix_world @ rig.pose.bones[n].matrix) @ K["inv"][i]
        pts += K["w"][:, i:i + 1] * (K["co"] @ M[:3].T)
    return pts, {n: co @ np.array(bpy.data.objects[n].matrix_world)[:3].T for n, co in K["gear"].items()}


def through(side):
    """How many faces of the body the gear of `side` stands in, in the pose shown; the holding hand's are not counted,
    nor a cloth's that is draped afterwards."""
    K, body, name = _skin(), _body(), GEAR[side]
    if name not in K["gear"]:
        return 0
    if "faces" not in K:
        kind = _parts()
        K["faces"] = [tuple(p.vertices) for p in body.data.polygons]
        K["corners"] = np.array([(f + f)[:4] for f in K["faces"]])
        K["cloth"] = {i for i, f in enumerate(K["faces"]) if any(kind[v] == CLOTH for v in f)}
        K["held"] = {s: set(SPEAR["_held_polys"](body, s)) | K["cloth"] for s in SIDES}
        K["gear_faces"] = {n: [tuple(p.vertices) for p in bpy.data.objects[n].data.polygons] for n in K["gear"]}
    pts, gear = _drawn()
    lo, hi = gear[name].min(0), gear[name].max(0)           # only the faces about the gear can touch it
    c = pts[K["corners"]]
    near = [int(i) for i in np.flatnonzero(((c.max(1) >= lo) & (c.min(1) <= hi)).all(1)) if int(i) not in K["held"][side]]
    if not near:
        return 0
    at = {int(v): i for i, v in enumerate(np.unique([v for i in near for v in K["faces"][i]]))}
    tree = SPEAR["BVHTree"].FromPolygons([tuple(pts[v]) for v in at], [tuple(at[v] for v in K["faces"][i]) for i in near])
    own = SPEAR["BVHTree"].FromPolygons([tuple(v) for v in gear[name]], K["gear_faces"][name])
    return len({b for _a, b in own.overlap(tree)})


def lowest(kind=None):
    """Of the pose shown, each part's lowest point over the ground (an arm with the gear in its hand), the skin blended
    linearly as the game blends it."""
    kind = _parts() if kind is None else kind
    (pts, gear), out = _drawn(), {}
    for i, part in enumerate(PARTS):
        own = pts[kind == i]
        if part.startswith("arm"):
            own = np.vstack([own] + [gear[n] for n in (GEAR[part[-2:]],) if n in gear])
        out[part] = Vector(own[own[:, 2].argmin()])
    return out


def _raised(P, part, by, low=None):
    """The pose P with `part` raised `by` metres: the pelvis, an ankle, or an arm swung up at the shoulder."""
    out = dict(P)
    if part == "trunk":
        out["at"] = P["at"] + Vector((0, 0, by / _size()))
    elif part.startswith("foot"):
        out["ankle" + part[-2:]] = P["ankle" + part[-2:]] + Vector((0, 0, by / _size()))
    else:
        rig, side = _rig(), part[-2:]
        S = rig.matrix_world @ rig.pose.bones["c_arm_fk" + side].head
        way = low - S
        flat = Vector((way.x, way.y, 0))
        angle = min(by / max(flat.length, 0.12), 0.5)
        chest = P[ROOT] @ P["c_spine_01.x"] @ P["c_spine_02.x"]
        up = Quaternion(flat.normalized().cross(UP), angle)
        out["c_arm_fk" + side] = chest.inverted() @ up @ chest @ P["c_arm_fk" + side]
    return out


def grounded(P, rest=(), deep=0.004, rounds=5):
    """The pose P with nothing of him or his gear deeper in the ground than `deep`; the parts of `rest` are also
    lowered onto it."""
    rig, kind = _rig(), _parts()
    _scratch()
    for _ in range(rounds):
        for part in PARTS:
            write(rig, P)
            low = lowest(kind)[part]
            if low.z < -deep or (part in rest and low.z > 0.002):
                P = _raised(P, part, -low.z, low)
    return P


# the ways an arm is tried swung at the shoulder to take its gear off the body: the least first
ASIDE = [(ax, d) for d in (4, 8, 12, 17, 23, 30) for ax in ("out", "up", "front", "back", "down")]


def _aside(P, side, way, degrees):
    """The pose P with the arm of `side` swung `degrees` at the shoulder toward `way`, as the chest has it."""
    if not degrees:
        return P
    out, sign = dict(P), 1 if side == ".l" else -1
    chest = P[ROOT] @ P["c_spine_01.x"] @ P["c_spine_02.x"] @ _rest(_rig(), "c_spine_02.x").inverted()
    to = {"out": Vector((sign, 0, 0)), "up": Vector((0, 0, 1)), "front": Vector((0, -1, 0)), "back": Vector((0, 1, 0)), "down": Vector((0, 0, -1))}[way]
    rig = _rig()
    S, H = (rig.matrix_world @ rig.pose.bones[b].head for b in (ARM[side][0], ARM[side][2]))
    axis = (H - S).cross(chest @ to)
    if axis.length < 1e-4:
        return P
    q, was = Quaternion(axis.normalized(), math.radians(degrees)), P[ROOT] @ P["c_spine_01.x"] @ P["c_spine_02.x"]
    out["c_arm_fk" + side] = was.inverted() @ q @ was @ P["c_arm_fk" + side]
    return out


def cleared(P, sides=SIDES, enough=3):
    """The pose P with each arm swung aside, as little as will do, until its gear stands in no more than `enough` faces."""
    rig = _rig()
    _scratch()
    for side in sides:
        write(rig, P)
        best = (through(side), P)
        if best[0] > enough:
            for way, d in ASIDE:
                write(rig, P)
                Q = _aside(P, side, way, d)
                write(rig, Q)
                n = through(side)
                if n < best[0]:
                    best = (n, Q)
                if n <= enough:
                    break
        P = best[1]
    return P


def _part(poses, enough=3, lead=5):
    """Every run of frames in which gear stands in the body: the arm swung aside by the one least turn that clears the
    whole run, eased in and out over `lead` frames before and after it. The first and last frames are not touched."""
    rig = _rig()
    _scratch()
    for side in SIDES:
        hit = []
        for i, P in enumerate(poses):
            _shift(i)
            write(rig, P)
            hit.append(through(side))
        runs, i = [], 0
        while i < len(hit):
            if hit[i] > enough:
                j = i
                while j + 1 < len(hit) and max(hit[j + 1:j + 3]) > enough:
                    j += 1
                runs.append((i, j))
                i = j
            i += 1
        for a, b in runs:
            best = (sum(hit[a:b + 1]), None)
            for way, d in ASIDE:
                n = 0
                for k in range(a, b + 1):
                    _shift(k)
                    write(rig, poses[k])
                    write(rig, _aside(poses[k], side, way, d))
                    n += through(side)
                    if n >= best[0]:
                        break
                if n < best[0]:
                    best = (n, (way, d))
                if n <= enough:
                    break
            if best[1]:
                way, d = best[1]
                for k in range(max(1, a - lead), min(len(poses) - 1, b + lead + 1)):
                    out = max(a - k, k - b, 0)
                    u = 1 - out / (lead + 1)
                    u = u * u * (3 - 2 * u) * min(1.0, k / 2, (len(poses) - 1 - k) / 2)
                    write(rig, poses[k])
                    poses[k] = _aside(poses[k], side, way, d * u)


def _spread(need, wide=4):
    """`need` of every frame, widened over its neighbours and rounded, never less than itself and nothing at either end."""
    n = len(need)
    top = [max(need[max(0, i - wide // 2):i + wide // 2 + 1]) for i in range(n)]
    out = []
    for i in range(n):
        w = [(math.exp(-(j / (wide * 0.6)) ** 2), top[min(max(i + j, 0), n - 1)]) for j in range(-wide, wide + 1)]
        out.append(max(need[i], sum(a * b for a, b in w) / sum(a for a, _b in w)) * min(1.0, i / 2, (n - 1 - i) / 2))
    return out


def _clear(poses, deep=0.004, rounds=4):
    """Every frame of a clip kept out of the ground, the correction spread over the frames beside it."""
    rig, kind = _rig(), _parts()
    for _ in range(rounds):
        found = []
        _scratch()
        for i, P in enumerate(poses):
            _shift(i)
            write(rig, P)
            found.append(lowest(kind))
        worst = 0.0
        for part in PARTS:
            need = [max(0.0, -low[part].z - deep) for low in found]
            worst = max([worst] + need[1:-1])
            if max(need) > 0:
                by = _spread(need)
                for i, P in enumerate(poses):
                    if by[i] > 0:
                        _shift(i)
                        write(rig, P)
                        poses[i] = _raised(P, part, by[i], found[i][part])
        if worst < 0.002:
            break


def bake(name, keys, base="STANDBY", hard=None, pins=(), clear=False):
    """The action `name` through the poses `keys` ((frame, pose), from frame 1); `base`: the guard whose fingers,
    sockets and helpers it holds. Returns the most an ankle misses its place, mm."""
    rig = _rig()
    n = keys[-1][0]
    act = AXE["held"](name, base, [1] * n)
    show(rig, act)
    _near.clear()
    worst = 0.0
    poses = _through(keys, hard or {})
    _pinned(poses, pins)
    if clear:
        _clear(poses)
        _part(poses)
        _clear(poses, rounds=2)
        act = bpy.data.actions[name]
        _key_hands(act)
        show(rig, act)
        _near.clear()
    for f, P in enumerate(poses, 1):
        bpy.context.scene.frame_set(f)
        worst = max(worst, write(rig, P, f))
    return round(worst * 1000, 2)


def hold(P, side, gear, centre=None, face=None, along=None, twist=(-60, 60), bend=20.0, tries=30000, near=None, seed=3, low=None, up=None):
    """The arm of `side` in the pose P (keeping its trunk) that holds its gear so: its origin at `centre`, its face
    (the shield's front) along `face`, its length (the sword's point) along `along`; any may be left out. The hand
    turns no further from neutral than `twist` and bends off the forearm no more than `bend`; `near`: (upper arm, forearm)
    ways the arm should keep to; `up`: the way the top of a board goes; `low`: the gear's middle stays this high at least. Returns (upper, fore, twist, bend)
    for pose() and how far off it is (metres, degrees)."""
    import random
    rnd = random.Random(seed)
    rig = _rig()
    _scratch()
    write(rig, P)
    pb = rig.pose.bones
    W = rig.matrix_world
    hand = W @ pb["c_hand_fk" + side].matrix
    seat = hand.inverted() @ bpy.data.objects[gear].matrix_world if gear else Matrix()      # an empty hand is its own gear
    S, E, H = (W @ pb[b].head for b in ARM[side])
    l1, l2 = (E - S).length, (H - E).length
    sign = 1 if side == ".l" else -1
    chest = _q(rig, "c_spine_02.x") @ _rest(rig, "c_spine_02.x").inverted()
    middle = Vector(centre) * _size() if centre is not None else None

    def unit(v, wide):
        return (v + Vector([rnd.gauss(0, wide) for _ in range(3)])).normalized()

    def cost(a, fo, t, b):
        n = a.cross(fo)
        if n.length < 0.17 or a.angle(fo) > math.radians(140):
            return 1e9, None
        n.normalize()
        across = Quaternion(fo, math.radians(t) * sign) @ (n * sign)
        little = fo.cross(across) * sign
        y = (fo + across * math.tan(math.radians(b[0])) + little * math.tan(math.radians(b[1]))).normalized()
        back = -(across - fo * (y.dot(across) / y.dot(fo))).normalized()
        M = Matrix((y.cross(back), y, back)).transposed().to_4x4()
        M.translation = S + a * l1 + fo * l2
        G = M @ seat
        off = [0.0, 0.0, 0.0]
        if centre is not None:
            off[0] = (G.translation - middle).length
        if face is not None:
            off[1] = math.degrees((G.to_3x3() @ FACE).angle(Vector(face)))
        if along is not None:
            off[2] = math.degrees((G.to_3x3() @ POINT).angle(Vector(along)))
        if up is not None:
            off[2] = max(off[2], math.degrees((G.to_3x3() @ TOP).angle(Vector(up))))
        c = (off[0] * 100) ** 2 / 9 + off[1] ** 2 / 36 + off[2] ** 2 / 36 + (t / 45) ** 2 + (b[0] / 12) ** 2 + (b[1] / 12) ** 2
        own = chest.inverted() @ a                      # an elbow goes back 50 degrees and across the chest not far
        c += 40 * max(0.0, own.y - 0.75) + 40 * max(0.0, -sign * own.x - 0.25) + 30 * max(0.0, own.z - 0.5)
        if near:
            c += 6 * (a - Vector(near[0]).normalized()).length_squared + 6 * (fo - Vector(near[1]).normalized()).length_squared
        if low is not None:
            c += 1e4 * max(0.0, low - G.translation.z)
        return c, off

    best = None
    start = near or ((0.2 * sign, -0.4, -0.8), (0, -1, 0))
    x = (Vector(start[0]).normalized(), Vector(start[1]).normalized(), 0.0, (0.0, 0.0))
    for i in range(tries):
        wide = 1.0 if i < tries // 4 else 0.35 * (1 - i / tries) + 0.01
        src = x if best is None or i < tries // 4 else best[1]
        t = max(twist[0], min(twist[1], src[2] + rnd.gauss(0, 60 * wide)))
        b = tuple(max(-bend, min(bend, v + rnd.gauss(0, 20 * wide))) for v in src[3])
        y = (unit(src[0], wide), unit(src[1], wide), t, b)
        c, off = cost(*y)
        if off and (best is None or c < best[0]):
            best = (c, y, off)
    return best[1], [round(v, 3) for v in best[2]]


# the shield's front, the sword's point and the top of a board that has one, in their own frames
FACE, POINT, TOP = Vector((0, 0, 1)), Vector((0, 1, 0)), Vector((0, 0, 1))


def arm(P, side, how):
    """The pose P with the arm of `side` as hold() gives it."""
    rig = _rig()
    _scratch()
    write(rig, P)
    SPEAR["_last"].clear()
    AXE["_pose"](rig, side, 1, Vector(how[0]).normalized(), Vector(how[1]).normalized(), how[2], how[3])
    got, out = read(), dict(P)
    for b in ARM[side]:
        out[b] = got[b]
    return out


def _ball(rig, side):
    """Where the joint the toes turn on is, from the ankle, in the foot's own frame."""
    B = rig.data.bones
    a, t = (rig.matrix_world @ B[n + side].head_local for n in ("c_foot_fk", "c_toes_fk"))
    return _rest(rig, "c_foot_fk" + side).inverted() @ (t - a) / _size()


def on_ball(rig, P, side, ball):
    """The pose P with the ankle of `side` where its foot, turned as it is, has the ball of the foot on `ball`."""
    out = dict(P)
    out["ankle" + side] = Vector(ball) - P["c_foot_fk" + side] @ _ball(rig, side)
    return out


def kneeling_pose():
    """The kneeling guard: the right knee down behind the left foot, which stays on the guard's own footprint, the
    trunk bent behind the shield, its rim just under his eyes, the sword low at his right with the point past the rim."""
    return still("BRACE") if KNEELS else _set("kneel", 0, _kneeling, ())


def _kneeling():
    rig, st = _rig(), still("STANDBY")
    ball = st["ankle.r"] + st["c_foot_fk.r"] @ _ball(rig, ".r")
    foot = facing((-0.12, -0.45, -0.9), (0, -0.9, 0.45)) @ _rest(rig, "c_foot_fk.r")
    ankle = ball + Vector((0, 0, 0.008)) - foot @ _ball(rig, ".r")
    P = pose((-0.03, -0.01, 0.485), ((-0.5, -0.86, 0), (0, -0.08, 1)), ((-0.5, -0.86, 0), (0.05, -0.38, 1)),
             ((-0.08, -1, -0.05), (0, -0.12, 1)),
             {".l": (st["ankle.l"], (-0.1, -1, 0), UP, (0, -1, 0.3), 0),
              ".r": (ankle, (-0.12, -0.45, -0.9), (0, -0.9, 0.45), (0, -1, -0.4), 63)},
             {".l": ((0.2, -0.5, -0.8), (0, -1, 0), 0, (0, 0)), ".r": ((-0.2, 0, -1), (0, -1, 0), 0, (0, 0))})
    P["c_foot_fk.l"], P["c_toes_fk.l"] = st["c_foot_fk.l"], st["c_toes_fk.l"]
    if "kneel" in KIT:
        return geared("kneel", P)
    left, _off = hold(P, ".l", "Shield", centre=(-0.02, -0.56, 0.80), face=(0, -1, 0.1), twist=(-55, 55), bend=18)
    right, _off = hold(P, ".r", "Weapon", along=(-0.5, -0.8, 0.35), near=((-0.55, 0.4, -0.75), (-0.35, -0.85, -0.3)),
                       twist=(-45, 45), bend=18)
    return cleared(arm(arm(P, ".l", left), ".r", right))


_SOME = {".l": ((0.2, -0.5, -0.8), (0, -1, 0), 0, (0, 0)), ".r": ((-0.2, 0, -1), (0, -1, 0), 0, (0, 0))}


# An arm whose gear is not the sword and the round shield says here how it has its own in a pose: the pose's name ->
# (what hold() takes for the left hand's, for the right hand's), places in the pose's own metres, before it is moved
KIT = {}
KNEELS = False                                          # whether the source has a BRACE of its own to fall from and rise to
SHIFT = {}                                              # guard -> how far along the ground its clips lie from where STANDBY's do
MISSED = {}                                             # the gear hold() could not bring where it was wanted, by pose


def _fit(P, name, wants, y=0.0):
    """The pose P with each hand's gear where `wants` has it (None: as it is); `y`: how far behind the kit's place he is."""
    for side, want in zip(SIDES, wants):
        if want is None:
            continue
        want = {"twist": (-60, 60), "bend": 18, "tries": 16000, **want}
        if y and want.get("centre") is not None:
            want["centre"] = Vector(want["centre"]) + Vector((0, y, 0))
        how, off = hold(P, side, GEAR[side], **want)
        if off[0] > 0.06 or max(off[1:]) > 20:
            MISSED[name + side] = off
        P = arm(P, side, how)
    return cleared(P)


def armed(name, at, pelvis, chest, head, legs, shield, sword, y=0.0):
    """A pose by hand whose arms are found from the gear: `shield` and `sword` are what hold() takes (keywords); an arm
    with a KIT of its own for the pose `name` takes that, `y` further back."""
    P = pose(at, pelvis, chest, head, legs, _SOME)
    return _fit(P, name, KIT[name], y) if name in KIT else _fit(P, name, (shield, sword))


def geared(name, P, y=0.0):
    """The pose P as it is, or with the gear as this arm's KIT has it for the pose `name`."""
    return _fit(P, name, KIT[name], y) if name in KIT else P


_made = {}                                              # the poses set on the ground so far, by name and place


def _set(name, y, make, rest):
    """The pose `make` gives, set on the ground by its parts `rest` (grounded()); made once."""
    key = (name, y)
    if key not in _made:
        _made[key] = grounded(make(), rest)
    return _made[key]


def on_back(y=0.55, foot=0.11):
    """Down on his back, the pelvis `y` and the left ankle `foot` behind where he stood: the left knee up, the shield drawn over his belly, the
    sword arm out on the ground, the head off it: he is alive."""
    return _set("on_back", y, lambda: armed("on_back", (0, y, 0.165), ((0.05, -0.05, 1), (0.02, 1, -0.04)), ((0.08, 0, 1), (0.05, 1, 0.10)),
                 ((0.1, -0.45, 1), (0.05, 1, 0.40)),
                 {".l": ((0.13, foot, 0.095), (0.1, -1, 0), UP, (0.25, -0.2, 1), 0),
                  ".r": ((-0.17, y - 0.79, 0.09), (-0.45, -0.35, 0.8), (-0.1, 0.9, 0.45), (-0.35, 0, 1), 0)},
                 dict(centre=(0.10, y + 0.30, 0.36), face=(0.25, 0.0, 1)),
                 dict(centre=(-0.60, y + 0.14, 0.07), along=(-0.35, -0.93, 0), near=((-0.8, -0.5, -0.2), (-0.7, -0.7, 0))), y),
                ("trunk", "foot.l", "foot.r", "arm.r"))


def from_back(y=0.55, foot=0.11):
    """The poses of the way up from on_back() to one knee: rolled onto the sword's elbow; half up, the shield swung over the raised knee; sat up on the right hip, the
    sword's fist on the ground; the hips up between that fist and the left foot as the right leg goes back under him."""
    left = ((0.13, foot, 0.095), (0.1, -1, 0), UP, (0.15, -0.5, 1), 0)
    roll0 = armed("roll", (-0.03, y - 0.01, 0.17), ((-0.45, -0.15, 0.9), (0.0, 1, 0.15)), ((-0.45, -0.5, 0.75), (-0.12, 0.85, 0.55)),
                 ((-0.25, -0.9, 0.45), (-0.05, 0.4, 0.9)),
                 {".l": left, ".r": ((-0.16, y - 0.52, 0.10), (-0.6, -0.7, 0.35), (-0.4, 0.3, 0.8), (-0.8, 0.1, 0.8), 0)},
                 dict(centre=(0.02, y + 0.12, 0.72), face=(0.1, -0.7, 0.75)),
                 dict(centre=(-0.60, y + 0.10, 0.07), along=(-0.35, -0.93, 0), near=((-0.6, 0.0, -0.8), (-0.6, -0.8, -0.1))), y)
    sit0 = armed("sit", (-0.03, y - 0.06, 0.20), ((-0.6, -0.5, 0.5), (-0.1, 0.6, 0.8)), ((-0.6, -0.75, 0.1), (-0.30, 0.10, 0.95)),
                ((-0.2, -1, 0.0), (-0.1, -0.05, 1)),
                {".l": left, ".r": ((-0.10, y - 0.20, 0.08), (0.3, 0.8, -0.2), (-0.3, 0.2, 0.9), (-0.9, -0.5, 0.15), 0)},
                dict(centre=(0.0, y - 0.48, 0.83), face=(0.0, -1, 0.35)),
                dict(centre=(-0.52, y + 0.08, 0.08), along=(-0.5, -0.86, 0), near=((-0.5, 0.2, -0.85), (-0.3, -0.1, -0.95))), y)
    roll = _set("roll", y, lambda: roll0, ("trunk", "foot.l", "foot.r", "arm.r"))
    sit = _set("sit", y, lambda: sit0, ("trunk", "foot.l", "foot.r", "arm.r"))
    half = mix(roll, sit, 0.5)                          # the shield goes over the raised knee, not through it
    if "half" in KIT:
        mid = half
        half = _set("half", y, lambda: geared("half", mid, y), ("arm.r",))
    else:
        how, _off = hold(half, ".l", "Shield", centre=(0.04, y - 0.24, 0.86), face=(0.05, -1, 0.45), twist=(-60, 60), bend=18, tries=12000)
        half = cleared(arm(half, ".l", how), (".l",))
    # the hips up between the sword's fist, which stays where it is, and the left foot: the right leg goes back under him
    lift0 = armed("lift", (-0.06, y - 0.12, 0.41), ((-0.55, -0.75, -0.2), (-0.35, -0.25, 0.9)), ((-0.55, -0.8, -0.3), (-0.80, -0.05, 0.6)),
                  ((-0.3, -1, -0.1), (-0.35, -0.1, 0.95)),
                  {".l": left, ".r": ((-0.13, y - 0.02, 0.15), (0.1, -0.2, -0.95), (-0.2, -0.95, 0.2), (-0.6, -0.8, -0.1), 40)},
                  dict(centre=(-0.08, y - 0.58, 0.72), face=(0.0, -1, 0.2), near=((0.45, -0.60, -0.65), (-0.45, -0.88, 0.05))),
                  dict(centre=(-0.52, y + 0.08, 0.08), along=(-0.5, -0.86, 0), near=((-0.2, 0.2, -0.95), (0.0, 0.2, -0.98))), y)
    lift = _set("lift", y, lambda: lift0, ("foot.l", "arm.r"))
    return roll, half, sit, lift


def risen(y=0.25):
    """On the right knee, the trunk bent forward over the left foot, `y` behind the kneeling guard's place: the pose he
    drives up from."""
    K = kneeling_pose()
    low = armed("low", K["at"] + Vector((0, 0.03, -0.03)), ((-0.5, -0.86, 0), (0, -0.25, 1)), ((-0.5, -0.86, -0.1), (0.0, -0.62, 0.85)),
                ((-0.1, -1, -0.15), (0, -0.25, 1)),
                {".l": (K["ankle.l"], (-0.1, -1, 0), UP, (0, -1, 0.3), 0),
                 ".r": (K["ankle.r"], (-0.12, -0.45, -0.9), (0, -0.9, 0.45), (0, -1, -0.4), 63)},
                dict(centre=(0.0, -0.58, 0.66), face=(0, -1, 0.1)),
                dict(along=(-0.45, -0.85, -0.1), near=((-0.5, 0.2, -0.85), (-0.2, -0.75, -0.6))))
    for k in ("c_foot_fk.l", "c_toes_fk.l"):
        low[k] = K[k]
    low = _set("low", 0, lambda: low, ("trunk",))
    return moved(low, (0, y, 0)), moved(K, (0, y, 0))


def put(P, xy, yaw=0.0, lift=0.0):
    """The pose P turned `yaw` about its pelvis and moved so that the pelvis is over `xy`, `lift` higher."""
    at = P["at"]
    return moved(P, (xy[0] - at.x, xy[1] - at.y, lift), yaw, (at.x, at.y, 0))


def with_(P, **more):
    """The pose P with these of its values changed; `ankle_l` stands for `ankle.l`."""
    out = dict(P)
    for k, v in more.items():
        out[k.replace("_l", ".l").replace("_r", ".r")] = Vector(v)
    return out


_INSTEP = ((0, 1, -0.15), (0, -0.15, -1))               # a foot that lies on its instep, behind a man face down
_BALL = ((-0.12, -0.45, -0.9), (0, -0.9, 0.45))         # a foot on its toes behind a knee that is down
SPUN = (-0.25, 0.08)                                    # where the pelvis of the man thrown aside lies


CAUGHT_IN = "DEATH_2"
CAUGHT = {"doubled": 7, "bowed": 11, "landing": 103, "on_front": 112}  # frames of the captured death that folds forward


def caught(name, at=(0.0, 0.0), yaw=0.0, lift=0.0):
    """A pose of the captured death, turned and moved, the wrists as a wrist goes."""
    return tidy(put(geared(name, put(still(CAUGHT_IN, CAUGHT[name]), (0, 0))), at, yaw, lift))


def on_front():
    """Down on his face, spun a quarter to his right by the horse's shoulder: the last of the captured death that
    folds forward, his head out to the side he was thrown."""
    return _set("on_front", 0, lambda: caught("on_front", SPUN, -90.0, -0.012), PARTS)


def from_front():
    """The poses of the way up from on_front(): propped on the sword's fist and the shield's rim, the right knee
    drawn in; on that knee and the fist, the left foot swung forward under him. Made facing the front, then turned."""
    prop0 = armed("prop", (0, 0, 0.21), ((0, -0.15, -1), (0, -1, 0.12)), ((-0.1, -0.5, -0.8), (0, -0.85, 0.55)),
                 ((0, -1, -0.1), (0, -0.1, 1)),
                 {".l": ((0.15, 0.72, 0.10), *_INSTEP, (0.3, -0.5, -0.5), 0),
                  ".r": ((-0.22, 0.46, 0.12), *_BALL, (-0.7, -0.6, -0.4), 50)},
                 dict(centre=(0.20, -0.66, 0.33), face=(0.1, -1, 0.2)),
                 dict(centre=(-0.34, -0.56, 0.08), along=(0.1, -1, 0), near=((-0.5, -0.1, -0.85), (-0.1, -0.4, -0.9))))
    knee0 = armed("knee", (0, 0.04, 0.43), ((-0.1, -0.5, -0.8), (0, -0.85, 0.5)), ((-0.2, -0.35, -0.9), (-0.05, -0.93, 0.33)),
                 ((0, -1, -0.25), (0, -0.25, 1)),
                 {".l": ((0.13, -0.10, 0.17), (0.05, -1, -0.15), (0, -0.15, 1), (0.6, -0.8, 0.3), 0),
                  ".r": ((-0.16, 0.42, 0.165), *_BALL, (0, -1, -0.4), 63)},
                 dict(centre=(0.16, -0.76, 0.40), face=(0, -1, 0.1)),
                 dict(centre=(-0.28, -0.52, 0.10), along=(-0.1, -1, 0), near=((-0.3, 0.0, -1), (0, -0.1, -1))))
    prop = _set("prop", 0, lambda: prop0, ("trunk", "foot.l", "foot.r", "arm.l", "arm.r"))
    knee = _set("knee", 0, lambda: knee0, ("arm.r",))
    return put(prop, SPUN, -88.0), put(knee, (SPUN[0] + 0.02, SPUN[1]), -66.0)


def _pinned(poses, pins):
    """The ankles of a foot that turns on its ball: `pins` are (side, first frame, last frame); the ball stays where
    the first frame has it."""
    rig = _rig()
    for side, f0, f1 in pins:
        ball = poses[f0 - 1]["ankle" + side] + poses[f0 - 1]["c_foot_fk" + side] @ _ball(rig, side)
        end = poses[f1 - 1]["ankle" + side] + poses[f1 - 1]["c_foot_fk" + side] @ _ball(rig, side)
        for f in range(f0, f1 + 1):
            poses[f - 1] = on_ball(rig, poses[f - 1], side, ball.lerp(end, (f - f0) / (f1 - f0)))


def _shifted(end, keys):
    """The clip's keys with every pose but the guard's own moved by the guard's SHIFT."""
    d = SHIFT.get(end, 0.0)
    E = _guard(end)
    return [(f, P if P is E or not d else _planted(moved(P, (0, d, 0)), E, P)) for f, P in keys]


def _planted(Q, E, P):
    """The moved pose Q with a foot that P had on the guard's own print still on it."""
    out = dict(Q)
    for s in SIDES:
        if (P["ankle" + s] - E["ankle" + s]).length < 1e-6:
            out["ankle" + s] = E["ankle" + s]
    return out


_guards = {}


def _guard(end):
    """The guard's first pose, the same object every time: _shifted() knows it by that."""
    if end not in _guards:
        _guards[end] = kneeling_pose() if end == "BRACE" else still(end)
    return _guards[end]


def crouch_in(n=22):
    """Down from the guard to the kneeling guard: the weight goes over the left foot, the knee touches, he settles."""
    A, K = still("STANDBY"), kneeling_pose()
    low = with_(K, at=K["at"] + Vector((0, 0, -0.008)))
    way = with_(mix(A, K, 0.5), at=(-0.03, -0.07, 0.66))
    return [(1, A), (9, way), (17, low), (n, K)], {}, [(".r", 1, 17)]


def crouch_out(n=26):
    """Up again: he bends over the left foot, drives up off it and straightens into the guard."""
    A, K = still("STANDBY"), kneeling_pose()
    low, _k = risen(0.0)
    way = with_(mix(low, A, 0.5), at=(-0.03, -0.09, 0.64))
    return [(1, K), (7, low), (15, way), (n, A)], {}, [(".r", 7, 25)]


def _step(P, side, a, b, u, lift):
    """The pose P with the foot of `side` in the air, the share u of the way from pose a's place to pose b's."""
    k = "ankle" + side
    out = dict(P)
    out[k] = a[k].lerp(b[k], u) + Vector((0, 0, lift))
    out["c_foot_fk" + side] = a["c_foot_fk" + side].slerp(b["c_foot_fk" + side], u)
    out["c_toes_fk" + side] = a["c_toes_fk" + side].slerp(b["c_toes_fk" + side], u)
    return out


def _feet(P, **of):
    """The pose P with the foot of each side as another pose has it: `l=pose`, `r=pose`."""
    out = dict(P)
    for s, Q in of.items():
        for k in ("ankle.", "c_foot_fk.", "c_toes_fk."):
            out[k + s] = Q[k + s]
    return out


def rise_back(end):
    """Up from his back into the first pose of the guard `end`. The left foot stands still until his hips are up on the
    fist and the right knee, then steps to where he drives up from; the fist stays on the ground until the knee is down."""
    E = _guard(end)
    y, foot = LAID[end == "BRACE"]
    L, (roll, half, sit, lift) = on_back(y, foot), from_back(y, foot)
    low, K = risen(0.0 if end == "BRACE" else 0.25)
    if end == "BRACE":
        low = _feet(low, l=E)
        over = _step(mix(lift, low, 0.5), ".l", lift, low, 0.5, 0.03)
        return [(1, L), (8, roll), (12, half), (16, sit), (22, lift), (25, over), (28, low), (37, K)], {}, []
    over = _step(mix(lift, low, 0.5), ".l", lift, low, 0.55, 0.07)
    up = _feet(_step(with_(mix(low, E, 0.5), at=(-0.03, 0.08, 0.66)), ".r", low, E, 0.45, 0.06), l=low)
    stood = _feet(with_(mix(low, E, 0.9), at=(-0.02, 0.05, 0.755)), r=E, l=low)
    step = _feet(_step(with_(mix(low, E, 0.96), at=(-0.02, 0.03, 0.765)), ".l", low, E, 0.55, 0.05), r=E)
    return [(1, L), (9, roll), (13, half), (17, sit), (23, lift), (26, over), (29, low), (37, up), (43, stood), (47, step), (51, E), (54, E)], {}, []


def rise_side(end):
    """Up from his face into the first pose of the guard `end`: he turns back to the front on the right knee as the left
    foot comes forward through the air to the place it keeps, and rises over it."""
    E = _guard(end)
    L, (prop, knee), (low, K) = on_front(), from_front(), risen(0.0)
    low = _feet(put(low, (-0.09, 0.03), -16.0), l=E)
    over = _step(with_(mix(knee, low, 0.5), at=(-0.17, 0.06, 0.47)), ".l", knee, low, 0.55, 0.10)
    if end == "BRACE":
        return [(1, L), (9, prop), (18, knee), (23, over), (29, low), (41, K)], {}, []
    up = _feet(with_(mix(low, E, 0.5), at=(-0.05, -0.02, 0.65)), l=E, r=mix(low, E, 0.45))
    return [(1, L), (9, prop), (18, knee), (23, over), (29, low), (40, up), (52, E)], {}, []


def tidy(P, bend=20.0, twist=65.0):
    """The pose P with each hand bent off its forearm no more than `bend` and turned from neutral no more than
    `twist`: a retargeted capture whips the hand further than a wrist goes."""
    rig, W = _rig(), _rig().matrix_world
    _scratch()
    write(rig, P)
    SPEAR["_last"].clear()
    for side in SIDES:
        S, E, H = (W @ rig.pose.bones[b].head for b in ARM[side])
        _flex, b, t = AXE["_wrist"](rig, side)
        cut = lambda v, most: max(-most, min(most, v))
        AXE["_pose"](rig, side, 1, (E - S).normalized(), (H - E).normalized(), cut(t or 0.0, twist),
                     (cut(b[0], bend), cut(b[1], bend)), AXE["_rolls"](rig, side))
    got, out = read(), dict(P)
    for side in SIDES:
        for b in ARM[side]:
            out[b] = got[b]
    return out


def _struck(E, P, end, sword=0.35):
    """The pose two frames after the blow. A man in the shield wall has his sword hand turned over at his ear: it comes
    round later than the rest of him, or the wrist would whip."""
    out = mix(E, P, 0.7)
    if end == "DEFEND":
        out.update({b: E[b].slerp(P[b], sword) for b in ARM[".r"]})
    return out


def _flung(at, lean, left, right, arms, yaw=0.0):
    """Going over backward: the trunk `lean` degrees back of upright, the chest a little further than the hips and the
    head last, the legs as given, the arms thrown up and out."""
    way = lambda d: ((0, -math.cos(math.radians(d)), math.sin(math.radians(d))), (0, math.sin(math.radians(d)), math.cos(math.radians(d))))
    return pose(at, way(lean), way(lean + 10), way(lean + 2), {".l": left, ".r": right}, arms)


def fall_back(end):
    """Thrown on his back: the captured death's first recoil, then the hips go back and down as a body falls, the chest
    and head behind them, the feet torn loose; the seat lands, then the back, then the head, and the legs drop."""
    E = _guard(end)
    y, foot = LAID[end == "BRACE"]
    L = on_back(y, foot)
    high = {".l": ((0.75, -0.55, 0.30), (0.25, -0.70, 0.65), 0, (0, 0)), ".r": ((-0.85, -0.05, 0.30), (-0.60, -0.30, 0.75), 0, (0, 0))}
    wide = {".l": ((0.80, -0.35, 0.45), (0.10, -0.60, 0.80), -20, (0, 0)), ".r": ((-0.90, 0.10, 0.25), (-0.75, -0.45, 0.50), 10, (0, 0))}
    seat = geared("seat", _flung((0, y - 0.03, 0.21), 58, ((0.14, foot - 0.10, 0.30), (0.1, -0.8, 0.6), (0, 0.6, 0.8), (0.2, -0.2, 1), 0),
                  ((-0.18, y - 0.66, 0.26), (-0.2, -0.6, 0.8), (0, 0.8, 0.6), (-0.3, -0.1, 1), 0), wide), y)
    back = _feet(mix(seat, L, 0.7), l=seat, r=seat)
    back.update({b: seat[b].slerp(L[b], 0.45) for b in ARM[".l"]})             # the shield comes down after the back
    back["c_head.x"] = L["c_head.x"].slerp(seat["c_head.x"], 0.6)
    land = with_(L, ankle_r=L["ankle.r"] + Vector((0, 0.02, 0.10)), ankle_l=L["ankle.l"] + Vector((0, -0.03, 0.08)))
    if end == "BRACE":
        low = E["at"].z < 0.46                          # a man crouched lower rolls back over his seat, curled, and is not thrown up first
        hit = geared("knee_hit", _feet(_flung((-0.01, 0.07, 0.52), 24, *_SHOD, high), l=E, r=E))
        over = geared("knee_over", _flung((0, 0.21, 0.26) if low else (0, 0.17, 0.41), 48 if low else 44, ((0.11, -0.40, 0.17), (0, -0.95, 0.3), (0, 0.3, 0.95), (0.1, -0.4, 1), 0),
                      ((-0.26, 0.22, 0.17), (-0.3, -0.6, -0.7), (-0.2, -0.7, 0.7), (-0.6, -0.7, 0.4), 20), high))
        if low:
            hit = with_(_feet(mix(E, over, 0.4), l=E, r=E), at=E["at"].lerp(over["at"], 0.6))
        return [(1, E), (4, hit), (8, over), (12, seat), (14, back), (17, land), (22, L)], {1: "go", 12: "hit"}, []
    first = {".l": ((0.55, -0.70, -0.40), (-0.15, -0.90, 0.35), -20, (0, 0)), ".r": ((-0.80, 0.05, -0.45), (-0.55, -0.60, 0.50), 5, (0, 0))}
    then = {".l": ((0.78, -0.50, 0.10), (0.20, -0.75, 0.60), -10, (0, 0)), ".r": ((-0.88, -0.10, 0.25), (-0.65, -0.35, 0.65), 0, (0, 0))}
    reel = geared("reel", _feet(_flung((0, 0.20, 0.785), 28, *_SHOD, first), r=E))
    reel["ankle.l"] = Vector((0.09, -0.34, 0.12))
    hit = _feet(mix(E, reel, 0.45), l=E, r=E)
    hit.update({b: E[b].slerp(reel[b], 0.15) for s in SIDES for b in ARM[s]})
    if end == "DEFEND":                                # the hand turned over at his ear starts round at once
        hit.update({b: E[b].slerp(reel[b], 0.45) for b in ARM[".r"]})
    hit["c_head.x"] = E["c_head.x"]
    over = geared("over", _flung((0, 0.34, 0.70), 40, ((0.11, -0.25, 0.22), (0, -0.95, 0.3), (0, 0.3, 0.95), (0.1, -0.6, 1), 0),
                  ((-0.17, 0.32, 0.15), (-0.3, -0.8, -0.5), (0, -0.5, 0.85), (-0.3, -1, 0.3), 25), then))
    down = geared("down", _flung((0, 0.45, 0.48), 50, ((0.13, -0.22, 0.36), (0, -0.85, 0.5), (0, 0.5, 0.85), (0.15, -0.4, 1), 0),
                  ((-0.18, 0.02, 0.20), (-0.2, -0.95, 0.1), (0, 0.1, 1), (-0.3, -0.7, 0.7), 0), wide))
    return [(1, E), (3, hit), (6, reel), (10, over), (13, down), (16, seat), (18, back), (21, land), (27, L)], {1: "go", 16: "hit"}, []


# where a man on his back has his pelvis and his left ankle behind the place he stands: from standing, from the knee
LAID = ((0.55, 0.11), (0.25, -0.405))
_SHOD = (((0.09, -0.41, 0.1), (0, -1, 0), UP, (0, -1, 0.3), 0), ((-0.15, 0.39, 0.1), (-0.5, -0.8, 0), UP, (-0.3, -1, 0), 0))


def fall_side(end):
    """Struck by the horse's shoulder: doubled over it, then turned to his right, the shoulders before the hips, and
    thrown full length on his face beside where he stood, the legs trailing; the trunk only goes down."""
    E = _guard(end)
    c = lambda name, u, yaw: caught(name, (SPUN[0] * u, SPUN[1] * u), yaw)
    L = on_front()
    reach = {".l": ((0.35, -0.80, -0.45), (0.05, -0.95, -0.25), -10, (0, 0)), ".r": ((-0.55, -0.60, -0.55), (-0.35, -0.90, -0.10), 20, (0, 0))}
    # made as he faces; the feet are behind him, long, off the ground
    turned = geared("turned", pose((0, 0, 0.74), ((-0.1, -0.85, -0.4), (0, -0.42, 0.9)), ((-0.45, -0.45, -0.8), (-0.1, -0.88, 0.46)), ((-0.2, -0.8, -0.5), (0, -0.55, 0.8)),
                  {".l": ((0.13, 0.20, 0.13), (0.1, -0.6, -0.8), (0, -0.8, 0.6), (0.2, -1, 0), 20),
                   ".r": ((-0.15, 0.42, 0.20), (-0.1, -0.4, -0.9), (0, -0.9, 0.4), (-0.2, -1, -0.2), 30)}, reach))
    flat = geared("flat", pose((0, 0, 0.50), ((-0.05, -0.35, -0.95), (0, -0.94, 0.33)), ((-0.25, -0.2, -0.95), (0, -0.98, 0.15)), ((0, -0.7, -0.7), (0, -0.7, 0.7)),
                {".l": ((0.15, 0.68, 0.32), *_INSTEP, (0.2, -0.4, -1), 0), ".r": ((-0.18, 0.72, 0.42), *_INSTEP, (-0.2, -0.3, -1), 0)}, reach))
    low = mix(put(flat, SPUN, -89.0, -0.24), L, 0.55)
    if end == "BRACE":
        bow = geared("bow", pose((0, 0, 0.45), ((-0.15, -0.95, -0.25), (0, -0.25, 0.97)), ((-0.55, -0.55, -0.6), (-0.1, -0.75, 0.65)), ((-0.3, -0.85, -0.4), (0, -0.45, 0.9)),
                   {s: (E["ankle" + s], (0, -1, 0), UP, (0, -1, 0.2), 0) for s in SIDES}, reach))
        first = _feet(with_(mix(E, put(bow, (SPUN[0] * 0.15, SPUN[1] * 0.15), -16.0), 0.6), at=(-0.05, 0.01, 0.48)), l=E, r=E)
        bent = _feet(put(bow, (SPUN[0] * 0.45, SPUN[1] * 0.45), -40.0), l=E, r=E)
        going = put(flat, (SPUN[0] * 0.8, SPUN[1] * 0.8), -70.0, -0.15)
        going = with_(going, ankle_l=going["ankle.l"].lerp(E["ankle.l"], 0.4) + Vector((0, 0, 0.04)), ankle_r=going["ankle.r"].lerp(E["ankle.r"], 0.5))
        return [(1, E), (4, first), (8, bent), (12, going), (15, low), (18, mix(c("landing", 1.0, -90), L, 0.5)), (22, L)], {1: "go", 15: "hit"}, []
    bowed = c("bowed", 0.25, -32)
    bowed.update({b: bowed[b].slerp(turned[b], 0.5) for b in ARM[".r"]})      # the sword goes out clear of the shield
    return [(1, E), (3, _struck(E, c("doubled", 0.1, -14), end, 0.45)), (6, bowed), (10, put(turned, (SPUN[0] * 0.55, SPUN[1] * 0.55), -58.0)),
            (13, put(flat, (SPUN[0] * 0.82, SPUN[1] * 0.82), -82.0)), (16, low), (20, mix(c("landing", 1.0, -90), L, 0.4)), (27, L)], {1: "go", 16: "hit"}, []


CLIPS = {"CROUCH_IN": (crouch_in, None), "CROUCH_OUT": (crouch_out, None)}
for _g in ("STANDBY", "DEFEND", "BRACE"):
    CLIPS.update({_g + "_FALL_BACK": (fall_back, _g), _g + "_FALL_SIDE": (fall_side, _g),
                  _g + "_RISE_BACK": (rise_back, _g), _g + "_RISE_SIDE": (rise_side, _g)})


def brace():
    """BRACE: the kneeling guard held, a loop: the trunk breathes and shifts as STANDBY's does, on the same knee."""
    n = int(bpy.data.actions["STANDBY"].frame_range[1])
    K = kneeling_pose()
    miss = bake("BRACE", [(1, K), (n, K)])
    SPEAR["sway"](bpy.data.actions["BRACE"], "STANDBY", 0.8)
    return max(miss, round(AXE["stand"](bpy.data.actions["BRACE"]) * 1000, 2))


def build(names=None):
    """Make the clips `names` (all when not given); returns how far an ankle misses its place in each, mm. The body is
    not drawn while its bones are set: only the bones are needed, and it would be skinned anew at every one of them."""
    shown = [(o, o.hide_viewport) for o in bpy.data.objects if o.type == "MESH" and o.name not in GEAR.values()]
    for o, _h in shown:
        o.hide_viewport = True
    try:
        return _build(names)
    finally:
        for o, h in shown:
            o.hide_viewport = h


def _build(names):
    out = {}
    for name in names or ["CROUCH_IN", "BRACE"] + [n for n in CLIPS if n != "CROUCH_IN"]:
        if name == "BRACE":
            out[name] = brace()
            continue
        make, end = CLIPS[name]
        keys, hard, pins = make(end) if end else make()
        keys = _shifted(end, keys) if end else keys
        _hands[:] = hands(name, end, keys[-1][0]) if end else []
        # a clip that starts and ends in the shield wall holds the wall's own fist
        out[name] = bake(name, keys, "DEFEND" if end == "DEFEND" else "STANDBY", hard, pins, True)
    return out


def report(names=None):
    """What each clip must pass, a line a clip: frames; the deepest each part goes into the ground (mm); the most a
    hand bends toward the palm and toward the little finger, a forearm is turned from neutral and an elbow is bent
    (degrees, with the frame; a turn is not counted on an arm too straight to count it from); the largest turn a
    control makes in a frame; the frames gear stands in the body, as the game skins it, or in the other gear, with the
    most faces."""
    rig, kind, sc = _rig(), _parts(), bpy.context.scene
    gear = {s: bpy.data.objects[n] for s, n in GEAR.items() if n in bpy.data.objects}
    out = {}
    for name in names or ["BRACE"] + list(CLIPS):
        act = bpy.data.actions[name]
        show(rig, act)
        f1 = int(act.frame_range[1])
        deep, most, last, hits = dict.fromkeys(PARTS, 0.0), {}, None, {}

        def worst(key, v, f):
            if key not in most or abs(v) > abs(most[key][0]):
                most[key] = (round(v), f)

        for f in range(1, f1 + 1):
            sc.frame_set(f)
            for part, low in lowest(kind).items():
                deep[part] = min(deep[part], round(low.z * 1000))
            for s in SIDES:
                flex, bend, twist = AXE["_wrist"](rig, s)
                worst("elbow" + s, flex, f)
                worst("palm" + s, bend[0], f)
                worst("little" + s, bend[1], f)
                if twist is not None and flex > 20:
                    worst("twist" + s, twist, f)
            now = {b: _q(rig, b) for b in KEYED}
            if last:
                for b, q in now.items():
                    d = math.degrees(q.rotation_difference(last[b]).angle)
                    worst("jump " + b.split("_fk")[0], min(d, 360 - d), f)
            last = now
            dg = bpy.context.evaluated_depsgraph_get()
            t = {s: SPEAR["_bvh"](g, dg) for s, g in gear.items()}
            for key, n in (("sword", through(".r")), ("shield", through(".l")),
                           ("gear", len(t[".r"].overlap(t[".l"])) if len(t) == 2 else 0)):
                if n:
                    hits.setdefault(key, []).append((f, n))
        jumps = sorted(((v, k) for k, v in most.items() if k.startswith("jump")), reverse=True)[:2]
        out[name] = {"frames": f1, "deep": {k: v for k, v in deep.items() if v < -5},
                     **{k: v for k, v in most.items() if not k.startswith("jump")}, "jump": jumps,
                     "through": {k: (len(v), v[0][0], v[-1][0], max(n for _f, n in v)) for k, v in hits.items()}}
    return out
