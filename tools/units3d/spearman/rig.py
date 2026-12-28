"""The spearman's rig: Auto-Rig Pro's human skeleton on the reduced body, with the plates pinned and the gear in the hands.

In the open Blender, on `spearman_rig_00_body.blend` (the body `Infantry_body`, the gear `Weapon` and `Shield`),
a step a call, because each of ARP's operators needs the live viewport and a settled scene:
`smart()`, `detect()`, `fixrefs()`, `match_bind()`, `fill()`, `sides()`, `pin()`, `sockets()`, `armpits()`, `sleeves()`,
`skirt()`, `rim()`, `gate()`.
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
PIN = {"helmet": {"head.x": 1.0}}
# A knee plate is a cup with a wing above and below: over KNEE_CUP[1] metres from the ground it follows the thigh,
# under KNEE_CUP[0] the shin, and between them it eases from one to the other, so it wraps a knee that bends. All
# of it on both bones alike stands off a bent knee as a loose shell.
KNEE_CUP = (0.44, 0.56)
KNEE = {"plate_l": ("thigh_stretch.l", "leg_stretch.l"), "plate_r": ("thigh_stretch.r", "leg_stretch.r")}
CUIRASS = {"spine_02.x": 1.0}             # the steel of the coat: breast and back plate
SOCKETS = {".r": "cc_weapon.r", ".l": "cc_weapon.l"}
CURL = 62                                  # degrees a finger joint closes in the test poses
# The cloth at each armpit. The sleeve and the coat are two open tubes that meet at the armhole's rim, so an arm
# that moves leaves the rim and shows the hollow body and the hollow sleeve. Each opening gets a lid of the coat's
# wool. A lid: the part (the sleeves are `arm_l` and `arm_r`), its corners round the rim, its rings (share of the
# way out from the middle, metres it bulges), the bulge of its middle, and whether its faces look outward (1) or
# back at the body (-1). Both bulge outward: the coat's lid into the sleeve's mouth, the sleeve's deeper into it.
ARMPIT_LIDS = (("coat", 20, ((0.55, 0.020),), 0.030, 1), ("arm", 16, (), 0.020, -1))
ARMPIT_PATCH = 8                           # corners of the flat patch over a small hole in a sleeve
ARMPIT_BEHIND, ARMPIT_UNDER = 0.005, 0.003  # a lid's edge: metres behind the rim, metres under the part's surface
ARMPIT_UV = (0.20642, 0.61804, 0.0090)     # an even patch of dyed wool in the body's maps: u, v, radius
# A sleeve's head lies under the cuirass. From SLEEVE[0] metres off the midline inward it follows the trunk in the
# shares SLEEVE_TRUNK, the cuirass's own, so it stays under the plate when the arm and the collar bone move; out to
# SLEEVE[1] it eases into the arm's bones. The short sleeve of wool ends at the elbow and belongs to the upper arm:
# what the bind gave the forearm's bones (SLEEVE_FORE) of it goes to SLEEVE_UPPER, so a bent elbow drags no corner
# of the cuff up with the forearm.
SLEEVE = (0.19, 0.30)
SLEEVE_TRUNK = {"spine_02.x": 1.0}
SLEEVE_ARM = ("c_arm_twist_offset", "arm_stretch", "forearm_stretch", "forearm_twist")
SLEEVE_FORE, SLEEVE_UPPER = ("forearm_stretch", "forearm_twist", "hand"), "arm_stretch"
# The skirt is the coat under SKIRT_TOP (metres over the ground). Its outer cloth looks away from the upright
# through SKIRT_AXIS (x, y). Each side of it follows its own thigh: what the bind gave the other thigh goes to its
# own from SKIRT_SIDE metres off the midline outward, and is shared evenly on the midline, so a thigh that rises
# lifts the cloth over it; and from SKIRT_HIP[0] down to SKIRT_HIP[1] (metres over the ground) the trunk keeps less
# of the cloth, down to the share SKIRT_HIP[2] of what the bind gave it, the thighs taking the rest, so a knee that
# comes up to the chest carries the cloth and does not come through it. Between the thighs the front of the skirt
# hangs from the hips: on the midline, at the hem, the thighs give SKIRT_HANG[0] of their share back to the trunk,
# and nothing from SKIRT_HANG[1] metres off the midline outward, so in a crouch the cloth falls between the knees
# and one does not look under it. The two edges of the slit at its front, within SLIT metres of the midline and under
# SLIT_TOP, share both thighs alike, so the slit stays shut. What the skirt covers moves as its outer cloth does: its
# lining, the mail hem, and the hose from LEG_UNDER[0] up, wholly from LEG_UNDER[1].
SKIRT_TOP, SKIRT_AXIS, SKIRT_OUT = 1.00, (0.0, 0.005), 0.15
SKIRT_SIDE = 0.10
SKIRT_HIP = (0.93, 0.80, 0.3)
SKIRT_HANG = (0.7, 0.11)
HIPS = "root.x"
SLIT, SLIT_TOP = 0.05, 0.97
LEG_UNDER = (0.72, 0.80)
LINING_UV = 0.8                            # the lining's share of the wool patch (ARMPIT_UV)
WOOL = (0.12, 2.0)                         # a texel of the base map is dyed wool: its red over this, and over this many times its green
PATCH_UNDER = 0.88                         # metres over the ground under which the outer cloth is looked over: clear of the belt's shade
HEM_WOOL = 0.745                           # metres over the ground: a face of the mail hem that reaches over it is of the row behind the cloth's edge, and is drawn as wool
HOSE_WOOL = 0.74                           # metres over the ground from which the hose, behind the hem, is drawn as the lining
RIM = (1.0, 0.75, 0.40)                    # the cuirass's share of each ring of cloth round its steel, from the steel outward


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
    """The helmet and the cuirass each move as one sheet; a knee plate bends at the knee (KNEE_CUP). The cuirass is
    the steel of the coat: a vertex of it is one whose texels in the metal map (`body_mr.png`, blue) are metal."""
    body = _body()
    me = body.data
    part, done = _part_of_vertex(me), {}
    for name, shares in PIN.items():
        idx = np.where(part == PARTS.index(name))[0]
        for i in idx:
            _set(body, int(i), shares)
        done[name] = len(idx)
    for name, (thigh, shin) in KNEE.items():
        idx = np.where(part == PARTS.index(name))[0]
        for i in idx:
            t = min(1.0, max(0.0, (me.vertices[int(i)].co.z - KNEE_CUP[0]) / (KNEE_CUP[1] - KNEE_CUP[0])))
            t = t * t * (3 - 2 * t)
            _set(body, int(i), {n: w for n, w in ((thigh, t), (shin, 1 - t)) if w > 1e-3})
        done[name] = len(idx)
    steel = _steel(me, part)
    for i in steel:
        _set(body, i, CUIRASS)
    done["cuirass"] = len(steel)
    _limit(body)
    return done


def _steel(me, part):
    """The coat's vertices whose texels in the metal map are metal."""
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
    return [i for i, m in votes.items() if np.mean(m) > .5 and me.vertices[i].co.z > 0.97]


