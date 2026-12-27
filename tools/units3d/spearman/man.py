"""The spearman's body, from Tripo's 38 closed parts (5.3 million triangles) to about 18,000 with baked maps.

Run in the open Blender, a step a call: `high(root)`, `surface()`, `reduce()`, `unwrap()`, `bake(maps, names)`,
`group_map(maps)`; then `man_maps.py` outside Blender, and `dress(maps)` to see the result.
Everything is made in the scene "spearman_man"; the received model is only read. Metres, 1.8 m tall, facing -Y.
`surface` lays one new skin over each group of parts (a voxel remesh), because the parts meet in ragged cuts and
the mail is modelled ring by ring: collapsing it directly shatters. The rings, straps and rivets come back as maps.
"""
import importlib.util
import math
import os
import random

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

SCENE, TALL = "spearman_man", 1.8
# group: Tripo's parts, voxel, smoothing rounds, triangles, the angle below which a needle's edge may turn
GROUPS = {
    "helmet": ((6,), .0028, 2, 1400, 16), "head": ((20, 33), .003, 2, 1600, 16), "collar": ((16,), .003, 2, 860, 20),
    "mailcollar": ((22,), .004, 10, 500, 16), "coat": ((1,), .0045, 3, 4600, 20),
    "arm_r": ((12, 0, 5), .0055, 14, 900, 16), "arm_l": ((15, 19, 26, 3, 4), .0055, 14, 900, 16),
    "hand_r": ((23, 27, 30, 36), .002, 2, 900, 16), "hand_l": ((21, 28, 35), .002, 2, 900, 16),
    "belt": ((18,), .0028, 2, 640, 18), "leg_r": ((10, 11), .005, 8, 840, 22), "leg_l": ((7, 8), .005, 8, 860, 24),
    "plate_r": ((9, 25), .0035, 2, 1200, 20), "plate_l": ((17, 24, 29, 37), .0035, 2, 1200, 20),
    "shoe_r": ((13,), .0032, 2, 440, 16), "shoe_l": ((14,), .0032, 2, 440, 16),
}
HEM = 2                                  # the mail under the skirt: a band, not a remesh
ONTO = {"coat": (31, 32, 34), "hem": (HEM,)}   # small parts baked onto a group
SKIN_SHAPE = ("plate_r", "plate_l")      # Tripo models these as coarse hard quads: their normal is baked from the skin
FINER = {"head": 1.5, "hand_r": 1.15, "hand_l": 1.15, "helmet": 1.15}                  # more texture than their area
HIDDEN_FROM, HIDDEN_PATCH = 0.03, 0.003  # a hidden face lies this far (m) from any seen one, in a patch this big (m2)


def _scene():
    s = bpy.data.scenes.get(SCENE) or bpy.data.scenes.new(SCENE)
    bpy.context.window.scene = s
    return s


def _collection(name, empty=False):
    c = bpy.data.collections.get(name) or bpy.data.collections.new(name)
    if c.name not in _scene().collection.children:
        _scene().collection.children.link(c)
    if empty:
        for n in [o.name for o in c.objects]:
            bpy.data.objects.remove(bpy.data.objects[n])
    c.hide_viewport = False
    return c


def _only(o):
    for x in list(bpy.context.selected_objects):
        x.select_set(False)
    bpy.context.view_layer.objects.active = o
    o.select_set(True)


def _through(o, kind, **settings):
    """The mesh of `o` after one modifier."""
    m = o.modifiers.new(kind, kind)
    for k, v in settings.items():
        setattr(m, k, v)
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    o.modifiers.clear()
    return me


def decikit():
    p = os.path.expanduser("~/.claude/skills/blender-decimate-quality/scripts/decikit.py")
    spec = importlib.util.spec_from_file_location("decikit", p)
    dk = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(dk)
    return dk


def high(root):
    """Copies of the received parts at the man's size and on the ground: `hi_NN`. Their own normals are kept:
    Tripo's plates are coarse quads that only its normals make round, and a bake from a rebuilt mesh is faceted."""
    c = _collection("man_high", True)
    parts = [o for o in root.children_recursive if o.type == "MESH"]
    zs = [(o.matrix_world @ Vector(b)).z for o in parts for b in o.bound_box]
    k = TALL / (max(zs) - min(zs))
    m = Matrix.Scale(k, 4) @ Matrix.Translation((-root.location.x, -root.location.y, -min(zs)))
    for o in parts:
        me = o.data.copy()
        me.transform(m @ o.matrix_world)
        c.objects.link(bpy.data.objects.new(f"hi_{int(o.name.split('_')[-1].split('.')[0]):02d}", me))
    return len(parts)


