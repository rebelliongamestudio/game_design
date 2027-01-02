"""The mail soldier, step 1: the import's parts at the game's height, without the faces nobody can see.

Run in the Blender that holds the import (`exec` this file, then `run()`); it works on copies of the parts
`tripo_part_0` to `tripo_part_43` and never touches them.
Each part becomes `t_NN`: scaled by SCALE, its transform applied. A face is kept where a ray from it leaves the
figure without a hit, and within MARGIN of such a face, since cloth and plates shift when he moves.
"""
import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

SCALE = 1.87                # the import is 0.981 high; at this scale his joints stand where the infantry's do
PARTS = 44
MARGIN = 0.022              # metres round a visible face that stay
COARSE = 900                # faces a part is judged on
DIRECTIONS = 96
SPECK = 0.03


def _directions(n):
    i = np.arange(n) + 0.5
    z = 1 - 2 * i / n
    a = np.pi * (1 + 5 ** 0.5) * i
    r = np.sqrt(1 - z * z)
    return [Vector(v) for v in np.stack([r * np.cos(a), r * np.sin(a), z], 1)]


def _mesh_arrays(me):
    v = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get("co", v)
    me.calc_loop_triangles()
    f = np.empty(len(me.loop_triangles) * 3, int)
    me.loop_triangles.foreach_get("vertices", f)
    return v.reshape(-1, 3), f.reshape(-1, 3)


def _coarse(ob, faces):
    m = ob.modifiers.new("c", "DECIMATE")
    m.ratio = min(1.0, faces / len(ob.data.polygons))
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
    ob.modifiers.remove(m)
    out = _mesh_arrays(me)
    bpy.data.meshes.remove(me)
    return out


def _despeckle(bm, drop):
    """A patch that is SPECK of its part or less goes with what is round it: no pinholes, no crumbs."""
    for state in (True, False):
        done = np.zeros(len(drop), bool)
        for seed in np.flatnonzero(drop == state):
            if done[seed]:
                continue
            done[seed] = True
            patch, stack = [seed], [seed]
            while stack:
                for e in bm.faces[stack.pop()].edges:
                    for g in e.link_faces:
                        if not done[g.index] and drop[g.index] == state:
                            done[g.index] = True
                            patch.append(g.index)
                            stack.append(g.index)
            if len(patch) < SPECK * len(drop):
                drop[patch] = not state


def run(work="mail_soldier", into="mail_trimmed", source="tripo_part_%d", trimmed="t_%02d", count=PARTS, scale=SCALE):
    """`count` parts named `source` become `trimmed`, in the collection `into` of `work`."""
    col = bpy.data.collections.get(into) or bpy.data.collections.new(into)
    if col.name not in [c.name for c in bpy.data.collections[work].children]:
        bpy.data.collections[work].children.link(col)
    for o in list(col.objects):
        bpy.data.meshes.remove(o.data)
    parts = []
    for i in range(count):
        src = bpy.data.objects[source % i]
        me = src.data.copy()
        me.transform(src.matrix_world)
        me.transform(Matrix.Scale(scale, 4))
        ob = bpy.data.objects.new(trimmed % i, me)
        col.objects.link(ob)
        parts.append(ob)
    bpy.context.view_layer.update()
    coarse = [_coarse(o, max(COARSE, len(o.data.polygons) * 0.03)) for o in parts]
    base = np.cumsum([0] + [len(c[0]) for c in coarse])
    v = np.concatenate([c[0] for c in coarse])
    f = np.concatenate([c[1] + b for c, b in zip(coarse, base)])
    tree = BVHTree.FromPolygons([Vector(p) for p in v], f.tolist())
    dirs = _directions(DIRECTIONS)
    report = {}
    for i, (ob, (cv, cf)) in enumerate(zip(parts, coarse)):
        tri = cv[cf]
        mid = tri.mean(1)
        n = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
        n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)
        seen = np.zeros(len(cf), bool)
        for k in range(len(cf)):
            nk = Vector(n[k])
            start = Vector(mid[k]) + nk * 0.0015
            for d in dirs:
                if d.dot(nk) > 0.1 and tree.ray_cast(start, d)[0] is None:
                    seen[k] = True
                    break
        hv, hf = _mesh_arrays(ob.data)
        hm = hv[hf].mean(1)
        kd = KDTree(int(seen.sum()))
        for j, p in enumerate(mid[seen]):
            kd.insert(Vector(p), j)
        kd.balance()
        near = mid[seen]
        nn = n[seen]
        polys = ob.data.polygons
        hn = np.empty(len(polys) * 3)
        polys.foreach_get("normal", hn)
        hn = hn.reshape(-1, 3)
        drop = np.zeros(len(hm), bool)
        for j in range(len(hm)):
            drop[j] = not any(np.dot(hn[j], nn[q]) > 0.2 for _, q, dist in kd.find_n(Vector(hm[j]), 6) if dist < MARGIN)
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        bm.faces.ensure_lookup_table()
        _despeckle(bm, drop)
        bmesh.ops.delete(bm, geom=[bm.faces[j] for j in np.flatnonzero(drop)], context="FACES")
        bm.to_mesh(ob.data)
        bm.free()
        report[ob.name] = (len(hm), int((~drop).sum()))
    return report