def _wool(img="body_base.png"):
    """Where the base map is dyed wool (WOOL): rows of texels, row 0 at v = 0."""
    img = bpy.data.images[img]
    px = np.empty(img.size[0] * img.size[1] * 4, np.float32)
    img.pixels.foreach_get(px)
    px = px.reshape(img.size[1], img.size[0], 4)
    return (px[..., 0] > WOOL[0]) & (px[..., 0] > WOOL[1] * px[..., 1])


def _woolly(me, part, names):
    """The vertices of these parts most of whose texels are dyed wool."""
    wool, uv, votes = _wool(), me.uv_layers[0].data, {}
    size = wool.shape[0]
    for lp in me.loops:
        if PARTS[part[lp.vertex_index]] in names:
            u, v = uv[lp.index].uv
            votes.setdefault(lp.vertex_index, []).append(wool[min(size - 1, int(v * size)), min(size - 1, int(u * size))])
    return [i for i, m in votes.items() if np.mean(m) > .5]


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


def _rims(me, part):
    """The open edges of one part, each as its vertices in order round the opening, and the part's faces at each vertex."""
    face = np.zeros(len(me.polygons), int)
    me.attributes["part"].data.foreach_get("value", face)
    uses, own, at = {}, set(), {}
    for p in me.polygons:
        mine = face[p.index] == PARTS.index(part)
        for key in p.edge_keys:
            uses[key] = uses.get(key, 0) + 1
            if mine:
                own.add(key)
        if mine:
            for i in p.vertices:
                at.setdefault(i, []).append(p.index)
    near = {}
    for a, b in (k for k, n in uses.items() if n == 1 and k in own):
        near.setdefault(a, []).append(b)
        near.setdefault(b, []).append(a)
    seen, rims = set(), []
    for start in near:
        if start in seen:
            continue
        rim, i = [], start
        while i is not None:
            seen.add(i)
            rim.append(i)
            i = next((j for j in near[i] if j not in seen), None)
        rims.append(rim)
    return rims, at