def _pieces(verts):
    left, out = set(verts), []
    while left:
        stack = [left.pop()]
        piece = list(stack)
        while stack:
            for e in stack.pop().link_edges:
                for v in e.verts:
                    if v in left:
                        left.discard(v)
                        stack.append(v)
                        piece.append(v)
        out.append(piece)
    return out


def _knee_core(bm):
    """The right leg comes in two halves that stop short of each other at the knee: a plug joins them."""
    ends = []
    for part, top in ((10, False), (11, True)):
        me = bpy.data.objects[f"hi_{part:02d}"].data
        a = np.empty(len(me.vertices) * 3)
        me.vertices.foreach_get("co", a)
        a = a.reshape(-1, 3)
        z = a[:, 2].max() if top else a[:, 2].min()
        near = a[abs(a[:, 2] - z) < .02]
        ends.append((z, near.mean(0), np.ptp(near, 0)))
    (za, ca, sa), (zb, cb, sb) = ends
    c, r = (ca + cb) / 2, np.minimum(sa, sb) * .48
    rings = [[bm.verts.new((c[0] + r[0] * math.cos(t), c[1] + r[1] * math.sin(t), z))
              for t in (2 * math.pi * i / 24 for i in range(24))] for z in (min(za, zb) - .012, max(za, zb) + .012)]
    for i in range(24):
        j = (i + 1) % 24
        bm.faces.new((rings[0][i], rings[0][j], rings[1][j], rings[1][i]))
    bm.faces.new(rings[1])
    bm.faces.new(rings[0][::-1])


def surface():
    """One closed skin a group (`rm_*`), smoothed, with what can never be seen cut away."""
    c = _collection("man_skin", True)
    for name, (parts, voxel, rounds, _, _) in GROUPS.items():
        bm = bmesh.new()
        for i in parts:
            bm.from_mesh(bpy.data.objects[f"hi_{i:02d}"].data)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
        if name == "leg_r":
            _knee_core(bm)
        me = bpy.data.meshes.new("tmp")
        bm.to_mesh(me)
        bm.free()
        o = bpy.data.objects.new("rm_" + name, me)
        c.objects.link(o)
        o.data = _through(o, "REMESH", mode="VOXEL", voxel_size=voxel)
        o.data.materials.clear()
        o.data = _through(o, "SMOOTH", factor=.5, iterations=rounds)
        bm = bmesh.new()
        bm.from_mesh(o.data)
        crumbs = sorted(_pieces(bm.verts), key=len)[:-1]
        bmesh.ops.delete(bm, geom=[v for p in crumbs for v in p], context="VERTS")
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        for f in bm.faces:
            f.smooth = True
        bm.to_mesh(o.data)
        bm.free()
    return _cull(c)


def _cull(c):
    verts, faces, own = [], [], []
    for o in c.objects:
        me = _through(o, "DECIMATE", ratio=min(1, 6000 / len(o.data.polygons) / 2))
        base = len(verts)
        verts += [v.co.copy() for v in me.vertices]
        me.calc_loop_triangles()
        for t in me.loop_triangles:
            faces.append([base + i for i in t.vertices])
            own.append(o.name)
    tree, seen = BVHTree.FromPolygons(verts, faces), {o.name: [] for o in c.objects}
    ways = []
    for i in range(48):
        z = 1 - 2 * (i + .5) / 48
        r, a = math.sqrt(1 - z * z), i * 2.399963
        ways.append(Vector((r * math.cos(a), r * math.sin(a), z)))
    for f, n in zip(faces, own):
        a, b, d = (verts[i] for i in f)
        up = (b - a).cross(d - a)
        if up.length < 1e-12:
            continue
        up.normalize()
        p = (a + b + d) / 3 + up * .0008
        if any(w.dot(up) > .08 and tree.ray_cast(p, w, 3)[0] is None for w in ways):
            seen[n] += [verts[i] for i in f]
    out = {}
    for o in c.objects:
        kd = KDTree(len(seen[o.name]))
        for i, p in enumerate(seen[o.name]):
            kd.insert(p, i)
        kd.balance()
        bm = bmesh.new()
        bm.from_mesh(o.data)
        n = len(bm.faces)
        for piece in _pieces([v for v in bm.verts if kd.find(v.co)[2] > HIDDEN_FROM]):
            area = sum(f.calc_area() for f in {f for v in piece for f in v.link_faces})
            if area > HIDDEN_PATCH:
                bmesh.ops.delete(bm, geom=piece, context="VERTS")
        out[o.name[3:]] = (n, len(bm.faces))
        bm.to_mesh(o.data)
        bm.free()
    return out


