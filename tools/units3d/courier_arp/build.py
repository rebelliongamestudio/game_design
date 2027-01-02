"""The courier on the light horse (README.md beside this file): the spy's horse, its skeleton and its clips, with the herald on it.

  Blender -b -y .../units/spy/spy_rig_05_ride.blend --python tools/units3d/courier_arp/build.py -- OUT.blend

The spy's file is read only. The herald is the rider of tools/units3d/courier (his horse, its saddle and reins are left behind) on
his own bones, seated on the light horse's saddle; his springs (courier_rig/actions.py) are driven by this horse's footfalls.
"""
import math
from pathlib import Path
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.kdtree import KDTree

HERE = Path(__file__).resolve().parent
TOOLS = HERE.parent
WIP = Path("/Users/samuelzhang/game_design/assets/3D/model_wip")
OLD = WIP / "tripo_inbox/units/rigged-with-motion/courier/rig/courier_rig_work.blend"
KEEP = {0, 5, 7, 10, 11, 12, 14, 24, 26, 29, 31, 32, 35, 36, 38, 40, 41}     # tripo_parts.csv: the man, his staff, his case
CASE = (5, 31)
CORE = 99
SEAT = Vector((-.02, .12, .200))             # the herald's rest place -> this horse's saddle
CASE_SHIFT = Vector((.02, .015, -.01))        # ... and the case's own: clear of the broader barrel
TREAD = Vector((.407, -.022, .912))          # the irons (spy s6_mount.TREAD)
BALL_UP = .035
HANDS = {"L": Vector((.045, -.02, .085)), "R": Vector((-.07, -.02, .07))}     # at the gallop his fists clear this horse's higher crest
SEAT_RISE = .5                               # ... he rises half as far off the deeper saddle
STAFF = Vector((-.22, -.16, 0))              # ... and the staff leans out, its pennon clear of his hat
HORSE_CLIP = {"GALLOP": "Spy_h_run", "IDLE": "Spy_h_idle"}

sys.path.insert(0, str(HERE))
import coat                                                               # noqa: E402

G = {"bpy": bpy, "np": np, "math": math, "Vector": Vector, "Matrix": Matrix, "RIG_NAME": "courier_rig"}
for f in ("royal_rig/actions.py", "courier_rig/actions.py"):
    G["__file__"] = str(TOOLS / f)
    exec(open(G["__file__"]).read(), G)


def bring():
    for n in ("Spy_body",):
        bpy.data.objects.remove(bpy.data.objects[n])
    for o in [o for o in bpy.data.objects if o.name.startswith(("tripo_part_", "units+no-rigging"))]:
        bpy.data.objects.remove(o)
    with bpy.data.libraries.load(str(OLD), link=False) as (_s, d):
        d.objects = ["courier", "courier_rig"]
    for o in d.objects:
        bpy.context.scene.collection.objects.link(o)
    ob, rig = d.objects
    for a in [a for a in bpy.data.actions if a.name.startswith("courier_")]:
        bpy.data.actions.remove(a)
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    k = bm.verts.layers.int["part_id"]
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v[k] not in KEEP], context="VERTS")
    # the man's whole rest moves to the new seat, mesh and bones alike
    for v in bm.verts:
        v.co += SEAT + (CASE_SHIFT if v[k] in CASE else Vector())
    # his coat has no cloth under the dispatch case, where the model never showed any: a core of its blue fills the gap
    uv = bm.loops.layers.uv.active
    back = max((f for f in bm.faces if f.verts[0][k] == 0 and abs(f.calc_center_median().z - SEAT.z - 1.60) < .03), key=lambda f: f.calc_center_median().y)
    blue = back.loops[0][uv].uv.copy()
    core = bmesh.ops.create_uvsphere(bm, u_segments=12, v_segments=6, radius=1)["verts"]
    dl = bm.verts.layers.deform.active
    for v in core:
        v.co = Vector((v.co.x * .150, v.co.y * .115, v.co.z * .095)) + Vector((.02, -.055, 1.425)) + SEAT
        v[k] = CORE
        v[dl][ob.vertex_groups["R_Hips"].index] = 1.0
        for l in v.link_loops:
            l[uv].uv = blue
            l.face.smooth = True
    bm.to_mesh(ob.data)
    bm.free()
    bpy.context.view_layer.objects.active = rig
    rig.hide_set(False)
    bpy.ops.object.mode_set(mode="EDIT")
    for b in rig.data.edit_bones:
        b.use_connect = False
    for b in rig.data.edit_bones:
        m = b.matrix.copy()
        m.translation += SEAT + (CASE_SHIFT if b.name == "Case" else Vector())
        b.matrix = m
    bpy.ops.object.mode_set(mode="OBJECT")
    return ob, rig


