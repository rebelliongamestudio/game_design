"""The mail soldier, step 3: his UVs. After `build.py`, in the same Blender: `run()`.

`atlas`: every part in one square, no two faces on the same texel. A part's share grows with DENSITY (the face is seen
from nearest, the mail is drawn by the scene's repeating tile and needs only its light and dark).
`mail`: the mail's own map in metres, rows of rings round the limb, for that tile (`infantry_arp/mail_maps.py`);
the parts that are no mail hold one point of it.
"""
import bmesh
import bpy
import numpy as np

DENSITY = {"face": 2.1, "hand": 1.25, "helmet": 1.15, "nasal": 1.3, "brow": 1.15, "rivets": 1.15,
           "jacket": 1.05, "skirt": 1.0, "buckle": 1.1, "toggles": 1.3,
           "sleeve": 0.5, "hem": 0.5, "mantle": 0.5, "coif": 0.5, "hose": 0.72}
SHARP = {"plate": 38, "buckle": 38, "leather": 45, "cloth": 60, "mail": 60, "hose": 80}


LOW, PREFIX = "mail_low", "lp_"      # the collection of his parts and how their names begin: another man sets his own


def density(name):
    return next((v for k, v in DENSITY.items() if name[len(PREFIX):].startswith(k)), 1.0)


def parts():
    return [o for o in bpy.data.collections[LOW].objects if o.name.startswith(PREFIX)]


def _edit(objects):
    if bpy.context.mode != "OBJECT":
        bpy.ops.object.mode_set(mode="OBJECT")
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.select_all(action="SELECT")


def _areas(ob, layer):
    me = ob.data
    uv = np.empty(len(me.loops) * 2)
    me.uv_layers[layer].data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 2)
    flat = 0.0
    for p in me.polygons:
        q = uv[list(p.loop_indices)]
        x, y = q[:, 0], q[:, 1]
        flat += abs(np.dot(x, np.roll(y, -1)) - np.dot(y, np.roll(x, -1))) / 2
    return flat, sum(p.area for p in me.polygons), uv


def _scale(ob, layer, k):
    flat, real, uv = _areas(ob, layer)
    uv = uv * np.sqrt(real / max(flat, 1e-12)) * k
    ob.data.uv_layers[layer].data.foreach_set("uv", uv.ravel())


def _open_at_the_back(ob):
    """A ring of mail (the hood, the collar) cut down its back and laid flat, its rows level."""
    me = ob.data
    bm = bmesh.new()
    bm.from_mesh(me)
    for e in bm.edges:
        a, b = (v.co for v in e.verts)
        e.seam = (a.x > 0) != (b.x > 0) and (a.y + b.y) / 2 > 0.02
    bm.to_mesh(me)
    bm.free()
    _edit([ob])
    bpy.ops.uv.unwrap(method="MINIMUM_STRETCH", margin=0.0)
    bpy.ops.object.mode_set(mode="OBJECT")


def _round_the_head(ob):
    """The hood is a tube: its rings lie level round the head, in metres."""
    me = ob.data
    uv = me.uv_layers["mail"].data
    for p in me.polygons:
        mid = np.arctan2(p.center.x, -(p.center.y + 0.02))
        for i in p.loop_indices:
            v = me.vertices[me.loops[i].vertex_index].co
            a = np.arctan2(v.x, -(v.y + 0.02))
            uv[i].uv = ((a + 2 * np.pi * round((mid - a) / (2 * np.pi))) * 0.088, v.z)


def _level(ob, layer):
    """Turn the map so that up on the man is up in it, and scale it to metres."""
    me = ob.data
    _, _, uv = _areas(ob, layer)
    up, side = np.zeros(2), 0.0
    for p in me.polygons:
        ids = list(p.loop_indices)[:3]
        q, v = uv[ids], [np.array(me.vertices[me.loops[i].vertex_index].co) for i in ids]
        m = np.array([q[1] - q[0], q[2] - q[0]])
        if abs(np.linalg.det(m)) < 1e-12:
            continue
        grad = np.linalg.solve(m, np.array([v[1][2] - v[0][2], v[2][2] - v[0][2]]))
        up += grad / max(np.linalg.norm(grad), 1e-9) * p.area
    a = np.pi / 2 - np.arctan2(up[1], up[0])
    uv = uv @ np.array([[np.cos(a), np.sin(a)], [-np.sin(a), np.cos(a)]])
    me.uv_layers[layer].data.foreach_set("uv", uv.ravel())
    _scale(ob, layer, 1.0)


def run():
    obs = parts()
    for ob in obs:
        me, kind = ob.data, ob["kind"]
        me.materials.clear()
        if "grid" in me.uv_layers:
            bm = bmesh.new()
            bm.from_mesh(me)
            for f in bm.faces:
                f.smooth = True
            for e in bm.edges:
                e.smooth = not (len(e.link_faces) == 2 and e.calc_face_angle(0.0) > np.radians(SHARP[kind]))
            bm.to_mesh(me)
            bm.free()
        for n in ("atlas", "mail"):
            if n in me.uv_layers:
                me.uv_layers.remove(me.uv_layers[n])
        me.uv_layers.new(name="atlas")
        me.uv_layers.new(name="mail")
        me.uv_layers.active = me.uv_layers["atlas"]
        if "grid" in me.uv_layers:
            uv = np.empty(len(me.loops) * 2)
            me.uv_layers["grid"].data.foreach_get("uv", uv)
            me.uv_layers["atlas"].data.foreach_set("uv", uv)
        elif ob.name in (PREFIX + "coif", PREFIX + "mantle"):
            _open_at_the_back(ob)
        elif ob.name == PREFIX + "face":
            _edit([ob])
            bpy.ops.uv.unwrap(method="CONFORMAL", margin=0.0)
            bpy.ops.object.mode_set(mode="OBJECT")
        else:
            _edit([ob])
            bpy.ops.uv.smart_project(angle_limit=np.radians(62), island_margin=0.002, area_weight=0.3)
            bpy.ops.object.mode_set(mode="OBJECT")
        if kind == "mail":
            uv = np.empty(len(me.loops) * 2)
            me.uv_layers["atlas"].data.foreach_get("uv", uv)
            me.uv_layers["mail"].data.foreach_set("uv", uv)
            if ob.name == PREFIX + "coif":
                _round_the_head(ob)
            elif "grid" not in me.uv_layers:
                _level(ob, "mail")
        else:
            me.uv_layers["mail"].data.foreach_set("uv", np.zeros(len(me.loops) * 2))
        _scale(ob, "atlas", density(ob.name))
    _edit(obs)
    bpy.ops.uv.pack_islands(rotate=True, rotate_method="ANY", scale=True, margin_method="FRACTION", margin=0.0025,
                            shape_method="CONCAVE")
    bpy.ops.object.mode_set(mode="OBJECT")
    out = {}
    for ob in obs:
        flat, real, uv = _areas(ob, "atlas")
        out[ob.name] = (round(flat, 4), round(2048 * np.sqrt(flat / real)), round(float(uv.min()), 3), round(float(uv.max()), 3))
    return out
