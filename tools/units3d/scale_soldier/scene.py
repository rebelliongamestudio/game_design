"""The scale soldier's rig, the part that runs in Blender (`scale_soldier_02_rigged.blend`).

`dump(OUT.npz)`   what `rig.py` needs: him, the heavy infantry's body with its weights, the skeleton straight
`stand(OUT.npz)`  his body on that skeleton with the weights `rig.py` made: the object `Scale_soldier`
The heavy infantry's rig, body, sword, shield and clips are in the file already (collection `heavy_ref`), from
`heavy_infantry_parts/hip_shortsword_shield_falls_01.blend`.
"""
import json

import bpy
import numpy as np


def _triangles(ob):
    me, m = ob.data, np.array(ob.matrix_world)
    me.calc_loop_triangles()
    v = np.array([p.co for p in me.vertices]) @ m[:3, :3].T + m[:3, 3]
    return v, np.array([t.vertices for t in me.loop_triangles]), np.array([t.loops for t in me.loop_triangles])


def dump(out):
    rig, body, man = (bpy.data.objects[n] for n in ("rig", "Infantry_body", "Scale_body"))
    keep = [b.name for b in rig.data.bones if b.use_deform] + ["cc_weapon.l", "cc_weapon.r"]
    iv, i_f, _ = _triangles(body)
    names = {g.index: g.name for g in body.vertex_groups}
    w = np.zeros((len(iv), len(keep)))
    for v in body.data.vertices:
        for g in v.groups:
            if names[g.group] in keep:
                w[v.index, keep.index(names[g.group])] = g.weight
    mv, mf, loops = _triangles(man)
    me = man.data
    part = np.array([me.attributes["part"].data[t.polygon_index].value for t in me.loop_triangles])
    normal = np.array([n.vector for n in me.corner_normals])
    uv = np.array([x.uv for x in me.uv_layers["atlas"].data])
    np.savez(out, keep=np.array(keep), M0=np.array([rig.data.bones[n].matrix_local for n in keep]),
             tail=np.array([rig.data.bones[n].tail_local for n in keep]), iv=iv, if_=i_f, W=w, mv=mv, mf=mf, part=part,
             parts=np.array(json.loads(man["parts"])), kinds=np.array(json.loads(man["kinds"])), normal=normal[loops], atlas=uv[loops])


def stand(rigged):
    d = np.load(rigged)
    rig, src = bpy.data.objects["rig"], bpy.data.objects["Scale_body"]
    old = bpy.data.objects.get("Scale_soldier")
    if old:
        bpy.data.meshes.remove(old.data)
    ob = src.copy()
    ob.data = src.data.copy()
    ob.name = ob.data.name = "Scale_soldier"
    src.users_collection[0].objects.link(ob)
    ob.data.vertices.foreach_set("co", d["laid"].astype(np.float32).ravel())
    ob.data.update()
    for k, bone in enumerate(str(b) for b in d["bones"]):
        group = ob.vertex_groups.new(name=bone)
        for i in np.flatnonzero(d["weights"][:, k]):
            group.add([int(i)], float(d["weights"][i, k]), "REPLACE")
    ob.parent = rig
    ob.modifiers.new("rig", "ARMATURE").object = rig            # matrices blended, as the game does
    ob.hide_set(False)
    return ob
