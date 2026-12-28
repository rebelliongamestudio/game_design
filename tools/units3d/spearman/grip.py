"""The spearman's grips: how each hand closes on what it holds, found from where skin and gear touch.

In the open Blender, on the rigged source (`README.md` beside this file): `exec()` this file, then
`solve("shaft")`, `solve("bar", roll)` write one pose each as an action `GRIP_<name>`: the fifteen finger controls
of the holding hand and its socket bone (`cc_weapon.r` or `.l`), one key each. A clip takes its grip from those
actions (`clips.py`), so no clip closes a fist by itself.

A grip is solved in the rest pose, where the palm faces the ground. The gear lies across the palm along the knuckles
(the line from the little finger's knuckle to the index finger's), as near the palm as its skin lets it. Each finger
is three joints that bend one way; every setting of the three is tried, and the one kept has no skin inside the gear
or the palm and the least gap between the finger's pads and the gear. The thumb closes over the index and middle
fingers the same way, with its own five angles.

- `shaft`: the right hand on the spear, the point out of the thumb's side. The shaft does not lie square across
  the palm: it runs from the heel of the hand under the little finger to the root of the index finger, `SLANT`
  degrees off the knuckles, as a hand holds a pole. So with the wrist straight the forearm stands about 55 degrees
  to the spear and not square to it, and an arm can hold the spear level with its elbow bent behind the fist.
- `shaft_over`: the same seat with the spear turned end for end, the point out of the little finger's side: the
  hold for a spear carried over the shoulder.
- `bar`: the left hand on the pavise's grip, the knuckles to the board and the fingers through the hollow behind the
  ridge, as a Roman shield is held. `roll` turns the hand about the bar: 0 with the forearm square to the board
  (the palm on top of the bar), -90 with the forearm along the board, pointing down it (the arm hanging). The
  action is named by the roll's size, `GRIP_bar_30` for -30, and `clips.py` gives a roll by that size.
"""
import math

import bpy
from mathutils import Euler, Matrix, Vector
from mathutils.bvhtree import BVHTree

FINGERS = ("index", "middle", "ring", "pinky")
GEAR = {"shaft": (".r", "Weapon"), "shaft_over": (".r", "Weapon"), "bar": (".l", "Shield")}
BAR_CENTRE = Vector((0, 0.018, 0))       # the middle of the pavise's grip, in the pavise's own frame
SINK = 0.002                             # metres skin may press into wood
REACH = ((0, 100), (0, 115), (0, 85))    # degrees each finger joint may bend
LEAN = (-24, -16, -8, 0, 8, 16, 24)      # degrees a finger may lean sideways at its knuckle
SINKS = {"shaft": SINK, "shaft_over": SINK, "bar": 0.006}    # into the pavise as far as the middle of its boards, never out of its face
SLANT = 30.0                             # degrees the shaft lies off the knuckles, its thumb end toward the fingertips


def _signed(verts, faces):
    """Distance to a closed mesh, negative inside."""
    tree = BVHTree.FromPolygons(verts, faces)

    def at(p):
        hit, normal, _i, dist = tree.find_nearest(p)
        return dist if (p - hit).dot(normal) >= 0 else -dist
    return at


def _skin(body, names):
    """The vertices that follow one of `names` most, and the faces among them."""
    index = {g.index: g.name for g in body.vertex_groups}
    top = {}
    for v in body.data.vertices:
        if v.groups:
            top[v.index] = index[max(v.groups, key=lambda g: g.weight).group]
    own = {i for i, n in top.items() if n in names}
    return own, [p for p in body.data.polygons if all(i in own for i in p.vertices)], top