def _least(points):
    return min((points[(i + 1) % 3] - points[i]).angle(points[(i + 2) % 3] - points[i], 0) for i in range(3))


def _turn_needles(o, degrees):
    """Turn the long edge of a needle on nearly flat ground; join the shortest edge of what stays one."""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    for _ in range(8):
        turned = 0
        for e in list(bm.edges):
            if not e.is_valid or len(e.link_faces) != 2 or e.calc_face_angle(9) > math.radians(degrees):
                continue
            a, b = e.verts
            p, q = (next(v for v in f.verts if v not in e.verts) for f in e.link_faces)
            now = min(_least([v.co for v in f.verts]) for f in e.link_faces)
            if now > math.radians(14) or bm.edges.get((p, q)):
                continue
            then = min(_least([a.co, p.co, q.co]), _least([b.co, p.co, q.co]))
            if then > now * 1.15 and (p.co - a.co).cross(q.co - a.co).dot((q.co - b.co).cross(p.co - b.co)) > 0:
                turned += bmesh.utils.edge_rotate(e, True) is not None
        if not turned:
            break
    for f in list(bm.faces):
        if f.is_valid and _least([v.co for v in f.verts]) < math.radians(6):
            e = min(f.edges, key=lambda e: e.calc_length())
            shared = set.intersection(*({x.other_vert(v) for x in v.link_edges} for v in e.verts))
            if e.calc_length() < .006 and len(shared) == 2 and not any(x.is_boundary for v in e.verts for x in v.link_edges):
                bmesh.ops.collapse(bm, edges=[e])
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-6)
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
    bm.to_mesh(o.data)
    bm.free()


def _hem(c, n=44, up=(0.0, .038, .085)):
    """The mail under the skirt as one band, outside and inside, on the rings' outer reach."""
    me = bpy.data.objects[f"hi_{HEM:02d}"].data
    a = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get("co", a)
    a = a.reshape(-1, 3)
    mid = (a.min(0) + a.max(0))[:2] / 2
    turn, reach = np.arctan2(*(a[:, :2] - mid).T[::-1]), np.hypot(*(a[:, :2] - mid).T)
    ways = np.linspace(0, 2 * np.pi, n, endpoint=False)
    low, r = np.zeros(n), np.full((n, len(up)), np.nan)
    for i, t in enumerate(ways):
        m = abs((turn - t + np.pi) % (2 * np.pi) - np.pi) < np.pi / n * 1.1
        low[i] = np.percentile(a[m, 2], 1)
        for j, q in enumerate(up):
            s = m & (abs(a[:, 2] - low[i] - q - .004) < .012)
            if s.sum() > 20:
                r[i, j] = np.percentile(reach[s], 96)
    ease = lambda x: (np.roll(x, 1) + 2 * x + np.roll(x, -1)) / 4
    for j in range(len(up)):
        bad = np.isnan(r[:, j])
        r[bad, j] = np.interp(np.where(bad)[0], np.where(~bad)[0], r[~bad, j], period=n)
        r[:, j] = ease(r[:, j])
    low = ease(low)
    bm = bmesh.new()
    ring = lambda j, d, dz: [bm.verts.new((mid[0] + math.cos(ways[i]) * (r[i, j] - d), mid[1] + math.sin(ways[i]) * (r[i, j] - d),
                                           low[i] + up[j] + dz)) for i in range(n)]
    out, inn = [ring(j, 0, 0) for j in range(3)], [ring(0, .007, .002), ring(2, .007, 0)]
    for a_, b_, flip in ((out[0], out[1], 0), (out[1], out[2], 0), (inn[0], inn[1], 1), (out[0], inn[0], 1)):
        for i in range(n):
            q = (a_[i], a_[(i + 1) % n], b_[(i + 1) % n], b_[i])
            bm.faces.new(q[::-1] if flip else q).smooth = True
    bmesh.ops.triangulate(bm, faces=bm.faces)
    me = bpy.data.meshes.new("lo_hem")
    bm.to_mesh(me)
    bm.free()
    c.objects.link(bpy.data.objects.new("lo_hem", me))