def weigh(ob, groups):
    """{vertex: {group: weight}} written over whatever those vertices had."""
    for i, w in groups.items():
        for g in ob.vertex_groups:
            g.remove([i])
        t = sum(w.values())
        for n, x in w.items():
            if x / t > .01:
                ob.vertex_groups[n].add([i], x / t, "REPLACE")


def read(ob):
    names = {g.index: g.name for g in ob.vertex_groups}
    return [{names[g.group]: g.weight for g in v.groups if g.weight > 0} for v in ob.data.vertices]


def cloth_on_back():
    """The saddle cloth bends with the back under it; stiff, it sank into the loins at the gallop."""
    h = bpy.data.objects["Horse_light"]
    size = coat.islands(h.data)
    of = {v: size[p.index] for p in h.data.polygons for v in p.vertices}
    W = read(h)
    trunk = ("root.x", "spine_01.x", "spine_02.x", "spine_03.x")
    skin = [i for i, n in of.items() if n == coat.BODY and sum(W[i].get(b, 0) for b in trunk) > .5]
    kd = KDTree(len(skin))
    for i in skin:
        kd.insert(h.data.vertices[i].co, i)
    kd.balance()
    new = {}
    for i, n in of.items():
        if n not in (coat.PAD,) + coat.FLAPS:
            continue
        w = {}
        for _, j, d in kd.find_n(h.data.vertices[i].co, 6):
            for b in trunk:
                w[b] = w.get(b, 0) + W[j].get(b, 0) / (d + .01)
        new[i] = {b: x for b, x in w.items() if x > 0}
        x = h.data.vertices[i].co.x                         # the cloth lies on the skin, the flaps on the cloth
        h.data.vertices[i].co.x += math.copysign((.022 if n in coat.FLAPS else .010) * min(1, abs(x) / .12), x)
    weigh(h, new)


def soft_skirt(ob, reach=.05, passes=4):
    """The coat's skirt as one cloth: its pieces part at the hip when he leans, so near neighbours share their weights."""
    part = ob.data.attributes["part_id"].data
    belt = 1.49 + SEAT.z
    ids = [v.index for v in ob.data.vertices if part[v.index].value == 0 and v.co.z < belt]
    body = [v.index for v in ob.data.vertices if part[v.index].value == 0]
    kd = KDTree(len(body))
    for i in body:
        kd.insert(ob.data.vertices[i].co, i)
    kd.balance()
    near = {i: [(j, d) for _, j, d in kd.find_range(ob.data.vertices[i].co, reach)] for i in ids}
    arms = ("Arm", "Forearm", "Hand", "Clavicle")
    W = {i: w for i, w in enumerate(read(ob))}
    for _ in range(passes):
        W2 = dict(W)
        for i in ids:
            if any(a in n and x > .2 for n, x in W[i].items() for a in arms):
                continue
            w = {}
            for j, d in near[i]:
                for n, x in W[j].items():
                    if not any(a in n for a in arms):
                        w[n] = w.get(n, 0) + x * (1.2 * reach - d)
            t = sum(w.values())
            W2[i] = {n: x / t for n, x in w.items()} if t else W[i]
        W = W2
    weigh(ob, {i: W[i] for i in ids})


def horse(clip, f):
    """The horse at clip frame f (0 = its first); -> what its back and its neck have done since rest."""
    h = bpy.data.objects["horse_rig_light"]
    for t in h.animation_data.nla_tracks:
        t.mute = True
    a = bpy.data.actions[HORSE_CLIP[clip]]
    h.animation_data.action = a
    h.animation_data.action_slot = a.slots[0]
    n = int(a.frame_range[1] - a.frame_range[0]) + 1
    whole = int(math.floor(f))
    bpy.context.scene.frame_set(whole % n + 1, subframe=f - whole)
    d = lambda b: h.pose.bones[b].matrix @ h.pose.bones[b].bone.matrix_local.inverted()
    return d("spine_02.x"), d("c_subneck_2.x")


