"""The mail hood's own map in metres, for the scene's repeating tile of rings (`infantry_arp/mail_maps.py`).

  Blender -b --factory-startup --python tools/units3d/militia_cloth/hood.py -- FIT.npz OUT.npz
FIT.npz is `fit.py`'s. Writes `uv`, the hood's faces x 3 corners x 2, in the order those faces have in FIT.npz.
On the atlas the whole hood is 130 texels wide, too few for a ring. Here it is cut down the back and at its lower edge
and laid flat with the least stretch, so a ring is as large at the shoulder as at the neck; up on the man is up in the
map, as it leaves the front. The underside is a piece of its own.
"""
import sys
from pathlib import Path

import bmesh
import bpy
import numpy as np

HOOD = 8                                        # the import's part (`fit.py`)
DOWN = -0.35                                    # faces that look down more than this are the underside
CAP = 0.052                                     # nearer the middle than this the shell is closed, inside the helmet


def main(fitted, out):
    d = np.load(fitted)
    f = d["f"][d["part"] == HOOD]
    ids, f = np.unique(f, return_inverse=True)
    f, v = f.reshape(-1, 3), d["v"][ids]
    me = bpy.data.meshes.new("hood")
    me.from_pydata(v.tolist(), [], f.tolist())
    assert len(me.polygons) == len(f)
    ob = bpy.data.objects.new("hood", me)
    bpy.context.collection.objects.link(ob)
    bm = bmesh.new()
    bm.from_mesh(me)

    def piece(face):
        c = face.calc_center_median()
        if face.normal.z < DOWN and c.z < 1.46:
            return 1
        return 2 if np.hypot(c.x, c.y - 0.02) < CAP and c.z > 1.44 else 0

    kind = {face.index: piece(face) for face in bm.faces}
    for e in bm.edges:
        a, b = (x.co for x in e.verts)
        cut = (a.x > 0) != (b.x > 0) and (a.y + b.y) / 2 > 0.04
        e.seam = cut or len({kind[x.index] for x in e.link_faces}) > 1
    group = np.full(len(f), -1)                                  # the pieces the cuts leave
    for face in bm.faces:
        todo = [face] if group[face.index] < 0 else []
        while todo:
            x = todo.pop()
            if group[x.index] < 0:
                group[x.index] = face.index
                todo += [y for e in x.edges if not e.seam for y in e.link_faces]
    bm.to_mesh(me)
    bm.free()
    me.uv_layers.new(name="mail")
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.unwrap(method="MINIMUM_STRETCH", margin=0.0)
    bpy.ops.object.mode_set(mode="OBJECT")
    uv = np.empty(len(me.loops) * 2)
    me.uv_layers["mail"].data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 3, 2)
    p = v[f]
    area = np.linalg.norm(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), axis=1) / 2
    e1, e2 = uv[:, 1] - uv[:, 0], uv[:, 2] - uv[:, 0]
    flat = (e1[:, 0] * e2[:, 1] - e1[:, 1] * e2[:, 0]) / 2
    assert flat[area > 1e-6].min() > -1e-9 or (flat < 0).mean() < 0.02, "the map folds over"
    for g in np.unique(group):
        me_ = group == g
        if np.abs(flat[me_]).sum() < 1e-12:                      # a sliver without a map of its own
            uv[me_] = p[me_][..., :2]
            continue
        q = uv[me_] * np.sqrt(area[me_].sum() / np.abs(flat[me_]).sum())
        m = np.stack([q[:, 1] - q[:, 0], q[:, 2] - q[:, 0]], 1)
        rise = np.stack([p[me_, 1, 2] - p[me_, 0, 2], p[me_, 2, 2] - p[me_, 0, 2]], 1)
        ok = np.abs(np.linalg.det(m)) > 1e-10
        up = (np.linalg.solve(m[ok], rise[ok][..., None])[..., 0] * area[me_][ok][:, None]).sum(0)
        a = np.pi / 2 - np.arctan2(up[1], up[0]) if np.linalg.norm(up) > 0 else 0.0
        uv[me_] = q @ np.array([[np.cos(a), np.sin(a)], [-np.sin(a), np.cos(a)]])
    e1, e2 = uv[:, 1] - uv[:, 0], uv[:, 2] - uv[:, 0]
    size = np.sqrt(np.abs(e1[:, 0] * e2[:, 1] - e1[:, 1] * e2[:, 0]) / 2 / np.maximum(area, 1e-12))
    big = (area > 2e-5) & (group == np.bincount(group).argmax())
    print("HOOD pieces", sorted(np.unique(group, return_counts=True)[1])[::-1], "a ring's size against true, 5th to 95th percentile:",
          np.percentile(size[big], [5, 50, 95]).round(2), "folded:", int((flat < 0).sum()))
    np.savez(out, uv=uv)


if __name__ == "__main__":
    main(*sys.argv[sys.argv.index("--") + 1:][:2])