def _lid(me, rim, at, weights, corners, rings, top, out, look):
    """A lid over one opening: `corners` vertices just behind the rim and under the part's own surface, each
    following the rim vertex beside it; then rings and a middle that follow what the whole rim follows. `out` is
    the way the middle bulges, `look` the way the faces are seen from."""
    co = np.array([me.vertices[i].co for i in rim])
    along = np.concatenate([[0], np.cumsum(np.linalg.norm(np.roll(co, -1, 0) - co, axis=1))])
    picks = sorted({int(np.argmin(np.abs(along[:-1] - k * along[-1] / corners))) for k in range(corners)})
    mid, behind, up = co.mean(0), [], []
    for k, i in enumerate(rim):                      # at each rim vertex: the way back along the part's surface, and out of it
        normal = np.mean([me.polygons[f].normal for f in at[i]], 0)
        normal /= np.linalg.norm(normal)
        back = np.mean([me.polygons[f].center for f in at[i]], 0) - co[k]
        back -= back.dot(normal) * normal
        behind.append(back / np.linalg.norm(back))
        up.append(normal)
    verts = [co[k] + behind[k] * ARMPIT_BEHIND - up[k] * ARMPIT_UNDER for k in picks]
    shares = [_shares([weights[rim[k]]]) for k in picks]
    more = [0.0] * len(picks)                        # the rim between two corners lies inside their edge:
    for _ in range(3):                               # a corner goes further back for it, at most as far again
        for n, k in enumerate(picks):
            m = (n + 1) % len(picks)
            a, b, short = verts[n], verts[m], 0.0
            for q in (range(k + 1, picks[m]) if m else range(k + 1, len(rim))):
                on = a + (b - a) * np.clip((co[q] - a).dot(b - a) / (b - a).dot(b - a), 0, 1)
                short = max(short, ARMPIT_BEHIND / 2 - (on - co[q]).dot(behind[q]))
            for i in (n, m):
                push = min(short, ARMPIT_BEHIND - more[i])
                more[i] += push
                verts[i] = verts[i] + behind[picks[i]] * push
    whole, n, tris = _shares([weights[i] for i in rim]), len(picks), []
    first = 0
    for share, bulge in rings:                       # a ring has half the corners of the one outside it
        for k in range(0, n, 2):
            verts.append(mid + share * (verts[first + k] - mid) + out * (bulge - (verts[first + k] - mid).dot(out) * share))
            shares.append(whole)
        for k in range(0, n, 2):
            a, b, c = first + k, first + k + 1, first + (k + 2) % n
            m, m2 = first + n + k // 2, first + n + (k // 2 + 1) % (n // 2)
            tris += [(a, b, m), (b, m2, m), (b, c, m2)]
        first, n = first + n, n // 2
    verts.append(mid + out * top)
    shares.append(whole)
    tris += [(first + k, first + (k + 1) % n, len(verts) - 1) for k in range(n)]
    p = np.array(verts)
    faces_look = sum(np.cross(p[b] - p[a], p[c] - p[a]) for a, b, c in tris).dot(look)
    return verts, tris if faces_look > 0 else [f[::-1] for f in tris], shares


def _shares(rows):
    """The mean of some vertices' weights: the four largest, adding to one."""
    mean = {}
    for row in rows:
        for n, w in row.items():
            mean[n] = mean.get(n, 0) + w
    top = sorted(mean.items(), key=lambda x: -x[1])[:4]
    total = sum(w for _, w in top)
    return {n: w / total for n, w in top}