def pin(rig, name, M):
    rig.pose.bones[name].matrix = M @ rig.data.bones[name].matrix_local
    bpy.context.view_layer.update()


def leg(rig, s, T):
    """Thigh and shin to the iron, the knee out and forward; the foot level on the tread, as the horse's back carries it."""
    g = 1 if s == "L" else -1
    B, P = rig.data.bones, rig.pose.bones
    th, sh, ft = ("R_%s.%s" % (n, s) for n in ("Thigh", "Shin", "Foot"))
    foot = B[ft].tail_local - B[ft].head_local
    dirn = Vector((g * .10, -1, -.16)).normalized()
    flat = Vector((foot.x * .35, foot.y, 0)).length
    ball = T @ Vector((g * TREAD.x, TREAD.y, TREAD.z + BALL_UP))
    d3 = T.to_3x3() @ dirn
    ankle = ball - d3 * flat * .50 + T.to_3x3() @ Vector((0, 0, .075))
    hip = P[th].head.copy()
    a, b = B[th].length, B[sh].length
    v = ankle - hip
    d = min(v.length, a + b - 1e-3)
    u = v.normalized()
    pole = T.to_3x3() @ Vector((g * .45, -1, .25))
    w = (pole - u * pole.dot(u)).normalized()
    c = (a * a + d * d - b * b) / (2 * a * d)
    knee = hip + a * (c * u + math.sqrt(max(0, 1 - c * c)) * w)
    G["op_aim"](rig, th, knee - hip)
    G["op_aim"](rig, sh, ankle - knee)
    R = (T.to_3x3() @ foot.rotation_difference(dirn * foot.length + Vector((0, 0, -.05))).to_matrix() @ B[ft].matrix_local.to_3x3()).to_4x4()
    R.translation = P[ft].head
    P[ft].matrix = R
    bpy.context.view_layer.update()
    return (v.length - (a + b)) * 1000


def rider(rig, ops, T, N, gallop):
    """courier_rig's pose without its horse: the back and neck are this horse's, points named on the old rest move with the seat."""
    G["reset"](rig)
    pin(rig, "Spine1", T)
    pin(rig, "Neck1", N)
    skip = {"rear", "legs"}
    mine = ("R_", "Pole", "Pennon", "Case")
    over = {}
    for o in ops:
        if o[0] in skip or (o[0] in ("rot", "loc") and not o[1].startswith(mine)):
            continue
        if o[0] == "stirrups":
            for s in "LR":
                over[s] = leg(rig, s, T)
        elif o[0] == "hand":
            G["op_hand"](rig, o[1], [(b, Vector(p) + SEAT + (HANDS[o[1]] if gallop else Vector()), w) for b, p, w in o[2]])
        elif gallop and o[:2] == ("loc", "R_Hips"):
            G["op_loc"](rig, "R_Hips", [v * SEAT_RISE for v in o[2]])
        elif gallop and o[:2] == ("aim", "Pole"):
            G["op_aim"](rig, "Pole", Vector(o[2]) + STAFF)
        else:
            G["OPS"][o[0]](rig, *o[1:])
    return over


def measure():
    """This horse's gallop for the herald's springs: footfalls as phases, and its back's pitch and lift."""
    h = bpy.data.objects["horse_rig_light"]
    n, sub = 13, 8
    toe = {"HL": "toes_01.l", "HR": "toes_01.r", "FL": "toes_01_dupli_001.l", "FR": "toes_01_dupli_001.r"}
    Z = {k: [] for k in toe}
    Y = {k: [] for k in toe}
    back = []
    for i in range(n * sub):
        # frame 14 is frame 1 again: blend the last gap by hand
        f = i / sub
        a = math.floor(f)
        w = f - a
        rows = []
        for g in (a, a + 1):
            T, _ = horse("GALLOP", g)
            e = T.to_euler()
            rows.append([math.degrees(e.x), (T @ Vector((0, 0, 1.5))).z - 1.5]
                        + [c for b in toe.values() for c in (h.pose.bones[b].tail.z, h.pose.bones[b].tail.y)])
        r = np.array(rows[0]) * (1 - w) + np.array(rows[1]) * w
        back.append(r[:2])
        for j, k in enumerate(toe):
            Z[k].append(r[2 + 2 * j])
            Y[k].append(r[3 + 2 * j])
    fall, duty = {}, []
    for k in toe:
        z, y = np.array(Z[k]), np.array(Y[k])
        v = np.roll(y, -1) - y
        down = (z < z.min() + .045) & (v > 0)               # low and travelling back: on the ground
        runs = [i for i in range(len(down)) if down[i] and not down[i - 1]]
        best = max(runs, key=lambda i: next(j for j in range(len(down)) if not down[(i + j) % len(down)]))
        ln = next(j for j in range(len(down)) if not down[(best + j) % len(down)])
        fall[k] = best / len(down)
        duty.append(ln / len(down))
    back = np.array(back)
    return fall, float(np.mean(duty)), back


