"""The mail soldier, step 4: his maps, from the import's colour and shape onto the atlas. After `unwrap.py`,
in the same Blender: `run(FOLDER)`; then `maps.py FOLDER` outside it.

Writes FOLDER/raw_base.png, raw_normal.png (OpenGL), raw_ao.png and `faces.npz` (each triangle's corners in the atlas,
its part and its place on the man), from which `maps.py` knows what every texel is.
Each part is baked from its own part of the import only, so no neighbour throws its colour on it.
"""
import bpy
import numpy as np
from pathlib import Path

SIZE = 4096
# Whose parts: another man sets his own. The low parts' collection and prefix, the trimmed import's names, count, material.
LOW, PREFIX, TRIMMED, COUNT, MATERIAL = "mail_low", "lp_", "t_%02d", 44, "Material.001"
HIGH = {"sleeve_l": (3,), "sleeve_r": (2,), "hose_l": (8, 26), "hose_r": (7, 25), "skirt": (0,), "belt": (20,),
        "belt_tail": (23,), "vambrace_l": (15,), "vambrace_r": (16,), "greave_l": (9,), "greave_r": (14,),
        "hem": (5, 24), "jacket": (1,), "mantle": (6,), "coif": (4,), "face": (27,), "helmet": (17,),
        "buckle": (20,), "hand_l": (11,), "hand_r": (13,),
        "knee_l": (21,), "knee_r": (22,), "shoe_l": (12,), "shoe_r": (10,), "toggles": (38, 39, 40, 41, 42, 43)}
REACH = {"hem": 0.02, "skirt": 0.02, "belt": 0.012, "buckle": 0.006, "face": 0.008, "hand_l": 0.006, "hand_r": 0.006,
         "toggles": 0.006}


def _image(name, float_=False, data=False, size=SIZE):
    im = bpy.data.images.get(name)
    if im:
        bpy.data.images.remove(im)
    im = bpy.data.images.new(name, size, size, alpha=True, float_buffer=float_, is_data=data)
    im.generated_color = (0, 0, 0, 0)
    return im


def _target(ob, image):
    mat = bpy.data.materials.get("mail_bake") or bpy.data.materials.new("mail_bake")
    mat.use_nodes = True
    node = mat.node_tree.nodes.get("target") or mat.node_tree.nodes.new("ShaderNodeTexImage")
    node.name = "target"
    node.image = image
    mat.node_tree.nodes.active = node
    if not ob.data.materials:
        ob.data.materials.append(mat)
    ob.data.materials[0] = mat


def _colour_only():
    """The import's colour given off as light, so that the bake reads it as it is."""
    mat = bpy.data.materials.get(MATERIAL + "_colour")
    if mat is None:
        src = bpy.data.materials[MATERIAL]
        mat = src.copy()
        mat.name = MATERIAL + "_colour"
        nt = mat.node_tree
        bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
        light = nt.nodes.new("ShaderNodeEmission")
        nt.links.new(bsdf.inputs["Base Color"].links[0].from_socket, light.inputs["Color"])
        nt.links.new(light.outputs[0], out.inputs["Surface"])
    return mat


def _shape_only():
    """The import's shape without its own relief map, whose steps from patch to patch look like stains on cloth."""
    mat = bpy.data.materials.get("mail_shape") or bpy.data.materials.new("mail_shape")
    mat.use_nodes = True
    return mat


def _bake(kind, image, folder, name):
    sc = bpy.context.scene
    lows = [o for o in bpy.data.collections[LOW].objects if o.name.startswith(PREFIX)]
    col = _colour_only()
    for lo in lows:
        ids = HIGH.get(lo.name[len(PREFIX):])
        if not ids:
            continue
        highs = [bpy.data.objects[TRIMMED % i] for i in ids]
        for h in highs:
            h.data.materials[0] = col if kind == "EMIT" else _shape_only()
        _target(lo, image)
        lo.data.uv_layers.active = lo.data.uv_layers["atlas"]
        bpy.ops.object.select_all(action="DESELECT")
        for h in highs:
            h.select_set(True)
        lo.select_set(True)
        bpy.context.view_layer.objects.active = lo
        r = REACH.get(lo.name[len(PREFIX):], 0.012)
        bpy.ops.object.bake(type=kind, use_selected_to_active=True, cage_extrusion=r, max_ray_distance=2.2 * r,
                            margin=0, use_clear=False, normal_space="TANGENT", normal_g="POS_Y")
    for i in range(COUNT):
        bpy.data.objects[TRIMMED % i].data.materials[0] = bpy.data.materials[MATERIAL]
    _save(image, folder / name)


def _save(image, path):
    image.filepath_raw = str(path)
    image.file_format = "PNG"
    image.save()


def _ao(folder):
    image = _image("mail_ao", data=True, size=SIZE // 2)      # soft by nature: half the size is enough
    lows = [o for o in bpy.data.collections[LOW].objects if o.name.startswith(PREFIX)]
    for lo in lows:
        _target(lo, image)
        lo.data.uv_layers.active = lo.data.uv_layers["atlas"]
    for lo in lows:
        bpy.ops.object.select_all(action="DESELECT")
        lo.select_set(True)
        bpy.context.view_layer.objects.active = lo
        bpy.ops.object.bake(type="AO", margin=0, use_clear=False)
    _save(image, folder / "raw_ao.png")


def _faces(folder):
    uv, part, co, no, names, kinds = [], [], [], [], [], []
    for k, lo in enumerate(o for o in bpy.data.collections[LOW].objects if o.name.startswith(PREFIX)):
        me = lo.data
        me.calc_loop_triangles()
        layer = me.uv_layers["atlas"].data
        names.append(lo.name[len(PREFIX):])
        kinds.append(lo["kind"])
        for t in me.loop_triangles:
            uv.append([list(layer[i].uv) for i in t.loops])
            co.append([list(me.vertices[i].co) for i in t.vertices])
            no.append(list(t.normal))
            part.append(k)
    np.savez(folder / "faces.npz", uv=np.array(uv, np.float32), part=np.array(part, np.int16),
             co=np.array(co, np.float32), normal=np.array(no, np.float32), names=np.array(names), kinds=np.array(kinds))


def run(folder, what=("base", "normal", "ao")):
    folder = Path(folder)
    folder.mkdir(parents=True, exist_ok=True)
    sc = bpy.context.scene
    keep = sc.render.engine
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.use_denoising = False
    hidden = [o for o in sc.objects if o.type == "MESH" and not o.hide_render]
    try:
        for o in hidden:
            if not (o.name.startswith(PREFIX) or o.name.startswith(TRIMMED.split("%")[0])):
                o.hide_render = True
        sc.cycles.samples = 4
        if "base" in what:
            _bake("EMIT", _image("mail_base"), folder, "raw_base.png")
        if "normal" in what:
            _bake("NORMAL", _image("mail_normal", data=True), folder, "raw_normal.png")
        if "ao" in what:
            for i in range(COUNT):
                bpy.data.objects[TRIMMED % i].hide_render = True
            sc.cycles.samples = 16
            _ao(folder)
        _faces(folder)
    finally:
        for o in hidden:
            o.hide_render = False
        sc.render.engine = keep
