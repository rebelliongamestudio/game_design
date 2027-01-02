"""Step 5 for both men: the parts joined to one mesh, `<key>_body`, with one material; the right arm and leg are the left
ones' mirror, on the same place in the atlas. After `maps.py`, in Blender: `run("lamellar", TEXTURES)`.
`dump("lamellar", MAIL_RIG_IN.npz, OUT.npz)` then writes what `rig.py` needs: him, and the infantry's skeleton and body as
`mail_soldier/scene.py` once dumped them for the mail soldier.
The mesh keeps the face attribute `part`, an index into its property `parts`, which `rig.py` goes by.
"""
import json
from pathlib import Path

import bmesh
import bpy
import numpy as np

from body import HERE, module
from source import Man


def material(man, textures):
    name = man.work + "_mat"
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    new, link = nt.nodes.new, nt.links.new

    def tex(suffix, data):
        im = bpy.data.images.load(str(Path(textures) / (man.work + suffix)), check_existing=True)
        im.reload()
        im.colorspace_settings.name = "Non-Color" if data else "sRGB"
        node = new("ShaderNodeTexImage")
        node.image = im
        return node

    base, mr, nor = tex("_base.png", False), tex("_mr.png", True), tex("_n.png", True)
    out, bsdf = new("ShaderNodeOutputMaterial"), new("ShaderNodeBsdfPrincipled")
    link(bsdf.outputs[0], out.inputs[0])
    link(base.outputs[0], bsdf.inputs["Base Color"])
    sep = new("ShaderNodeSeparateColor")
    link(mr.outputs[0], sep.inputs[0])
    link(sep.outputs[1], bsdf.inputs["Roughness"])
    link(sep.outputs[2], bsdf.inputs["Metallic"])
    bump = new("ShaderNodeNormalMap")
    bump.uv_map = "atlas"
    link(nor.outputs[0], bump.inputs["Color"])
    link(bump.outputs[0], bsdf.inputs["Normal"])
    return mat


def run(name, textures):
    man = Man(name)
    old = bpy.data.objects.get(man.key + "_body")
    if old:
        bpy.data.meshes.remove(old.data)
    prefix, copies, names, kinds = man.key + "_lp_", [], [], []
    for lo in bpy.data.collections[man.key + "_low"].objects:
        own = lo.name[len(prefix):]
        sides = (own, own.replace("_l", "_r", 1)) if "_l" in own else (own,)
        for side in sides:
            o = lo.copy()
            o.data = lo.data.copy()
            o.location = (0, 0, 0)
            bpy.data.collections[man.work].objects.link(o)
            o.data.materials.clear()
            if side != own:
                # the mirror turns every face over; its corners' normals are made anew from the same hard edges
                if "custom_normal" in o.data.attributes:
                    o.data.attributes.remove(o.data.attributes["custom_normal"])
                bm = bmesh.new()
                bm.from_mesh(o.data)
                for v in bm.verts:
                    v.co.x = -v.co.x
                bmesh.ops.reverse_faces(bm, faces=bm.faces)
                bm.to_mesh(o.data)
                bm.free()
            if "grid" in o.data.uv_layers:
                o.data.uv_layers.remove(o.data.uv_layers["grid"])
            o.data.attributes.new("part", "INT", "FACE").data.foreach_set("value", [len(names)] * len(o.data.polygons))
            names.append(side), kinds.append(lo["kind"]), copies.append(o)
    bpy.context.view_layer.update()
    bpy.ops.object.select_all(action="DESELECT")
    for o in copies:
        o.select_set(True)
    bpy.context.view_layer.objects.active = copies[0]
    bpy.ops.object.join()
    body = bpy.context.view_layer.objects.active
    body.name = body.data.name = man.key + "_body"
    body["parts"], body["kinds"] = json.dumps(names), json.dumps(kinds)
    me = body.data
    me.uv_layers.active = me.uv_layers["atlas"]
    me.uv_layers["atlas"].active_render = True
    me.materials.clear()
    me.materials.append(material(man, textures))
    for p in me.polygons:
        p.material_index = 0
    return {"tris": sum(len(p.vertices) - 2 for p in me.polygons), "verts": len(me.vertices)}


def dump(name, infantry, out):
    scene = module("mail_scene", HERE.parent / "mail_soldier" / "scene.py")
    body = bpy.data.objects[Man(name).key + "_body"]
    at, body.location = body.location.copy(), (0, 0, 0)
    bpy.context.view_layer.update()
    d = np.load(infantry)
    np.savez(out, **{k: d[k] for k in ("keep", "M0", "tail", "G", "iv", "if_", "W")}, **scene.corners(body))
    body.location = at