def hand(side):
    """The hand at rest, in the armature's space: its frame, its fingers' chains and how thick each joint's skin is."""
    rig, body = bpy.data.objects["rig"], next(o for o in bpy.data.objects if o.name.endswith("_body"))
    B, co = rig.data.bones, body.data.vertices
    rest = lambda n: B[n].matrix_local
    knuckles = [rest("c_%s1%s" % (f, side)).translation for f in FINGERS]
    out = Vector((0, 0, -1))                                    # the palm faces the ground
    along = knuckles[0] - knuckles[3]
    along = (along - out * along.dot(out)).normalized()         # from the little finger to the index finger
    tip = rest("c_middle3" + side) @ Vector((0, B["c_middle3" + side].length, 0))
    to_tips = out.cross(along)
    if to_tips.dot(tip - knuckles[1]) < 0:
        to_tips = -to_tips
    h = dict(side=side, knuckle=sum(knuckles, Vector()) / 4, out=out, along=along, to_tips=to_tips, chains={})
    for f in FINGERS + ("thumb",):
        names = ["c_%s%d%s" % (f, k, side) for k in (1, 2, 3)]
        mats = [rest(n) for n in names]
        skins = [("thumb1" if f == "thumb" else f + "1") + side, names[1], names[2]]
        radii = []
        for k, group in enumerate(skins):
            a = mats[k].translation
            b = mats[k + 1].translation if k < 2 else mats[2] @ Vector((0, B[names[2]].length, 0))
            own = _skin(body, {group})[0]
            ds = sorted((co[i].co - a - (b - a) * max(0.0, min(1.0, (co[i].co - a).dot(b - a) / (b - a).length_squared))).length
                        for i in own)
            radii.append(ds[len(ds) // 2] if ds else 0.008)
        # which way a joint's X turn closes the finger: towards the palm, the thumb towards the index finger's knuckle
        moved = mats[0] @ Matrix.Rotation(0.2, 4, "X") @ mats[0].inverted() @ mats[1].translation - mats[1].translation
        closes = 1 if moved.dot(out if f != "thumb" else knuckles[0] - mats[1].translation) > 0 else -1
        h["chains"][f] = dict(names=names, first=mats[0], steps=[mats[0].inverted() @ mats[1], mats[1].inverted() @ mats[2]],
                              tip=Vector((0, B[names[2]].length, 0)), radii=radii, closes=closes)
    palm_names = {"hand" + side} | {"c_%s1_base%s" % (f, side) for f in FINGERS}
    own, faces, _top = _skin(body, palm_names)
    order = sorted(own)
    slot = {i: k for k, i in enumerate(order)}
    h["palm_points"] = [co[i].co.copy() for i in order]
    h["palm"] = _signed(h["palm_points"], [tuple(slot[i] for i in p.vertices) for p in faces])
    return h


def _joints(chain, turns):
    """The three joints and the tip for `turns`: an Euler triple for the first joint, an angle for each of the others."""
    m1 = chain["first"] @ Euler(turns[0], "XYZ").to_matrix().to_4x4()
    m2 = m1 @ chain["steps"][0] @ Matrix.Rotation(turns[1], 4, "X")
    m3 = m2 @ chain["steps"][1] @ Matrix.Rotation(turns[2], 4, "X")
    return [m1.translation, m2.translation, m3.translation, m3 @ chain["tip"]]


def _samples(points):
    """Four points along each of the three bones: (bone, point)."""
    return [(k, points[k].lerp(points[k + 1], t)) for k in range(3) for t in (0.25, 0.5, 0.75, 1.0)]


def _island(ob, near):
    """The vertices and faces of the part of `ob` whose surface is nearest to `near`."""
    me = ob.data
    tree = BVHTree.FromPolygons([v.co.copy() for v in me.vertices], [tuple(p.vertices) for p in me.polygons])
    start = me.polygons[tree.find_nearest(near)[2]].vertices[0]
    links = {}
    for e in me.edges:
        a, b = e.vertices
        links.setdefault(a, []).append(b)
        links.setdefault(b, []).append(a)
    seen, todo = {start}, [start]
    while todo:
        for j in links.get(todo.pop(), ()):
            if j not in seen:
                seen.add(j)
                todo.append(j)
    order = sorted(seen)
    slot = {i: k for k, i in enumerate(order)}
    return [me.vertices[i].co.copy() for i in order], [tuple(slot[i] for i in p.vertices) for p in me.polygons if p.vertices[0] in seen]


def _seat(h, held, gear, name, roll, back, sink=SINK):
    """Where the gear lies in the hand: across the palm, `back` metres from the knuckles toward the wrist, and as
    near the palm as the palm's skin lets what is held (`held`: the shaft, or the pavise's grip without its boards)
    come. Returns the gear's matrix in the armature's space and how deep the palm stands in the whole gear."""
    u, d, n = h["along"], h["to_tips"], h["out"]
    if name in ("shaft", "shaft_over"):
        lean = math.radians(SLANT)
        z = math.cos(lean) * u + math.sin(lean) * d                  # the shaft's thumb end toward the fingertips
        x = math.cos(lean) * d - math.sin(lean) * u
        if name == "shaft_over":
            z = -z                                                   # the point out of the little finger's side
        frame = Matrix((x, z.cross(x), z)).transposed()
        centre = Vector()
    else:
        y0, z0 = -d, -n                                              # the painted side beyond the knuckles
        y = math.cos(roll) * y0 + math.sin(roll) * z0
        z = -math.sin(roll) * y0 + math.cos(roll) * z0
        frame = Matrix((y.cross(z), y, z)).transposed()
        centre = BAR_CENTRE
    inv = frame.inverted()
    at = h["knuckle"] - d * back + n * 0.070
    for step in range(71):
        nearer = h["knuckle"] - d * back + n * (0.070 - 0.001 * step)
        if min(held(inv @ (p - nearer) + centre) for p in h["palm_points"]) < -SINK:
            break
        at = nearer
    origin = at - frame @ centre
    deep = sum(max(0.0, -gear(inv @ (p - origin)) - sink) ** 2 for p in h["palm_points"])
    return Matrix.Translation(origin) @ frame.to_4x4(), deep


def _finger(h, chain, to_gear, held, gear, sink):
    """The best bends of one finger and what they cost: three joints closing, and the first joint's lean to its
    neighbours (four fingers side by side are wider than the hollow behind the pavise's grip). The pads close on
    what is `held`; no skin stands in the whole `gear`."""
    best, s, r = (1e9, None), chain["closes"], chain["radii"]

    def cost(a):
        pts = _joints(chain, ((s * a[0], 0, a[3]), s * a[1], s * a[2]))
        deep, gaps = 0.0, [1.0, 1.0, 1.0]
        for k, p in _samples(pts):
            q = to_gear @ p
            gaps[k] = min(gaps[k], held(q) - r[k])
            deep += max(0.0, r[k] - gear(q) - sink) ** 2 + max(0.0, r[k] - held(q) - SINK) ** 2
            if k:
                deep += max(0.0, r[k] - SINK - h["palm"](p)) ** 2
        return (4e7 * deep + 1e6 * (max(gaps[2], 0) ** 2 + 0.5 * max(gaps[1], 0) ** 2 + 0.25 * max(gaps[0], 0) ** 2)
                + 0.7 * (a[2] - 0.6 * a[1]) ** 2 + 0.5 * (a[0] - 0.75 * a[1]) ** 2 + 2.0 * a[3] ** 2)

    def sweep(centre, step, n, leans):
        nonlocal best
        for lean in leans:
            for i in range(-n, n + 1):
                for j in range(-n, n + 1):
                    for k in range(-n, n + 1):
                        a = [centre[0] + i * step, centre[1] + j * step, centre[2] + k * step, lean]
                        if all(math.radians(lo) <= x <= math.radians(hi) for x, (lo, hi) in zip(a, REACH)):
                            c = cost(a)
                            if c < best[0]:
                                best = (c, a)

    sweep([math.radians(50), math.radians(57), math.radians(42)], math.radians(11), 5, [math.radians(v) for v in LEAN])
    sweep(best[1], math.radians(3), 3, (best[1][3],))
    sweep(best[1], math.radians(1), 2, [best[1][3] + math.radians(v) for v in (-3, 0, 3)])
    return best


def _thumb(h, to_gear, gear, others, sink, aim=None):
    """The thumb closed over the index and middle fingers: five angles, each tried in turn from several starts.
    `aim`: where its tip goes instead, for gear too thick for the fingers to come round under the thumb."""
    chain, r = h["chains"]["thumb"], h["chains"]["thumb"]["radii"]
    index, middle = others["index"], others["middle"]
    bar = to_gear.inverted().translation
    rest = (index[1][2] + middle[1][2]) / 2                         # over the two fingers' last joints
    rest = rest + (rest - bar).normalized() * (index[0][1] + r[2]) if aim is None else aim
    solid = [(p, rr[k]) for rr, pts in others.values() for k, p in _samples(pts)]

    def cost(a):
        pts = _joints(chain, (a[:3], a[3], a[4]))
        deep = 0.0
        for k, p in _samples(pts):
            deep += max(0.0, r[k] - gear(to_gear @ p) - sink) ** 2
            if k:
                deep += max(0.0, r[k] - SINK - h["palm"](p)) ** 2
                deep += sum(max(0.0, r[k] + rr - SINK - (p - q).length) ** 2 for q, rr in solid)
        return 4e7 * deep + 1e6 * (pts[3] - rest).length_squared + 0.2 * sum(x * x for x in a)

    best = (1e9, None)
    lim = [math.radians(v) for v in (70, 70, 70, 85, 85)]
    for start in ((0, 0, 0, 0.3, 0.3), (-0.6, 0.6, 0, 0.5, 0.5), (0.6, -0.6, 0, 0.5, 0.5), (-0.6, -0.6, 0.4, 0.5, 0.5),
                  (0.6, 0.6, -0.4, 0.5, 0.5), (0, 0.8, 0.6, 0.6, 0.6), (0, -0.8, -0.6, 0.6, 0.6), (-0.8, 0, 0.6, 0.4, 0.4),
                  (0.8, 0, -0.6, 0.4, 0.4)):
        a, c = list(start), cost(start)
        for step in (0.35, 0.17, 0.08, 0.04, 0.02):
            moved = True
            while moved:
                moved = False
                for i in range(5):
                    for sgn in (1, -1):
                        b = list(a)
                        b[i] = max(-lim[i], min(lim[i], b[i] + sgn * step))
                        if i > 2:
                            b[i] = b[i] if chain["closes"] * b[i] >= 0 else 0.0
                        cb = cost(b)
                        if cb < c - 1e-9:
                            a, c, moved = b, cb, True
        if c < best[0]:
            best = (c, a)
    return best


def solve(name, roll=0.0, backs=(-0.025, -0.020, -0.015, -0.010, -0.005, 0.0, 0.005, 0.010, 0.015, 0.020, 0.025, 0.030)):
    """Solve grip `name` and write the action `GRIP_<name>` (`GRIP_bar_<roll>` for the pavise). `roll` in degrees."""
    side, gear_name = GEAR[name]
    rig, ob = bpy.data.objects["rig"], bpy.data.objects[gear_name]
    gear = _signed([v.co.copy() for v in ob.data.vertices], [tuple(p.vertices) for p in ob.data.polygons])
    held = gear if name != "bar" else _signed(*_island(ob, BAR_CENTRE + Vector((0, 0.012, 0))))
    h = hand(side)
    best = None
    for back in backs:
        seat, deep = _seat(h, held, gear, name, math.radians(roll), back, SINKS[name])
        to_gear = seat.inverted()
        fingers = {f: _finger(h, h["chains"][f], to_gear, held, gear, SINKS[name]) for f in FINGERS}
        total = sum(c for c, _a in fingers.values()) + 4e7 * deep
        if best is None or total < best[0]:
            best = (total, back, seat, fingers)
    total, back, seat, fingers = best
    to_gear = seat.inverted()
    others = {}
    for f in FINGERS:
        ch, a = h["chains"][f], fingers[f][1]
        others[f] = (ch["radii"], _joints(ch, ((ch["closes"] * a[0], 0, a[3]), ch["closes"] * a[1], ch["closes"] * a[2])))
    thumb = _thumb(h, to_gear, gear, others, SINKS[name])

    # the pose: the socket bone carries the gear from where the rig mounted it to its seat
    pb = rig.pose.bones
    socket = pb["cc_weapon" + side]
    rig.animation_data_create()
    keep = rig.animation_data.action
    rig.animation_data.action = None                                # no clip may pose the rig while the rest pose is read
    was = {b.name: b.matrix_basis.copy() for b in pb}
    for b in pb:
        b.matrix_basis.identity()
    bpy.context.view_layer.update()
    s0 = rig.data.bones[socket.name].matrix_local
    mounted = rig.matrix_world.inverted() @ ob.matrix_world         # the gear as the rest pose holds it
    socket.matrix_basis = s0.inverted() @ seat @ mounted.inverted() @ s0
    turns = {}
    for f in FINGERS:
        ch, a = h["chains"][f], fingers[f][1]
        for n, x in zip(ch["names"], a):
            turns[n] = (ch["closes"] * x, 0.0, a[3] if n == ch["names"][0] else 0.0)
    ch, a = h["chains"]["thumb"], thumb[1]
    turns[ch["names"][0]], turns[ch["names"][1]], turns[ch["names"][2]] = tuple(a[:3]), (a[3], 0, 0), (a[4], 0, 0)
    label = "GRIP_" + name + ("" if name != "bar" else "_%d" % round(-roll))
    old = bpy.data.actions.get(label)
    if old:
        bpy.data.actions.remove(old)
    act = bpy.data.actions.new(label)
    act.use_fake_user = True
    rig.animation_data.action = act
    for n, e in turns.items():
        pb[n].rotation_mode = "XYZ"
        pb[n].rotation_euler = e
        pb[n].keyframe_insert("rotation_euler", frame=1, group=n)
    for path in ("location", "rotation_quaternion"):
        socket.keyframe_insert(path, frame=1, group=socket.name)
    bpy.context.view_layer.update()
    # how far the solver's joints are from the rig's own, as a check of the chain
    off = max((rig.pose.bones[ch["names"][2]].tail - others[f][1][3]).length for f, ch in h["chains"].items() if f in others)
    rig.animation_data.action = keep
    for b in pb:
        b.matrix_basis = was[b.name]
    return dict(action=label, back_mm=round(back * 1000), cost=round(total, 2), thumb=round(thumb[0], 2), chain_off_mm=round(off * 1000, 2),
                bends={f: [round(math.degrees(x)) for x in fingers[f][1]] for f in FINGERS},   # three bends and the lean
                thumb_turns=[round(math.degrees(x)) for x in thumb[1]])