def reduce():
    """Each skin collapsed to its own budget, its needles turned, shaded from the skin and audited: `lo_*`."""
    dk, c, refs, out = decikit(), _collection("man_low", True), _collection("man_ref", True), {}
    for name, (_, _, _, budget, degrees) in GROUPS.items():
        o = bpy.data.objects.new("lo_" + name, bpy.data.objects["rm_" + name].data.copy())
        c.objects.link(o)
        _only(o)
        dk.preflight(o, weld=0, recalc_normals=False)
        ref = dk.snapshot(o)
        dk.decimate(o, budget, max_step=.5)
        _turn_needles(o, degrees)
        dk.fix_shading(o, angle_deg=50, normals_from=ref)
        a = dk.audit_decimate(o, high=ref, budget=int(budget * 1.03))
        out[name] = (dk.tris(o), a["pass"], a["fails"])
        for k in list(ref.users_collection):
            k.objects.unlink(ref)
        refs.objects.link(ref)
    _hem(c)
    refs.hide_viewport = refs.hide_render = True
    bpy.data.collections["man_skin"].hide_viewport = True
    out["hem"] = (dk.tris(bpy.data.objects["lo_hem"]), True, [])
    out["all"] = sum(v[0] for v in out.values())
    return out


def lows():
    return [o for o in bpy.data.collections["man_low"].objects if o.name.startswith("lo_")]


def unwrap():
    """One layout for all groups, even in density but for `FINER`; the groups stay apart for the bake."""
    obs = lows()
    _only(obs[0])
    for o in obs:
        o.select_set(True)
        while o.data.uv_layers:
            o.data.uv_layers.remove(o.data.uv_layers[0])
        o.data.uv_layers.new(name="UVMap")
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(72), island_margin=.002)
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.average_islands_scale()
    bpy.ops.object.mode_set(mode="OBJECT")
    for o in obs:
        k = FINER.get(o.name[3:], 1)
        a = np.empty(len(o.data.loops) * 2, np.float32)
        o.data.uv_layers[0].data.foreach_get("uv", a)
        o.data.uv_layers[0].data.foreach_set("uv", a * k)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=True, scale=True, margin_method="FRACTION", margin=.0022)
    bpy.ops.object.mode_set(mode="OBJECT")
    area = 0
    for o in obs:
        a = np.empty(len(o.data.loops) * 2, np.float32)
        o.data.uv_layers[0].data.foreach_get("uv", a)
        t = a.reshape(-1, 3, 2)
        area += abs(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0])).sum() / 2
    return round(float(area), 3)


def _show(images, kind):
    """An emission material of one of the received maps, or of plain white."""
    m = bpy.data.materials.get("man_bake_" + kind) or bpy.data.materials.new("man_bake_" + kind)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    e, out = nt.nodes.new("ShaderNodeEmission"), nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(e.outputs[0], out.inputs[0])
    if kind in images:
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = images[kind]
        nt.links.new(t.outputs["Color"], e.inputs["Color"])
    return m


def bake(maps, names=None, size=4096, kinds=("base", "rough", "metal", "hit", "normal")):
    """Bake each group from its own parts alone, no margin (the maps' maker widens them): `man_<kind>.png`.
    The normal is the parts' shape alone. Tripo's atlas is thousands of patches a few centimetres wide, and its
    normal and roughness maps give each patch a level of its own, which shows as tiles on a plate."""
    s = _scene()
    s.render.engine = "CYCLES"
    s.cycles.samples, s.cycles.use_denoising = 1, False
    b = s.render.bake
    b.use_selected_to_active, b.use_cage, b.margin, b.use_clear, b.normal_space = True, False, 0, False, "TANGENT"
    b.cage_extrusion, b.max_ray_distance = .010, .026
    find = lambda w: next(i for i in bpy.data.images if i.name.startswith("units+no-rigging__spearman_" + w))
    src = {"base": find("basecolor"), "rough": find("roughness"), "metal": find("metallic")}
    src["rough"].colorspace_settings.name = src["metal"].colorspace_settings.name = "Non-Color"
    plain = next(m for m in bpy.data.materials if m.use_nodes and any(n.type == "TEX_IMAGE" and n.image == src["base"] for n in m.node_tree.nodes)
                 and not m.name.startswith("man_"))
    hi, lo, skin = (bpy.data.collections[n] for n in ("man_high", "man_low", "man_skin"))
    hi.hide_viewport = hi.hide_render = lo.hide_render = skin.hide_viewport = skin.hide_render = False
    for o in skin.objects:
        o.hide_render = True
    target = bpy.data.materials.get("man_target") or bpy.data.materials.new("man_target")
    target.use_nodes = True
    node = next((n for n in target.node_tree.nodes if n.type == "TEX_IMAGE"), None) or target.node_tree.nodes.new("ShaderNodeTexImage")
    target.node_tree.nodes.active = node
    for o in hi.objects:
        o.hide_render = True
    done = []
    for o in lows():
        g = o.name[3:]
        if names and g not in names:
            continue
        o.data.materials.clear()
        o.data.materials.append(target)
        parts = [bpy.data.objects[f"hi_{i:02d}"] for i in GROUPS.get(g, ((),))[0] + ONTO.get(g, ())]
        for kind in kinds:
            sources = [bpy.data.objects["rm_" + g]] if kind == "normal" and g in SKIN_SHAPE else parts
            _only(o)
            for p in sources:
                p.hide_render = False
                p.select_set(True)
            name = "man_" + kind
            img = bpy.data.images.get(name)
            if img is None:
                img = bpy.data.images.new(name, size, size, alpha=True)
                img.generated_color = (0, 0, 0, 0)
                img.colorspace_settings.name = "sRGB" if kind == "base" else "Non-Color"
            node.image = img
            mat = _show(src, "shape") if kind == "normal" else _show(src, kind)
            for p in sources:
                p.data.materials.clear()
                p.data.materials.append(mat)
            s.cycles.samples = 4 if kind == "normal" else 1
            bpy.ops.object.bake(type="NORMAL" if kind == "normal" else "EMIT")
            for p in sources:
                p.data.materials.clear()
                if p in parts:
                    p.data.materials.append(plain)
                p.hide_render = True
        done.append(g)
    for kind in kinds:
        img = bpy.data.images["man_" + kind]
        img.filepath_raw, img.file_format = f"{maps}/man_{kind}.png", "PNG"
        img.save()
    hi.hide_viewport = hi.hide_render = skin.hide_viewport = skin.hide_render = True
    return done


