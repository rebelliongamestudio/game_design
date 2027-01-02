"""A man's body and his skeleton at rest, out of his .blend (run in Blender, nothing is saved):

  Blender -b -y --factory-startup SOURCE.blend --python tools/units3d/militia_cloth/dump.py -- BODY OUT.npz
"""
import sys

import bpy
import numpy as np


def main(body, out):
    rig, ob = bpy.data.objects["rig"], bpy.data.objects[body]
    keep = [b.name for b in rig.data.bones if b.use_deform] + ["cc_weapon.l", "cc_weapon.r"]
    me, m = ob.data, np.array(ob.matrix_world)
    me.calc_loop_triangles()
    names = {g.index: g.name for g in ob.vertex_groups}
    w = np.zeros((len(me.vertices), len(keep)))
    for v in me.vertices:
        for g in v.groups:
            if names[g.group] in keep:
                w[v.index, keep.index(names[g.group])] = g.weight
    loops = np.array([t.loops for t in me.loop_triangles])
    part = me.attributes.get("part")
    np.savez(out, bones=np.array(keep), rest=np.array([rig.data.bones[n].matrix_local for n in keep]),
             tail=np.array([rig.data.bones[n].tail_local for n in keep]), w=w,
             v=np.array([v.co for v in me.vertices]) @ m[:3, :3].T + m[:3, 3],
             f=np.array([t.vertices for t in me.loop_triangles]),
             part=np.array([part.data[t.polygon_index].value if part else 0 for t in me.loop_triangles]),
             normal=np.array([n.vector for n in me.corner_normals])[loops],
             uv=np.array([x.uv for x in me.uv_layers.active.data])[loops])


main(*sys.argv[sys.argv.index("--") + 1:])
