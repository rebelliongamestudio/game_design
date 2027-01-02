"""The mail soldier's rig, the part that runs in Blender (in a copy of the cleaned file: `mail_soldier_02_rigged.blend`).

`fetch(SOURCE)`  brings in the infantry's rig, body, sword, shield and clips from a copy of its .blend
`dump(OUT.npz)`  what `rig.py` needs of both men, and what `export.py` needs of his corners
`stand(OUT.npz)` his body on that rig with the weights `rig.py` made: the object `Mail_soldier`
"""
import json

import bpy
import numpy as np

GEAR = ("Weapon", "Shield")
NOT_CLIPS = ("_retarget", "_raw", "_mocap", "_src")


def fetch(source):
    with bpy.data.libraries.load(source, link=False) as (there, here):
        here.collections = ["character1"]
        here.objects = [*GEAR, "Infantry_body"]
        here.actions = [a for a in there.actions if not a.endswith(NOT_CLIPS)]
    col = bpy.data.collections.new("infantry_ref")
    bpy.context.scene.collection.children.link(col)
    col.children.link(here.collections[0])
    for o in here.objects:
        if not o.users_collection:
            col.objects.link(o)


def _triangles(ob):
    me, m = ob.data, np.array(ob.matrix_world)
    me.calc_loop_triangles()
    v = np.array([p.co for p in me.vertices]) @ m[:3, :3].T + m[:3, 3]
    return v, np.array([t.vertices for t in me.loop_triangles]), np.array([t.loops for t in me.loop_triangles])


def dump(out):
    rig, body, mail = (bpy.data.objects[n] for n in ("rig", "Infantry_body", "Mail_body"))
    keep = [b.name for b in rig.data.bones if b.use_deform] + ["cc_weapon.l", "cc_weapon.r"]
    guard = bpy.data.actions["IDLE"]
    rig.animation_data.action, rig.animation_data.action_slot = guard, guard.slots[0]
    bpy.context.scene.frame_set(1)
    bpy.context.view_layer.update()
    iv, i_f, _ = _triangles(body)
    names = {g.index: g.name for g in body.vertex_groups}
    w = np.zeros((len(iv), len(keep)))
    for v in body.data.vertices:
        for g in v.groups:
            if names[g.group] in keep:
                w[v.index, keep.index(names[g.group])] = g.weight
    np.savez(out, keep=np.array(keep), M0=np.array([rig.data.bones[n].matrix_local for n in keep]),
             tail=np.array([rig.data.bones[n].tail_local for n in keep]), G=np.array([rig.pose.bones[n].matrix for n in keep]),
             iv=iv, if_=i_f, W=w, **corners(mail))


def corners(body):
    """A joined body, triangle by triangle: places, parts, normals and the two maps (the second only where he has mail)."""
    mv, mf, loops = _triangles(body)
    me = body.data
    part = np.array([me.attributes["part"].data[t.polygon_index].value for t in me.loop_triangles])
    normal = np.array([n.vector for n in me.corner_normals])
    uv = [np.array([x.uv for x in me.uv_layers[n if n in me.uv_layers else "atlas"].data]) for n in ("atlas", "mail")]
    return dict(mv=mv, mf=mf, part=part, parts=np.array(json.loads(body["parts"])), kinds=np.array(json.loads(body["kinds"])),
                normal=normal[loops], atlas=uv[0][loops], mail=uv[1][loops])


def stand(rigged):
    d = np.load(rigged)
    rig, src = bpy.data.objects["rig"], bpy.data.objects["Mail_body"]
    old = bpy.data.objects.get("Mail_soldier")
    if old:
        bpy.data.meshes.remove(old.data)
    ob = src.copy()
    ob.data = src.data.copy()
    ob.name = ob.data.name = "Mail_soldier"
    src.users_collection[0].objects.link(ob)
    ob.data.vertices.foreach_set("co", d["laid"].astype(np.float32).ravel())
    ob.data.update()
    for k, bone in enumerate(str(b) for b in d["bones"]):
        group = ob.vertex_groups.new(name=bone)
        for i in np.flatnonzero(d["weights"][:, k]):
            group.add([int(i)], float(d["weights"][i, k]), "REPLACE")
    ob.parent = rig
    m = ob.modifiers.new("rig", "ARMATURE")
    m.object = rig                                              # matrices blended, as the game does
    src.hide_viewport = src.hide_render = True
    return ob