def _armpit_cloth(body):
    """Vertices, triangles, each vertex's shares and its place in the wool's patch of the maps (0 = the middle,
    1 = the edge, and the corner's turn), for the lids of both sides."""
    me = body.data
    weights = _weights(body, _deform())
    verts, tris, shares, spot = [], [], [], []
    for side in (1, -1):
        out = np.array((side, 0.0, 0.0))
        lids = []
        for part, corners, rings, top, look in ARMPIT_LIDS:
            rims, at = _rims(me, part if part == "coat" else part + ("_l" if side > 0 else "_r"))
            for rim in rims:
                co = np.array([me.vertices[i].co for i in rim])
                if co[:, 0].mean() * side < 0.1 or co[:, 2].mean() < 1.2 or len(rim) < ARMPIT_PATCH:
                    continue
                if len(rim) > 50:
                    lids.append(_lid(me, rim, at, weights, corners, rings, top, out, look * out))
                elif part != "coat":                 # a small hole in the sleeve beside the armhole: a flat patch
                    normal = np.mean([me.vertices[i].normal for i in rim], 0)
                    normal /= np.linalg.norm(normal)
                    lids.append(_lid(me, rim, at, weights, ARMPIT_PATCH, (), 0.0, normal, normal))
        for v, t, s in lids:
            first = len(verts)
            reach = max(np.linalg.norm(np.array(v) - v[-1], axis=1))
            for p in v:
                d = np.array(p) - v[-1]
                spot.append((np.linalg.norm(d) / reach, math.atan2(d[2], d[1])))
            verts += [tuple(p) for p in v]
            tris += [tuple(first + i for i in f) for f in t]
            shares += s
    return verts, tris, shares, spot


def armpits():
    """Closes the openings at both armpits with the coat's wool (`ARMPIT_*`): the coat's armhole, the sleeve's
    mouth, and a small hole in a sleeve beside them. The lids are joined to the body after its own vertices, so
    the body's vertex order stands and no clip changes."""
    body = _body()
    me = body.data
    if "armpit" in me.attributes:
        return dict(done=False, why="the body has its armpit cloth")
    verts, faces, shares, spot = _armpit_cloth(body)
    cloth = bpy.data.meshes.new("armpit")
    cloth.from_pydata(verts, [], faces)
    cloth.polygons.foreach_set("use_smooth", [True] * len(faces))
    wool = next(p.material_index for p in me.polygons if me.attributes["part"].data[p.index].value == PARTS.index("coat"))
    for m in me.materials:
        cloth.materials.append(m)
    cloth.polygons.foreach_set("material_index", [wool] * len(faces))
    cloth.attributes.new("part", "INT", "FACE").data.foreach_set("value", [PARTS.index("coat")] * len(faces))
    cloth.attributes.new("armpit", "BOOLEAN", "POINT").data.foreach_set("value", [True] * len(verts))
    u, v, size = ARMPIT_UV
    uv = cloth.uv_layers.new(name=me.uv_layers[0].name)
    for lp in cloth.loops:
        r, a = spot[lp.vertex_index]
        uv.data[lp.index].uv = (u + size * r * math.cos(a), v + size * r * math.sin(a))
    ob = bpy.data.objects.new("armpit", cloth)
    body.users_collection[0].objects.link(ob)
    ob.matrix_world = body.matrix_world
    for i, row in enumerate(shares):
        for n, w in row.items():
            (ob.vertex_groups.get(n) or ob.vertex_groups.new(name=n)).add([i], w, "REPLACE")
    before = len(me.vertices)
    _only(ob, body)
    _run(bpy.ops.object.join)
    return dict(done=True, vertices=len(me.vertices) - before, triangles=len(faces), body=len(me.polygons))


def _mixed(a, b, share):
    """Two vertices' shares mixed: `share` of b, the rest of a."""
    out = {n: w * (1 - share) for n, w in a.items()}
    for n, w in b.items():
        out[n] = out.get(n, 0) + w * share
    return out


def sleeves():
    """A sleeve's head, and the armpit's cloth that follows the arm, stay under the cuirass (SLEEVE)."""
    body = _body()
    me = body.data
    part, weights = _part_of_vertex(me), _weights(body, _deform())
    lid = np.zeros(len(me.vertices), bool)
    me.attributes["armpit"].data.foreach_get("value", lid)
    done = 0
    for i, v in enumerate(me.vertices):
        side = ".l" if v.co.x > 0 else ".r"
        arm = {n: w for n, w in weights[i].items() if n in [b + side for b in SLEEVE_ARM]}
        sleeve = part[i] == PARTS.index("arm_l" if side == ".l" else "arm_r")
        if not (sleeve or (lid[i] and arm)) or abs(v.co.x) >= SLEEVE[1]:
            continue
        t = min(1.0, max(0.0, (abs(v.co.x) - SLEEVE[0]) / (SLEEVE[1] - SLEEVE[0])))
        t = t * t * (3 - 2 * t)
        total = sum(arm.values())
        arm = {n: w / total for n, w in arm.items()} if total > 0 else {SLEEVE_ARM[0] + side: 1.0}
        trunk = {(n if n.endswith(".x") else n + side): w for n, w in SLEEVE_TRUNK.items()}
        _set(body, i, _shares([_mixed(trunk, arm, t)]))
        done += 1
    weights, cuff = _weights(body, _deform()), 0
    for i in _woolly(me, part, ("arm_l", "arm_r")):
        side = ".l" if me.vertices[i].co.x > 0 else ".r"
        fore = sum(w for n, w in weights[i].items() if n in [b + side for b in SLEEVE_FORE])
        if fore > 1e-4:
            kept = {n: w for n, w in weights[i].items() if n not in [b + side for b in SLEEVE_FORE]}
            kept[SLEEVE_UPPER + side] = kept.get(SLEEVE_UPPER + side, 0) + fore
            _set(body, i, kept)
            cuff += 1
    return done, cuff


