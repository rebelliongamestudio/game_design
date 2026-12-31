"""The mail soldier, step 6: his parts joined to one mesh with one material, as the game wears him.
`run(TEXTURES, RINGS)`: the folder `maps.py` wrote, and the folder of the game's tile of rings (assets/3D/units/infantry).
The mesh `Mail_body` keeps the face attribute `part` (an index into its property `parts`), which the weights go by.
"""
import json
from pathlib import Path

import bpy

TILE_M = 0.155              # `mail_maps.py`: ten rings of 15.5 mm


def material(textures, rings):
    mat = bpy.data.materials.get("mail_soldier_mat") or bpy.data.materials.new("mail_soldier_mat")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    new, link = nt.nodes.new, nt.links.new

    def tex(path, data, uv, scale=None):
        im = bpy.data.images.load(str(path), check_existing=True)
        im.reload()
        im.colorspace_settings.name = "Non-Color" if data else "sRGB"
        n = new("ShaderNodeTexImage")
        n.image = im
        m = new("ShaderNodeUVMap")
        m.uv_map = uv
        if scale:
            k = new("ShaderNodeMapping")
            k.inputs["Scale"].default_value = (scale, scale, 1)
            link(m.outputs[0], k.inputs[0])
            link(k.outputs[0], n.inputs[0])
        else:
            link(m.outputs[0], n.inputs[0])
        return n

    t, r = Path(textures), Path(rings)
    base, mr = tex(t / "mail_soldier_base.png", False, "atlas"), tex(t / "mail_soldier_mr.png", True, "atlas")
    nor, mask = tex(t / "mail_soldier_n.png", True, "atlas"), tex(t / "mail_soldier_mail_mask.png", True, "atlas")
    ring = tex(r / "infantry_mail_rings.png", False, "mail", 1 / TILE_M)
    ring_n = tex(r / "infantry_mail_rings_n.png", True, "mail", 1 / TILE_M)
    out, bsdf = new("ShaderNodeOutputMaterial"), new("ShaderNodeBsdfPrincipled")
    link(bsdf.outputs[0], out.inputs[0])
    mul = new("ShaderNodeMix")
    mul.data_type, mul.blend_type = "RGBA", "MULTIPLY"
    link(mask.outputs[0], mul.inputs[0])
    link(base.outputs[0], mul.inputs[6])
    link(ring.outputs[0], mul.inputs[7])
    link(mul.outputs[2], bsdf.inputs["Base Color"])
    sep = new("ShaderNodeSeparateColor")
    link(mr.outputs[0], sep.inputs[0])
    link(sep.outputs[1], bsdf.inputs["Roughness"])
    link(sep.outputs[2], bsdf.inputs["Metallic"])
    a, b = new("ShaderNodeNormalMap"), new("ShaderNodeNormalMap")
    a.uv_map, b.uv_map = "atlas", "mail"
    link(nor.outputs[0], a.inputs["Color"])
    link(ring_n.outputs[0], b.inputs["Color"])
    mix = new("ShaderNodeMix")
    mix.data_type = "VECTOR"
    link(mask.outputs[0], mix.inputs[0])
    link(a.outputs[0], mix.inputs[4])
    link(b.outputs[0], mix.inputs[5])
    link(mix.outputs[1], bsdf.inputs["Normal"])
    return mat


def run(textures, rings):
    old = bpy.data.objects.get("Mail_body")
    if old:
        bpy.data.meshes.remove(old.data)
    lows = [o for o in bpy.data.collections["mail_low"].objects if o.name.startswith("lp_")]
    copies = []
    for k, lo in enumerate(lows):
        o = lo.copy()
        o.data = lo.data.copy()
        bpy.data.collections["mail_soldier"].objects.link(o)
        o.data.materials.clear()
        if "grid" in o.data.uv_layers:
            o.data.uv_layers.remove(o.data.uv_layers["grid"])
        o.data.attributes.new("part", "INT", "FACE").data.foreach_set("value", [k] * len(o.data.polygons))
        copies.append(o)
    names, kinds = [o.name[3:] for o in lows], [o["kind"] for o in lows]
    if bpy.context.mode != "OBJECT":
        bpy.ops.object.mode_set(mode="OBJECT")
    bpy.ops.object.select_all(action="DESELECT")
    for o in copies:
        o.select_set(True)
    bpy.context.view_layer.objects.active = copies[0]
    bpy.ops.object.join()
    body = bpy.context.view_layer.objects.active
    body.name = body.data.name = "Mail_body"
    del body["kind"]
    body["parts"], body["kinds"] = json.dumps(names), json.dumps(kinds)
    me = body.data
    me.uv_layers.active = me.uv_layers["atlas"]
    me.uv_layers["atlas"].active_render = True
    me.materials.clear()
    me.materials.append(material(textures, rings))
    for p in me.polygons:
        p.material_index = 0
    return {"tris": sum(len(p.vertices) - 2 for p in me.polygons), "verts": len(me.vertices)}
