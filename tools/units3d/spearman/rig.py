"""The spearman's rig: Auto-Rig Pro's human skeleton on the reduced body, with the plates pinned and the gear in the hands.

In the open Blender, on `spearman_rig_00_body.blend` (the body `Infantry_body`, the gear `Weapon` and `Shield`),
a step a call, because each of ARP's operators needs the live viewport and a settled scene:
`smart()`, `detect()`, `fixrefs()`, `match_bind()`, `fill()`, `sides()`, `pin()`, `sockets()`, `gate()`.
The names are the contract all foot shares (`tools/units3d/infantry_arp/README.md`): rig `rig`, body `Infantry_body`,
gear `Weapon` and `Shield` on the bones `cc_weapon.r` and `cc_weapon.l`.
"""
import contextlib
import io
import math

import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.kdtree import KDTree

# measured on the reduced body (x = the figure's left), metres
HIP, KNEE, ANKLE = (0.095, 0.020, 0.930), (0.125, 0.012, 0.500), (0.155, 0.035, 0.100)
SHOULDER, ELBOW, WRIST = (0.195, 0.020, 1.385), (0.430, 0.030, 1.372), (0.645, -0.025, 1.360)
MARK = {"neck": (0, 0, 1.49), "chin": (0, 0, 1.545), "shoulder": (SHOULDER[0], 0, SHOULDER[2]), "hand": (WRIST[0], 0, WRIST[2]),
        "root": (0, 0, 0.95), "foot": (ANKLE[0], 0, ANKLE[2]), "elbow": (ELBOW[0], 0, ELBOW[2]), "knee": (KNEE[0], 0, KNEE[2])}
# the groups of `man.py`, in its order, are the face attribute `part`
PARTS = ("helmet", "head", "collar", "mailcollar", "coat", "arm_r", "arm_l", "hand_r", "hand_l", "belt", "leg_r", "leg_l",
         "plate_r", "plate_l", "shoe_r", "shoe_l", "hem")
# a plate is one sheet: all of it follows these bones in these shares
PIN = {"helmet": {"head.x": 1.0}, "plate_l": {"thigh_stretch.l": .5, "leg_stretch.l": .5},
       "plate_r": {"thigh_stretch.r": .5, "leg_stretch.r": .5}}
CUIRASS = {"spine_02.x": 1.0}             # the steel of the coat: breast and back plate
SOCKETS = {".r": "cc_weapon.r", ".l": "cc_weapon.l"}
CURL = 62                                  # degrees a finger joint closes in the test poses


def _view3d():
    for win in bpy.context.window_manager.windows:
        for area in win.screen.areas:
            if area.type == "VIEW_3D":
                region = next(r for r in area.regions if r.type == "WINDOW")
                return dict(window=win, screen=win.screen, area=area, region=region, space_data=area.spaces.active)


def _run(op, *args, **kw):
    with bpy.context.temp_override(**_view3d()):
        return op(*args, **kw)


def _only(*obs):
    for x in list(bpy.context.selected_objects):
        x.select_set(False)
    for o in obs:
        o.hide_set(False)
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[-1]


def _body():
    return bpy.data.objects["Infantry_body"]


def smart():
    _only(_body())
    with contextlib.redirect_stdout(io.StringIO()):
        r = _run(bpy.ops.id.get_selected_objects, "EXEC_DEFAULT")
        for k, p in MARK.items():
            _run(bpy.ops.id.add_marker, "EXEC_DEFAULT", body_part=k)
            bpy.data.objects[k + "_loc"].location = p
    return r, [o.name for o in bpy.data.objects if o.name.endswith("_loc")]


def detect():
    log = io.StringIO()
    with contextlib.redirect_stdout(log):
        try:
            r = _run(bpy.ops.id.go_detect, "INVOKE_DEFAULT")
        except Exception as e:
            r = repr(e)
    return r, [o.name for o in bpy.data.objects if o.type == "ARMATURE"], log.getvalue()[-300:]


