"""The scale soldier, step 2: his UVs, one square for all parts. After `build.py`, in the same Blender: `run(REPO)`.
A part's share grows with DENSITY: the face is seen from nearest, the scales need more than cloth."""
import importlib.util

import bmesh
import bpy
import numpy as np

DENSITY = {"face": 2.0, "beard": 1.5, "hand": 1.15, "helmet": 1.1, "visor": 1.0, "torso": 1.1, "sleeve": 1.1, "skirt": 1.1,
           "collar": 1.1, "buckle": 1.2, "bootstrap": 0.9, "hose": 0.6, "neck": 0.6, "undersleeve": 0.85, "hem": 0.8}
SHARP = {"scale": 60, "cloth": 60, "hose": 80, "leather": 45}


def run(repo):
    spec = importlib.util.spec_from_file_location("mail_unwrap", repo + "/tools/units3d/mail_soldier/unwrap.py")
    u = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(u)
    obs = [o for o in bpy.data.collections["scale_low"].objects if o.name.startswith("lp_")]
    for ob in obs:
        ob.hide_set(False)
        me, kind = ob.data, ob["kind"]
        me.materials.clear()
        grid = "grid" in me.uv_layers
        if grid:
            bm = bmesh.new()
            bm.from_mesh(me)
            for f in bm.faces:
                f.smooth = True
            for e in bm.edges:
                e.smooth = not (len(e.link_faces) == 2 and e.calc_face_angle(0.0) > np.radians(SHARP[kind]))
            bm.to_mesh(me)
            bm.free()
        if "atlas" in me.uv_layers:
            me.uv_layers.remove(me.uv_layers["atlas"])
        me.uv_layers.new(name="atlas")
        me.uv_layers.active = me.uv_layers["atlas"]
        if grid:
            uv = np.empty(len(me.loops) * 2)
            me.uv_layers["grid"].data.foreach_get("uv", uv)
            me.uv_layers["atlas"].data.foreach_set("uv", uv)
        elif ob.name == "lp_face":
            u._edit([ob])
            bpy.ops.uv.unwrap(method="CONFORMAL", margin=0.0)
            bpy.ops.object.mode_set(mode="OBJECT")
        else:
            u._edit([ob])
            bpy.ops.uv.smart_project(angle_limit=np.radians(62), island_margin=0.002, area_weight=0.3)
            bpy.ops.object.mode_set(mode="OBJECT")
        u._scale(ob, "atlas", next((v for k, v in DENSITY.items() if ob.name[3:].startswith(k)), 0.9))
    u._edit(obs)
    bpy.ops.uv.pack_islands(rotate=True, rotate_method="ANY", scale=True, margin_method="FRACTION", margin=0.0022,
                            shape_method="CONCAVE")
    bpy.ops.object.mode_set(mode="OBJECT")
    out = {}
    for ob in obs:
        flat, real, uv = u._areas(ob, "atlas")
        out[ob.name] = (round(2048 * np.sqrt(flat / real)), round(float(uv.min()), 3), round(float(uv.max()), 3))
    return out