def _skirt_cloth(me, part):
    """The skirt's vertices: its outer cloth and its lining."""
    outer, lining = [], []
    for i, v in enumerate(me.vertices):
        if part[i] != PARTS.index("coat") or v.co.z >= SKIRT_TOP:
            continue
        off = Vector((v.co.x - SKIRT_AXIS[0], v.co.y - SKIRT_AXIS[1], 0))
        out = off.length > 0.02 and v.normal.dot(off.normalized()) > SKIRT_OUT
        (outer if out else lining).append(i)
    return outer, lining


def _dyed(me, p, wool):
    """Whether the face `p` is dyed wool in the base map wherever it is sampled: its middle, and toward each corner
    and each edge's middle."""
    uv = [Vector(me.uv_layers[0].data[lp].uv) for lp in p.loop_indices]
    mid = sum(uv, Vector((0, 0))) / len(uv)
    points = [mid] + [mid.lerp(c, 0.8) for c in uv] + [mid.lerp((a + b) / 2, 0.8) for a, b in zip(uv, uv[1:] + uv[:1])]
    size = wool.shape[0]
    return all(wool[min(size - 1, int(q.y * size)), min(size - 1, int(q.x * size))] for q in points)


def skirt():
    """The slit at the skirt's front stays shut, and what the skirt covers moves with it, so no thigh comes
    through the cloth (SKIRT_*, SLIT, LEG_UNDER). What shows when the skirt is lifted is drawn as wool, from the
    patch of the armpits' lids: the lining, the hose and the hem's mail behind the cloth's edge (HOSE_WOOL, HEM_WOOL), and any face of the outer cloth
    whose own texels are not dyed wool (WOOL, PATCH_UNDER)."""
    body = _body()
    me = body.data
    part, weights = _part_of_vertex(me), _weights(body, _deform())
    outer, lining = _skirt_cloth(me, part)
    kd = KDTree(len(outer))
    for k, i in enumerate(outer):
        kd.insert(me.vertices[i].co, k)
    kd.balance()
    other = lambda n: n[:-2] + (".l" if n.endswith(".r") else ".r") if n[-2:] in (".l", ".r") else n
    for i in outer:
        co = me.vertices[i].co
        t = min(1.0, abs(co.x) / SKIRT_SIDE)
        own, mine = 0.5 + 0.5 * t * t * (3 - 2 * t), (".l" if co.x > 0 else ".r")
        sided = {}
        for n, w in weights[i].items():
            if n[-2:] not in (".l", ".r"):
                sided[n] = sided.get(n, 0) + w
                continue
            for name, share in ((n[:-2] + mine, own), (other(n[:-2] + mine), 1 - own)):
                sided[name] = sided.get(name, 0) + w * share
        low = min(1.0, max(0.0, (SKIRT_HIP[0] - co.z) / (SKIRT_HIP[0] - SKIRT_HIP[1])))
        legs = sum(w for n, w in sided.items() if n[-2:] in (".l", ".r"))
        trunk = sum(sided.values()) - legs
        given = trunk * low * (1 - SKIRT_HIP[2])
        if legs < 1e-4:
            sided["thigh_twist" + mine], legs = 1e-4, 1e-4
        sided = {n: (w * (1 + given / legs) if n[-2:] in (".l", ".r") else w * (1 - given / max(trunk, 1e-6))) for n, w in sided.items()}
        near = min(1.0, abs(co.x) / SKIRT_HANG[1])
        front = min(1.0, max(0.0, (SKIRT_AXIS[1] - co.y - 0.02) / 0.06))
        hang = SKIRT_HANG[0] * (1 - near * near * (3 - 2 * near)) * low * front
        if hang > 0:
            back = sum(w for n, w in sided.items() if n[-2:] in (".l", ".r")) * hang
            sided = {n: (w * (1 - hang) if n[-2:] in (".l", ".r") else w) for n, w in sided.items()}
            sided[HIPS] = sided.get(HIPS, 0) + back
        weights[i] = _shares([{n: w for n, w in sided.items() if w > 1e-4}])
        _set(body, i, weights[i])
    first = {i: dict(weights[i]) for i in outer}
    for i in outer:
        co = me.vertices[i].co
        if abs(co.x) < SLIT and co.z < SLIT_TOP:
            twin = outer[kd.find(Vector((-co.x, co.y, co.z)))[1]]
            mirrored = {other(n): w for n, w in first[twin].items()}
            weights[i] = _shares([_mixed(first[i], mirrored, 0.5 * (1 - abs(co.x) / SLIT))])
            _set(body, i, weights[i])

    def cloth(point):
        near = {}
        for _, k, d in kd.find_n(point, 4):
            for n, w in weights[outer[k]].items():
                near[n] = near.get(n, 0) + w / max(d, 1e-3) ** 2
        total = sum(near.values())
        return {n: w / total for n, w in near.items()}

    done = dict(slit=sum(1 for i in outer if abs(me.vertices[i].co.x) < SLIT and me.vertices[i].co.z < SLIT_TOP),
                lining=len(lining), hem=0, hose=0)
    for i in lining:
        _set(body, i, _shares([cloth(me.vertices[i].co)]))
    for i, v in enumerate(me.vertices):
        if part[i] == PARTS.index("hem"):
            _set(body, i, _shares([cloth(v.co)]))
            done["hem"] += 1
        elif part[i] in (PARTS.index("leg_r"), PARTS.index("leg_l")) and v.co.z > LEG_UNDER[0]:
            share = min(1.0, (v.co.z - LEG_UNDER[0]) / (LEG_UNDER[1] - LEG_UNDER[0]))
            _set(body, i, _shares([_mixed(weights[i], cloth(v.co), share)]))
            done["hose"] += 1
    u, v, size = ARMPIT_UV
    inside, uv = set(lining), me.uv_layers[0].data
    face = np.zeros(len(me.polygons), int)
    me.attributes["part"].data.foreach_get("value", face)
    wool = _wool()
    done.update(lined=0, patched=0, hose_lined=0, hem_lined=0)
    for p in me.polygons:
        low = min(me.vertices[i].co.z for i in p.vertices)
        if face[p.index] in (PARTS.index("leg_r"), PARTS.index("leg_l")):
            kind = "hose_lined" if low > HOSE_WOOL else None
        elif face[p.index] == PARTS.index("hem"):
            kind = "hem_lined" if max(me.vertices[i].co.z for i in p.vertices) > HEM_WOOL else None
        elif face[p.index] != PARTS.index("coat"):
            kind = None
        elif all(i in inside for i in p.vertices):
            kind = "lined"
        else:
            kind = "patched" if p.center.z < PATCH_UNDER and not _dyed(me, p, wool) else None
        if kind is None:
            continue
        done[kind] += 1
        for lp in p.loop_indices:
            co = me.vertices[me.loops[lp].vertex_index].co
            turn, out = math.atan2(co.y, co.x), min(1.0, max(0.0, (co.z - 0.68) / (SKIRT_TOP - 0.68)))
            uv[lp].uv = (u + size * LINING_UV * out * math.cos(turn), v + size * LINING_UV * out * math.sin(turn))
    me.update()
    return done


def rim():
    """The cloth round the cuirass's steel follows the cuirass in part (RIM), so no edge tears open beside the plate."""
    body = _body()
    me = body.data
    part, weights = _part_of_vertex(me), _weights(body, _deform())
    steel = set(_steel(me, part))
    near = {}
    for e in me.edges:
        a, b = e.vertices
        near.setdefault(a, set()).add(b)
        near.setdefault(b, set()).add(a)
    cloth = (PARTS.index("coat"), PARTS.index("belt"))
    seen, ring, done = set(steel), set(steel), []
    for share in RIM:
        ring = {j for i in ring for j in near[i] if j not in seen and part[j] in cloth}
        seen |= ring
        for i in ring:
            _set(body, i, _shares([_mixed(weights[i], CUIRASS, share)]))
        done.append(len(ring))
    return done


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