def fixrefs():
    """The limbs' reference bones on the measured joints; ARP's detection keeps fingers, toes, spine and head."""
    rig = bpy.data.objects["rig"]
    rig.hide_select = False
    _only(rig)
    to_rig, mirror = rig.matrix_world.inverted(), rig.data.use_mirror_x
    rig.data.use_mirror_x = False
    bpy.ops.object.mode_set(mode="EDIT")
    eb = rig.data.edit_bones
    for side, sign in ((".l", 1), (".r", -1)):
        at = lambda p: to_rig @ Vector((sign * p[0], p[1], p[2]))
        sh, el, wr, hip, kn, an = (at(p) for p in (SHOULDER, ELBOW, WRIST, HIP, KNEE, ANKLE))
        eb["shoulder_ref" + side].tail = sh
        eb["arm_ref" + side].head, eb["arm_ref" + side].tail = sh, el
        eb["forearm_ref" + side].head, eb["forearm_ref" + side].tail = el, wr
        eb["hand_ref" + side].head = wr
        eb["thigh_ref" + side].head, eb["thigh_ref" + side].tail = hip, kn
        eb["leg_ref" + side].head, eb["leg_ref" + side].tail = kn, an
        eb["foot_ref" + side].head = an
    bpy.ops.object.mode_set(mode="OBJECT")
    rig.data.use_mirror_x = mirror
    w = rig.matrix_world
    return {n: [round(c, 3) for c in w @ rig.data.bones[n].head_local] for n in
            ("hand_ref.l", "middle2_ref.l", "thumb2_ref.l", "foot_ref.l", "toes_ref.l", "neck_ref.x", "head_ref.x", "spine_01_ref.x",
             "spine_02_ref.x", "root_ref.x")}


def match_bind():
    rig, body, out = bpy.data.objects["rig"], _body(), {}
    with contextlib.redirect_stdout(io.StringIO()):
        bpy.ops.object.mode_set(mode="OBJECT")
        _only(rig)
        out["match"] = _run(bpy.ops.arp.match_to_rig, "EXEC_DEFAULT")
        if bpy.data.objects.get("body_temp"):
            bpy.ops.object.mode_set(mode="OBJECT")
            out["cancel"] = _run(bpy.ops.id.cancel_and_delete_markers, "EXEC_DEFAULT")
        for o in bpy.data.objects:
            for k in ("arp_smart_viz_state", "arp_body_mesh", "arp_smart_hidden", "arp_smart_selection_hidden"):
                if k in o.keys():
                    del o[k]
        body.hide_select = body.hide_viewport = False
        bpy.ops.object.mode_set(mode="OBJECT")
        _only(body, rig)
        out["bind"] = _run(bpy.ops.arp.bind_to_rig, "EXEC_DEFAULT")
        bpy.ops.object.mode_set(mode="OBJECT")
        _limit(body)
    out["left"] = [o.name for o in bpy.data.objects if o.name in ("body_temp", "arp_markers") or o.name.endswith("_loc")]
    out["mods"] = [(m.type, getattr(m, "object", None) and m.object.name) for m in body.modifiers]
    out["deform"], out["bones"] = sum(b.use_deform for b in rig.data.bones), len(rig.data.bones)
    return out


def _limit(body):
    _only(body)
    bpy.ops.object.vertex_group_limit_total(group_select_mode="BONE_DEFORM", limit=4)
    bpy.ops.object.vertex_group_normalize_all(group_select_mode="BONE_DEFORM", lock_active=False)


def _deform():
    return {b.name for b in bpy.data.objects["rig"].data.bones if b.use_deform}


def _part_of_vertex(me):
    face = np.zeros(len(me.polygons), int)
    me.attributes["part"].data.foreach_get("value", face)
    part = np.zeros(len(me.vertices), int)
    for p, f in zip(me.polygons, face):
        part[list(p.vertices)] = f
    return part


def _weights(body, deform):
    name = {g.index: g.name for g in body.vertex_groups}
    return [{name[g.group]: g.weight for g in v.groups if name.get(g.group) in deform and g.weight > 1e-4} for v in body.data.vertices]


def _set(body, i, shares):
    for g in body.vertex_groups:
        g.remove([i])
    for n, w in shares.items():
        (body.vertex_groups.get(n) or body.vertex_groups.new(name=n)).add([i], w, "REPLACE")


