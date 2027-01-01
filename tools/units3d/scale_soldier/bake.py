"""The scale soldier, step 3: colour, relief and shadow from the import onto the atlas. After `unwrap.py`, in the same
Blender: `run(REPO, FOLDER)`; then `maps.py FOLDER` outside it. It is `../mail_soldier/bake.py` with his parts."""
import importlib.util
from pathlib import Path

import bpy

HIGH = {"torso": (0, 2, 25, 40, 45), "helmet": (8, 36), "visor": (11, 22, 34), "face": (33,), "beard": (39, 51), "neck": (20,),
        "collar": (21, 30), "hand_l": (16,), "hand_r": (17,), "bracer_l": (27, 38), "bracer_r": (23, 35), "knee_l": (29,),
        "knee_r": (28,), "boot_l": (12,), "boot_r": (10,), "shoe_l": (13,), "shoe_r": (15,), "buckle": (42, 41),
        "sleeve_l": (4,), "sleeve_r": (3,), "undersleeve_l": (18,), "undersleeve_r": (19,), "hose_l": (9, 31),
        "hose_r": (14, 37), "skirt": (1, 5, 6), "hem": (7,), "belt": (26,), "kneestrap_l": (48, 50), "kneestrap_r": (32,),
        "bootstrap_l_46": (46,), "bootstrap_l_47": (47,)}
REACH = {"face": 0.006, "beard": 0.006, "hand_l": 0.005, "hand_r": 0.005, "visor": 0.005, "buckle": 0.005, "collar": 0.006,
         "bracer_l": 0.006, "bracer_r": 0.006, "torso": 0.014, "skirt": 0.014, "bootstrap_l_46": 0.004, "bootstrap_l_47": 0.004}


def run(repo, folder, what=("base", "normal", "ao")):
    spec = importlib.util.spec_from_file_location("mail_bake", repo + "/tools/units3d/mail_soldier/bake.py")
    k = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(k)
    folder = Path(folder)
    folder.mkdir(parents=True, exist_ok=True)
    lows = [o for o in bpy.data.collections["scale_low"].objects if o.name.startswith("lp_")]
    highs = {i: bpy.data.objects["h_%02d" % i] for i in range(53)}
    shown = {o: (o.hide_get(), o.hide_render) for o in bpy.context.scene.objects}
    sc = bpy.context.scene
    engine = sc.render.engine
    sc.render.engine = "CYCLES"
    sc.cycles.device, sc.cycles.use_denoising = "CPU", False
    try:
        for o in shown:
            o.hide_render = o not in lows and o not in highs.values()
            if o in lows or o in highs.values():
                o.hide_set(False)
        for kind, name in (("EMIT", "base"), ("NORMAL", "normal")):
            if name not in what:
                continue
            image = k._image("scale_" + name, data=kind == "NORMAL")
            sc.cycles.samples = 1 if kind == "EMIT" else 4
            mat = k._colour_only() if kind == "EMIT" else k._shape_only()
            for lo in lows:
                own = [highs[i] for i in HIGH.get(lo.name[3:], ())]
                if not own:
                    continue
                for h in own:
                    h.data.materials[0] = mat
                k._target(lo, image)
                lo.data.uv_layers.active = lo.data.uv_layers["atlas"]
                bpy.ops.object.select_all(action="DESELECT")
                for h in own + [lo]:
                    h.select_set(True)
                bpy.context.view_layer.objects.active = lo
                r = REACH.get(lo.name[3:], 0.011)
                bpy.ops.object.bake(type=kind, use_selected_to_active=True, cage_extrusion=r, max_ray_distance=2.2 * r,
                                    margin=0, use_clear=False, normal_space="TANGENT", normal_g="POS_Y")
                for h in own:
                    h.data.materials[0] = bpy.data.materials["Material.001"]
            k._save(image, folder / ("raw_%s.png" % name))
        for h in highs.values():
            h.hide_render = True
        if "ao" in what:
            image = k._image("scale_ao", data=True, size=k.SIZE // 2)
            sc.cycles.samples = 16
            for lo in lows:
                k._target(lo, image)
                lo.data.uv_layers.active = lo.data.uv_layers["atlas"]
            for lo in lows:
                bpy.ops.object.select_all(action="DESELECT")
                lo.select_set(True)
                bpy.context.view_layer.objects.active = lo
                bpy.ops.object.bake(type="AO", margin=0, use_clear=False)
            k._save(image, folder / "raw_ao.png")
        _faces(folder, lows)
    finally:
        sc.render.engine = engine
        for o, (hid, render) in shown.items():
            o.hide_set(hid)
            o.hide_render = render


def _faces(folder, lows):
    import numpy as np
    uv, part, co = [], [], []
    for k, lo in enumerate(lows):
        me = lo.data
        me.calc_loop_triangles()
        layer = me.uv_layers["atlas"].data
        for t in me.loop_triangles:
            uv.append([list(layer[i].uv) for i in t.loops])
            co.append([list(me.vertices[i].co) for i in t.vertices])
            part.append(k)
    np.savez(folder / "faces.npz", uv=np.array(uv, np.float32), part=np.array(part, np.int16), co=np.array(co, np.float32),
             names=np.array([lo.name[3:] for lo in lows]), kinds=np.array([lo["kind"] for lo in lows]))