def gallop(rig):
    fall, duty, back = measure()
    print("FOOTFALL", {k: round(v, 3) for k, v in fall.items()}, "duty", round(duty, 3), "pitch", back[:, 0].min(), back[:, 0].max(), "lift", back[:, 1].min(), back[:, 1].max())
    n = 13
    G["GALLOP_FRAMES"] = n
    G["GALLOP"].update(fall)
    G["DUTY"] = duty
    G["RIDER"].clear()
    m = len(back)
    mean = back[:, 1].mean()

    def body(g):
        r = back[int(round((g % 1) * m)) % m]
        return (-float(r[0]), float(r[1] - mean) - .05, 0.0)   # pitch nose up, lift about the mean, no flex of its own
    G["body"] = body
    return [(f, G["gallop_pose"](f / n)) for f in range(n)]


def reins(frame):
    """Both reins end in his left fist's and right fist's keeping: each rein's hand bone goes where its fist is."""
    h, rig = bpy.data.objects["horse_rig_light"], bpy.data.objects["courier_rig"]
    for s in "lr":
        b = h.pose.bones["rein_hand." + s]
        fist = rig.pose.bones["R_Hand." + s.upper()]
        M = b.bone.matrix_local.copy()
        M.translation = fist.matrix @ Vector((0, fist.length * .55, 0))
        b.matrix = M
        bpy.context.view_layer.update()
        b.keyframe_insert("location", frame=frame)
        b.keyframe_insert("rotation_quaternion", frame=frame)


def clip(rig, name, keys, n):
    act = G["new_action"](rig, name)
    h = bpy.data.objects["horse_rig_light"]
    short = 0
    poses = []
    for f, ops in keys:
        T, N = horse(name, f)
        rig.animation_data.action = None
        o = rider(rig, ops, T, N, name == "GALLOP")
        short = max([short] + list(o.values()))
        poses.append((f, {p.name: p.matrix_basis.copy() for p in rig.pose.bones},
                      {s: rig.pose.bones["R_Hand." + s].matrix.copy() for s in "LR"}))
    poses.append((n, poses[0][1], poses[0][2]))
    ha = bpy.data.actions[HORSE_CLIP[name]].copy()
    ha.name = "Courier_h_" + name.lower()
    ha.use_fake_user = True
    rig.animation_data.action = act
    for f, P, _ in poses:
        for p in rig.pose.bones:
            p.matrix_basis = P[p.name]
        G["key"](rig, f + 1)
    act["horse"] = ha.name
    rig.animation_data.action_slot = act.slots[0]
    h.animation_data.action = ha
    h.animation_data.action_slot = ha.slots[0]
    for s in "lr":
        for fc in [fc for l in ha.layers for st in l.strips for cb in st.channelbags for fc in cb.fcurves if "rein_hand." + s in fc.data_path]:
            for l in ha.layers:
                for st in l.strips:
                    for cb in st.channelbags:
                        if fc in list(cb.fcurves):
                            cb.fcurves.remove(fc)
                            break
    for f, _, _ in poses[:-1]:
        bpy.context.scene.frame_set(f + 1)
        reins(f + 1)
    print("CLIP", name, "frames", n, "leg short by mm", round(short, 1))


def main(out):
    ob, rig = bring()
    bpy.context.scene.render.fps = 30
    coat.grey(bpy.data.objects["Horse_light"])
    cloth_on_back()
    soft_skirt(ob)
    clip(rig, "GALLOP", gallop(rig), 13)
    G["IDLE_FRAMES"] = 160
    G["RIDER"].clear()
    clip(rig, "IDLE", [(f, G["idle_pose"](f / 160)) for f in range(0, 160, 4)], 160)
    bpy.ops.wm.save_as_mainfile(filepath=out, copy=True)
    print("SAVED", out)


main(sys.argv[sys.argv.index("--") + 1])