def fill():
    """A vertex the bind left bare takes the weights of the six nearest weighted vertices."""
    body, deform = _body(), _deform()
    me, w = body.data, None
    w = _weights(body, deform)
    bare, src = [i for i, x in enumerate(w) if not x], [i for i, x in enumerate(w) if x]
    kd = KDTree(len(src))
    for k, i in enumerate(src):
        kd.insert(me.vertices[i].co, k)
    kd.balance()
    for i in bare:
        acc = {}
        for _, k, d in kd.find_n(me.vertices[i].co, 6):
            for n, x in w[src[k]].items():
                acc[n] = acc.get(n, 0) + x / max(d, 1e-4) ** 2
        top = sorted(acc.items(), key=lambda t: -t[1])[:4]
        total = sum(x for _, x in top)
        _set(body, i, {n: x / total for n, x in top})
    _limit(body)
    return len(bare)


def sides():
    """A part of one side follows no bone of the other: the bind lets a leg lean on its neighbour."""
    body, deform = _body(), _deform()
    part, w, n = _part_of_vertex(body.data), _weights(body, deform), 0
    for i, shares in enumerate(w):
        name = PARTS[part[i]]
        other = {"_l": ".r", "_r": ".l"}.get(name[-2:])
        if other and any(b.endswith(other) for b in shares):
            keep = {b: s for b, s in shares.items() if not b.endswith(other)}
            total = sum(keep.values())
            if total > 0:
                _set(body, i, {b: s / total for b, s in keep.items()})
                n += 1
    _limit(body)
    return n


def pin():
    """The helmet, the knee plates and the cuirass each move as one sheet. The cuirass is the steel of the coat:
    a vertex of it is one whose texels in the metal map (`body_mr.png`, blue) are metal."""
    body = _body()
    me = body.data
    part, done = _part_of_vertex(me), {}
    for name, shares in PIN.items():
        idx = np.where(part == PARTS.index(name))[0]
        for i in idx:
            _set(body, int(i), shares)
        done[name] = len(idx)
    img = bpy.data.images["body_mr.png"]
    size = img.size[0]
    px = np.empty(size * size * 4, np.float32)
    img.pixels.foreach_get(px)
    metal = px.reshape(size, size, 4)[..., 2]            # row 0 is v = 0
    uv, votes = me.uv_layers[0].data, {}
    for lp in me.loops:
        if part[lp.vertex_index] == PARTS.index("coat"):
            u, v = uv[lp.index].uv
            votes.setdefault(lp.vertex_index, []).append(metal[min(size - 1, int(v * size)), min(size - 1, int(u * size))])
    steel = [i for i, m in votes.items() if np.mean(m) > .5 and me.vertices[i].co.z > 0.97]
    for i in steel:
        _set(body, i, CUIRASS)
    done["cuirass"] = len(steel)
    _limit(body)
    return done


def sockets():
    """`cc_weapon.r` and `.l`, children of the hands, in the middle of the closed fists; the spear in the right, the pavise in the left.
    In the T-pose the palms face the ground: the spear lies along the fist, pointing forward, the pavise's grip likewise."""
    rig = bpy.data.objects["rig"]
    _only(rig)
    mirror, rig.data.use_mirror_x = rig.data.use_mirror_x, False
    bpy.ops.object.mode_set(mode="EDIT")
    eb = rig.data.edit_bones
    to_rig = rig.matrix_world.inverted()
    for side, name in SOCKETS.items():
        hand = eb["hand" + side]
        b = eb.get(name) or eb.new(name)
        sign = 1 if side == ".l" else -1
        # the middle of the closed fist: just beyond the knuckles of the two middle fingers and a finger's curl under them
        knuckle = (eb["c_middle1" + side].head + eb["c_ring1" + side].head) / 2
        palm = knuckle + to_rig.to_3x3() @ Vector((sign * 0.005, 0, -0.035))
        b.head, b.tail = palm, palm + (to_rig.to_3x3() @ Vector((0, -0.1, 0)))   # along the grip, to the front
        b.roll = 0
        b.parent, b.use_deform = hand, False
    bpy.ops.object.mode_set(mode="OBJECT")
    rig.data.use_mirror_x = mirror
    # a fist holds a bar across the forearm, knuckles outward: the spear's shaft and the pavise's grip lie front to
    # back, the spear's point to the front, the pavise's painted side away from the body
    # the pavise's origin is in the plane of its boards: its grip bar lies 18 mm inside that
    for gear, side, turn in (("Weapon", ".r", Matrix.Rotation(math.radians(90), 4, "X")),
                             ("Shield", ".l", Matrix.Rotation(math.radians(90), 4, "Z") @ Matrix.Translation((0, -0.018, 0)))):
        ob, bone = bpy.data.objects[gear], rig.data.bones[SOCKETS[side]]
        ob.parent, ob.parent_type, ob.parent_bone = rig, "BONE", bone.name
        seat = rig.matrix_world @ bone.matrix_local                      # a bone's child sits at its tail
        ob.matrix_parent_inverse = Matrix.Identity(4)
        ob.matrix_basis = (seat @ Matrix.Translation((0, bone.length, 0))).inverted() @ Matrix.Translation(seat.translation) @ turn
    return {n: [round(c, 3) for c in rig.matrix_world @ rig.data.bones[n].head_local] for n in SOCKETS.values()}


