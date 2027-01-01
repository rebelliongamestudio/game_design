"""The scale soldier, step 5: his parts joined to one mesh with one material: `run(TEXTURES)`, in the same Blender.
The mesh `Scale_body` keeps the face attribute `part` (an index into its property `parts`), which the weights go by."""
import json
from pathlib import Path

import bpy


def material(textures):
    mat = bpy.data.materials.get("scale_soldier_mat") or bpy.data.materials.new("scale_soldier_mat")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()

    def tex(name, data):
        im = bpy.data.images.load(str(Path(textures) / name), check_existing=True)
        im.reload()
        im.colorspace_settings.name = "Non-Color" if data else "sRGB"
        node = nt.nodes.new("ShaderNodeTexImage")
        node.image = im
        return node.outputs[0]

    out, bsdf = nt.nodes.new("ShaderNodeOutputMaterial"), nt.nodes.new("ShaderNodeBsdfPrincipled")
    sep, nor = nt.nodes.new("ShaderNodeSeparateColor"), nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(bsdf.outputs[0], out.inputs[0])
    nt.links.new(tex("scale_soldier_base.png", False), bsdf.inputs["Base Color"])
    nt.links.new(tex("scale_soldier_mr.png", True), sep.inputs[0])
    nt.links.new(sep.outputs[1], bsdf.inputs["Roughness"])
    nt.links.new(sep.outputs[2], bsdf.inputs["Metallic"])
    nt.links.new(tex("scale_soldier_n.png", True), nor.inputs["Color"])
    nt.links.new(nor.outputs[0], bsdf.inputs["Normal"])
    return mat


def run(textures):
    old = bpy.data.objects.get("Scale_body")
    if old:
        bpy.data.meshes.remove(old.data)
    lows = [o for o in bpy.data.collections["scale_low"].objects if o.name.startswith("lp_")]
    copies = []
    for k, lo in enumerate(lows):
        o = lo.copy()
        o.data = lo.data.copy()
        bpy.context.scene.collection.objects.link(o)
        o.hide_set(False)
        o.data.materials.clear()
        if "grid" in o.data.uv_layers:
            o.data.uv_layers.remove(o.data.uv_layers["grid"])
        o.data.attributes.new("part", "INT", "FACE").data.foreach_set("value", [k] * len(o.data.polygons))
        copies.append(o)
    bpy.ops.object.select_all(action="DESELECT")
    for o in copies:
        o.select_set(True)
    bpy.context.view_layer.objects.active = copies[0]
    bpy.ops.object.join()
    body = bpy.context.view_layer.objects.active
    body.name = body.data.name = "Scale_body"
    body["parts"], body["kinds"] = json.dumps([o.name[3:] for o in lows]), json.dumps([o["kind"] for o in lows])
    me = body.data
    me.materials.clear()
    me.materials.append(material(textures))
    me.polygons.foreach_set("material_index", [0] * len(me.polygons))
    return {"tris": sum(len(p.vertices) - 2 for p in me.polygons), "verts": len(me.vertices)}