def group_map(maps, size=4096):
    """Which group owns each texel, for the maps' maker: grey 12 x (the group's place in `GROUPS`, then the hem, from 1)."""
    s = _scene()
    s.render.engine, s.cycles.samples = "CYCLES", 1
    b = s.render.bake
    b.use_selected_to_active, b.margin, b.use_clear = False, 0, False
    old = bpy.data.images.get("man_group")
    if old:
        bpy.data.images.remove(old)
    img = bpy.data.images.new("man_group", size, size, alpha=False)
    img.colorspace_settings.name = "Non-Color"
    names = list(GROUPS) + ["hem"]
    bpy.data.collections["man_low"].hide_render = False
    for o in lows():
        v = (names.index(o.name[3:]) + 1) * 12 / 255
        m = bpy.data.materials.new("man_group_tmp")
        m.use_nodes = True
        nt = m.node_tree
        nt.nodes.clear()
        e, out, t = nt.nodes.new("ShaderNodeEmission"), nt.nodes.new("ShaderNodeOutputMaterial"), nt.nodes.new("ShaderNodeTexImage")
        e.inputs["Color"].default_value = (v, v, v, 1)
        nt.links.new(e.outputs[0], out.inputs[0])
        t.image = img
        nt.nodes.active = t
        o.data.materials.clear()
        o.data.materials.append(m)
        _only(o)
        bpy.ops.object.bake(type="EMIT")
        o.data.materials.clear()
        bpy.data.materials.remove(m)
    img.filepath_raw, img.file_format = f"{maps}/man_group.png", "PNG"
    img.save()
    return names


def dress(maps):
    """All groups wear the one material of the finished maps `body_{base,mr,normal}.png`."""
    mat = bpy.data.materials.get("spearman_body") or bpy.data.materials.new("spearman_body")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out, bsdf = nt.nodes.new("ShaderNodeOutputMaterial"), nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(bsdf.outputs[0], out.inputs[0])

    def tex(kind, colour):
        name = f"body_{kind}.png"
        img = bpy.data.images.get(name)
        if img:
            img.reload()
        else:
            img = bpy.data.images.load(f"{maps}/{name}")
        img.colorspace_settings.name = "sRGB" if colour else "Non-Color"
        node = nt.nodes.new("ShaderNodeTexImage")
        node.image = img
        return node.outputs["Color"]

    nt.links.new(tex("base", True), bsdf.inputs["Base Color"])
    split = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(tex("mr", False), split.inputs[0])
    nt.links.new(split.outputs[1], bsdf.inputs["Roughness"])
    nt.links.new(split.outputs[2], bsdf.inputs["Metallic"])
    bump = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(tex("normal", False), bump.inputs["Color"])
    nt.links.new(bump.outputs[0], bsdf.inputs["Normal"])
    for o in lows():
        o.data.materials.clear()
        o.data.materials.append(mat)
    return mat.name