def gate():
    """Bare, over four, not adding to one; a leg vertex that follows the other leg."""
    body, deform = _body(), _deform()
    w, me = _weights(body, deform), body.data
    used = {n for x in w for n in x}
    cross = sum(1 for v, x in zip(me.vertices, w) if v.co.z < 0.60 and abs(v.co.x) > 0.03
                and any(n.endswith(".r" if v.co.x > 0 else ".l") and s > .01 for n, s in x.items()))
    return dict(vertices=len(w), bare=sum(not x for x in w), over4=sum(len(x) > 4 for x in w),
                not_one=sum(bool(x) and abs(sum(x.values()) - 1) > .02 for x in w), bones_used=len(used), deform=len(deform),
                unused=sorted(deform - used)[:12], leg_cross=cross)


# test poses: FK controls turned about world axes, in order. The pavise's grip is a bar across the fist, so the
# shield hand turns palm down after the forearm comes forward (the last step of each left arm).
POSES = {
    "guard": (("c_arm_fk.l", "Y", 78), ("c_arm_fk.r", "Y", -78), ("c_forearm_fk.l", "X", -80), ("c_forearm_fk.r", "X", -70),
              ("c_hand_fk.l", "Y", -90)),
    "stride": (("c_arm_fk.l", "Y", 70), ("c_arm_fk.r", "Y", -70), ("c_forearm_fk.l", "X", -75), ("c_forearm_fk.r", "X", -40),
               ("c_hand_fk.l", "Y", -90), ("c_thigh_fk.l", "X", -40), ("c_leg_fk.l", "X", 50), ("c_thigh_fk.r", "X", 25),
               ("c_leg_fk.r", "X", 20), ("c_spine_02.x", "Z", 18), ("c_head.x", "Z", -35)),
    "thrust": (("c_arm_fk.l", "Y", 60), ("c_forearm_fk.l", "X", -95), ("c_hand_fk.l", "Y", -90), ("c_arm_fk.r", "Y", 35),
               ("c_arm_fk.r", "Z", -50), ("c_forearm_fk.r", "Z", -40), ("c_spine_01.x", "X", -12), ("c_thigh_fk.l", "X", -30),
               ("c_leg_fk.l", "X", 35), ("c_thigh_fk.r", "X", 15)),
}


def pose(name=None):
    """The rest pose, or one of `POSES` on it."""
    rig = bpy.data.objects["rig"]
    pb = rig.pose.bones
    for b in pb:
        b.matrix_basis.identity()
    for side in (".l", ".r"):
        pb["c_hand_ik" + side]["ik_fk_switch"] = pb["c_foot_ik" + side]["ik_fk_switch"] = 1.0 if name else 0.0
    bpy.context.view_layer.update()
    steps = list(POSES.get(name, ()))
    if name:   # both fists closed on their grips, curled while the arms are still out to the sides
        for side, sign in ((".l", 1), (".r", -1)):
            steps = [(f"c_{f}{k}{side}", "Y", sign * (CURL if f != "thumb" else CURL * .45))
                     for f in ("index", "middle", "ring", "pinky", "thumb") for k in (1, 2, 3)] + steps
    for bone, axis, degrees in steps:
        m = rig.matrix_world @ pb[bone].matrix
        at = Matrix.Translation(m.translation)
        pb[bone].matrix = rig.matrix_world.inverted() @ (at @ Matrix.Rotation(math.radians(degrees), 4, axis) @ at.inverted() @ m)
        bpy.context.view_layer.update()
