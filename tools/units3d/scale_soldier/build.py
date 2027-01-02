"""The scale soldier, step 1: his game mesh, part by part, in the import's own pose at the game's height.

Run in the Blender that holds the import (`tripo_part_0` to `tripo_part_52`, never touched): `run(REPO, KIT)` with the
repository's folder and the path of the decimation kit (`decikit.py`).
What bends (sleeves, hose, the coat's skirt, the tunic's hem) is laid as grids of quads on the import's outer surface
with the tools of `../mail_soldier/build.py`; the rest is the import's parts without the faces nobody can see, each
reduced to its own budget and held to the kit's audit. The scales are baked, not modelled.
Each object `lp_<name>` carries its material class in the property `kind`; `h_NN` are the parts at the game's height,
which the maps are baked from.
"""
import importlib.util

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

SCALE = 1.84                # the import is 0.98 high; at this scale his joints stand where the heavy infantry's do
PARTS = 53
# name: (parts, triangles, kind, crease angle, voxel in metres: the parts become one skin, times it is smoothed)
REDUCED = {
    "torso": ((0, 2, 25, 40, 45), 2250, "scale", 54, 0.005, 14), "helmet": ((8, 36), 1150, "plate", 34, 0.0022, 2),
    "visor": ((11, 22, 34), 820, "plate", 34, 0.0014, 1), "face": ((33,), 700, "skin", 54, 0, 0),
    "beard": ((39, 51), 440, "hair", 54, 0.0013, 0), "neck": ((20,), 260, "skin", 54, 0.004, 2),
    "collar": ((21, 30), 640, "cloth", 54, 0.0014, 1), "hand_l": ((16,), 700, "skin", 54, 0, 0),
    "hand_r": ((17,), 700, "skin", 54, 0, 0), "bracer_l": ((27, 38), 560, "bracer", 38, 0.0014, 1),
    "bracer_r": ((23, 35), 560, "bracer", 38, 0.0014, 1), "knee_l": ((29,), 300, "plate", 38, 0, 1),
    "knee_r": ((28,), 300, "plate", 38, 0, 1), "boot_l": ((12,), 560, "plate", 36, 0.002, 3),
    "boot_r": ((10,), 560, "plate", 36, 0.002, 3), "shoe_l": ((13,), 540, "plate", 38, 0, 1),
    "shoe_r": ((15,), 540, "plate", 38, 0, 1), "buckle": ((42, 41), 300, "leather", 40, 0, 0),
}
# What lies past a plane goes: the coat under the belt, the wrists deep in the bracers.
CUT = {"torso": [((0, 0, 1.066), (0, 0, -1))], "hand_l": [((0.668, 0, 0), (-1, 0, 0))],
       "hand_r": [((-0.668, 0, 0), (1, 0, 0))], "neck": [((0, 0, 1.40), (0, 0, -1))]}
MIDDLE = 14000              # triangles a part is judged and trimmed at
DIRECTIONS = 96
MARGIN = 0.020              # metres round a visible face that stay, since cloth and plates shift when he moves
DEV, DEV_MAX = 0.0022, 0.009    # metres, the audit's limits; the scales stand 3 mm proud and are baked
AXIS = Vector((0.0, 0.022, 0.0))
SOLE = 16                   # points round a sleeve and a leg
KNEE = (0.425, 0.590)       # between these heights the hose is laid from one ring to the other
COLUMNS = 39                # round the skirts, from one edge of the front slit to the other
COLLECTION = "scale_low"
b = None                    # ../mail_soldier/build.py


def _collection():
    col = bpy.data.collections.get(COLLECTION)
    if col is None:
        col = bpy.data.collections.new(COLLECTION)
        bpy.context.scene.collection.children.link(col)
    return col


def _load(path, name):
    spec = importlib.util.spec_from_file_location(name, path)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


def highs():
    """The import's parts at the game's height."""
    col = bpy.data.collections.get("scale_high") or bpy.data.collections.new("scale_high")
    if col.name not in bpy.context.scene.collection.children:
        bpy.context.scene.collection.children.link(col)
    for i in range(PARTS):
        name = "h_%02d" % i
        if name in bpy.data.objects:
            continue
        src = bpy.data.objects["tripo_part_%d" % i]
        me = src.data.copy()
        me.transform(Matrix.Scale(SCALE, 4) @ src.matrix_world)
        col.objects.link(bpy.data.objects.new(name, me))
    bpy.context.view_layer.update()


def tube(side, parts, name, kind, stations):
    """A sleeve: rings round the arm. `stations`: (x, where it is measured, how wide it is laid)."""
    s = 1 if side == "l" else -1
    tree = b._tree(parts)
    ang = np.arange(SOLE) / SOLE * 2 * np.pi
    u, w = np.array([0, 1.0, 0]), np.array([0, 0, 1.0])
    rows = []
    for x, at, k in stations:
        c = Vector((s * at, 0.06, 1.33))
        for _ in range(3):
            r = b._fill(b._ring(tree, c, u, w, ang))
            pts = np.array(c)[None] + (np.sin(ang)[:, None] * u + np.cos(ang)[:, None] * w) * r[:, None]
            c = Vector((s * at, (pts[:, 1].min() + pts[:, 1].max()) / 2, (pts[:, 2].min() + pts[:, 2].max()) / 2))
        r = (np.roll(r, 1) + 2 * r + np.roll(r, -1)) / 4
        pts = np.array(c)[None] + (np.sin(ang)[:, None] * u + np.cos(ang)[:, None] * w) * r[:, None] * k
        pts[:, 0] = s * x
        rows.append(pts if s < 0 else pts[::-1])
    return _tube_object(name + "_" + side, rows, kind)


def _tube_object(name, rows, kind):
    v, f, uv = b._grid(rows, True)
    v = np.array(v)
    out = 0.0
    n = len(rows[0])
    mids = [np.mean(v[i * n:(i + 1) * n], 0) for i in range(len(rows))]
    for k, q in enumerate(f):
        p = v[list(q)]
        out += np.cross(p[1] - p[0], p[2] - p[0]) @ (p.mean(0) - (mids[k // n] + mids[k // n + 1]) / 2)
    if out < 0:
        f, uv = [q[::-1] for q in f], [q[::-1] for q in uv]
    return b._object(name, v, f, kind, uv, turn=False)


def _slant(tree, side, ang, c, near, far):
    """How far out the coat's sleeve reaches at each angle: its bound end does not stand square to the arm."""
    s = 1 if side == "l" else -1
    out = []
    for a in ang:
        d = Vector((0, np.sin(a), np.cos(a)))
        last = near
        for x in np.arange(near, far, 0.002):
            p = Vector((s * x, c[1], c[2]))
            hit = tree.ray_cast(p + d * 0.2, -d, 0.2)[0]
            if hit and (hit - p).length > 0.055:
                last = x
        out.append(last)
    k = np.array(out)
    a = np.column_stack([np.ones(len(ang)), np.cos(ang), np.sin(ang)])
    return a @ np.linalg.lstsq(a, k, rcond=None)[0] - 0.002


def coat_sleeve(side, part):
    s = 1 if side == "l" else -1
    tree = b._tree((part,))
    ang = np.arange(SOLE) / SOLE * 2 * np.pi
    u, w = np.array([0, 1.0, 0]), np.array([0, 0, 1.0])
    line = np.array([[0.20, 0.081, 1.367], [0.28, 0.086, 1.346], [0.36, 0.083, 1.322], [0.42, 0.080, 1.318]])
    middle = lambda x: np.array([np.interp(x, line[:, 0], line[:, i]) for i in (1, 2)])
    end = _slant(tree, side, ang, (0, *middle(0.39)), 0.34, 0.425)
    print("sleeve", side, "ends at", end.min().round(3), end.max().round(3))
    rows = []
    for t, k in ((-1.6, 1), (-1.2, 1), (-0.8, 1), (-0.4, 1), (0.0, 1), (0.3, 1), (0.6, 1), (0.84, 1), (0.93, 1), (1.0, 1), (1.0, 0.91), (0.8, 0.88)):
        x = 0.245 + (end - 0.245) * t if t > 0 else np.full(SOLE, 0.245 + t * 0.06)
        at = np.clip(x, 0.212, end - 0.003)
        r = []
        for a, q in zip(ang, at):
            d, p = Vector(np.sin(a) * u + np.cos(a) * w), Vector((s * q, *middle(q)))
            hit = tree.ray_cast(p + d * 0.3, -d, 0.3)[0]
            r.append((hit - p).length if hit else None)
        r = b._fill(r)
        r = (np.roll(r, 1) + 2 * r + np.roll(r, -1)) / 4 * k
        m = np.array([middle(q) for q in at])
        pts = np.column_stack([s * x, m[:, 0] + np.sin(ang) * r, m[:, 1] + np.cos(ang) * r])
        rows.append(pts if s < 0 else pts[::-1])
    return _tube_object("sleeve_" + side, rows, "scale")


def sleeves(side, coat, tunic):
    """The coat's half sleeve with its bound end, and the tunic's out of it into the bracer. Both bend at the elbow."""
    coat_sleeve(side, coat)
    tube(side, (tunic,), "undersleeve", "cloth",
         [(0.345, 0.420, 0.78), (0.372, 0.420, 0.88), (0.398, 0.420, 0.96), (0.418, 0.420, 1), (0.437, 0.437, 1),
          (0.455, 0.455, 1), (0.480, 0.480, 1), (0.510, 0.510, 1), (0.540, 0.538, 1), (0.562, 0.545, 0.97),
          (0.590, 0.545, 0.91), (0.625, 0.545, 0.85)])


def hose(side, thigh, calf):
    s = 1 if side == "l" else -1
    leg = b._tree((thigh, calf))
    ang = np.arange(SOLE) / SOLE * 2 * np.pi
    u, w = np.array([1.0, 0, 0]), np.array([0, 1.0, 0])
    known = {}

    def ring(z):
        """Middle and radii at a height, off the import."""
        c = Vector((s * 0.125, 0.04, z))
        for _ in range(3):
            r = b._fill(b._ring(leg, c, u, w, ang, 0.22))
            pts = np.array(c)[None] + (np.sin(ang)[:, None] * u + np.cos(ang)[:, None] * w) * r[:, None]
            c = Vector(((pts[:, 0].min() + pts[:, 0].max()) / 2, (pts[:, 1].min() + pts[:, 1].max()) / 2, z))
        return np.array(c)[:2], b._fill(b._ring(leg, c, u, w, ang, 0.22))

    rows, middles = [], {}
    for z in (0.93, 0.87, 0.80, 0.73, 0.665, 0.61, 0.57, 0.535, 0.505, 0.475, 0.445, 0.415, 0.388, 0.345, 0.30):
        at = min(max(z, 0.392), 0.89)
        if KNEE[0] < at < KNEE[1]:                      # under the knee cup the import's hose is cut to pieces
            for q in KNEE:
                known.setdefault(q, ring(q))
            t = (at - KNEE[0]) / (KNEE[1] - KNEE[0])
            c, r = ((1 - t) * p + t * q for p, q in zip(known[KNEE[0]], known[KNEE[1]]))
        else:
            c, r = ring(at)
        pts = np.column_stack([c[0] + np.sin(ang) * r, c[1] + np.cos(ang) * r, np.full(SOLE, z)])
        if z < 0.388:                                   # inside the boot
            pts[:, :2] = c + (pts[:, :2] - c) * 0.84 + (s * 0.004, 0.006)
        if z > 0.76:                                    # the hip is inside the skirts: it need not meet the other
            k = np.maximum(np.sqrt((pts[:, 0] / 0.165) ** 2 + ((pts[:, 1] - 0.03) / 0.125) ** 2), 1.0)
            pts[:, 0] = s * np.maximum(s * pts[:, 0] / k, 0.005)
            pts[:, 1] = 0.03 + (pts[:, 1] - 0.03) / k
        rows.append(pts)
        middles[z] = tuple(c)
    ob = _tube_object("hose_" + side, rows, "hose")
    for z, c in middles.items():
        ob["middle_%d" % round(z * 1000)] = [float(x) for x in c]


def _slit(tree, z, reach=0.24):
    """The two edges of the front slit at a height, as angles from straight ahead (his left is positive), or None."""
    fine = np.radians(np.arange(-14, 14.01, 0.25))
    c = Vector((AXIS.x, AXIS.y, z))
    hit = [tree.ray_cast(c + Vector((np.sin(a), -np.cos(a), 0)) * 0.3, -Vector((np.sin(a), -np.cos(a), 0)), 0.3 - 0.11)[0]
           is not None for a in fine]
    miss = np.flatnonzero(~np.array(hit))
    return (fine[miss[-1]], fine[miss[0]]) if len(miss) else None


def _skirt(name, kind, parts, zs, top, low, slit_top, turned, tucked):
    """A skirt open in front. Each edge has a thickness: a last row and two outer columns laid inward."""
    tree = b._tree(parts)
    edges = {}
    for z in np.arange(low + 0.012, slit_top, 0.01):
        q = _slit(tree, z)
        if q:
            edges[z] = q
    at = np.array(sorted(edges))
    left = np.polyfit(at, [edges[z][0] for z in at], 1)
    right = np.polyfit(at, [edges[z][1] for z in at], 1)
    print(name, "slit, degrees at the hem:", *(round(float(np.degrees(np.polyval(p, low))), 2) for p in (left, right)), len(at))

    def angles(z):
        if z >= slit_top:
            l = r = 0.0015
            return np.linspace(l, 2 * np.pi - r, COLUMNS)
        l, r = np.polyval(left, z), np.polyval(right, z)
        fade = min(1.0, (slit_top - z) / 0.05)
        l, r = max(l * fade, 0.002), min(r * fade, -0.002)
        return np.linspace(l, 2 * np.pi + r, COLUMNS)

    def radii(z, a):
        r = b._round(tree, z, a)
        r[:2], r[-2:] = r[2], r[-3]
        return r

    b.AXIS = AXIS
    foot = b._foot(tree, angles(low), low + 0.07, low - 0.03)
    foot[:2], foot[-2:] = foot[2], foot[-3]
    rows, inner = [], []
    for z in zs:
        a = angles(z)
        r = radii(min(z, top), a) - tucked.get(z, 0)
        if z >= slit_top:
            r[0] = r[-1] = (r[0] + r[-1]) / 2
        rows.append((a, r, np.full(COLUMNS, z)))
    a = angles(low)
    rows.append((a, radii(low + 0.016, a), foot))
    grid = [b._points(a, r, z) for a, r, z in rows]
    a, r, z = rows[-1]
    grid.append(b._points(a, r - turned, z + 0.001))
    grid.append(b._points(a, r - turned - 0.004, z + 0.035))
    whole = []
    for i, p in enumerate(grid):                        # the slit's edges, turned in
        q = min(i, len(rows) - 1)
        a, r, z = rows[q]
        deep = turned if rows[q][2][0] < slit_top else 0.0005
        far = np.array([a[0] + 0.004, a[-1] - 0.004])
        rr = np.array([r[0], r[-1]]) - deep - (0.004 if i > q else 0)
        e = b._points(far, rr, np.array([p[0, 2], p[-1, 2]]))
        whole.append(np.vstack([e[:1], p, e[1:]]))
    v, f, uv = b._grid(whole, False)
    v = np.array(v)
    out = sum(np.cross(v[q[1]] - v[q[0]], v[q[2]] - v[q[0]]) @ ((v[list(q)].mean(0) - np.array(AXIS)) * (1, 1, 0)) for q in f[:200])
    if out < 0:
        f, uv = [q[::-1] for q in f], [q[::-1] for q in uv]
    ob = b._object(name, v, f, kind, uv, turn=False)
    bm = bmesh.new()                                    # above the slit its two edges are one
    bm.from_mesh(ob.data)
    bmesh.ops.remove_doubles(bm, verts=[x for x in bm.verts if x.co.z > slit_top - 0.001 and x.co.y < -0.08 and abs(x.co.x) < 0.004], dist=0.0035)
    bmesh.ops.delete(bm, geom=[x for x in bm.faces if x.calc_area() < 1e-8], context="FACES")
    bm.to_mesh(ob.data)
    bm.free()
    return ob


def skirts():
    _skirt("skirt", "scale", (1, 5, 6), (1.075, 1.042, 1.024, 1.004, 0.985, 0.955, 0.915, 0.875, 0.835, 0.795), 1.012, 0.740,
           0.975, 0.008, {1.075: 0.026, 1.042: 0.021, 1.024: 0.007})
    _skirt("hem", "cloth", (7,), (0.95, 0.90, 0.86, 0.82, 0.78, 0.74, 0.70), 0.83, 0.657, 0.90, 0.005,
           {0.95: 0.030, 0.90: 0.022, 0.86: 0.008})


def knee_strap(side):
    s = 1 if side == "l" else -1
    ob = bpy.data.objects["lp_hose_" + side]
    tree = BVHTree.FromPolygons([v.co for v in ob.data.vertices], [tuple(p.vertices) for p in ob.data.polygons])
    b._strap("kneestrap_" + side, tree, s, Vector((*ob["middle_505"], 0.507)), np.radians(np.arange(48, 313, 22)), 0.012, 0.005)


def belt():
    tree = b._tree((26,))
    a = np.arange(32) / 32 * 2 * np.pi
    r = b._round(tree, 1.060, a)
    r = (np.roll(r, 1) + 2 * r + np.roll(r, -1)) / 4
    front = np.minimum(a, 2 * np.pi - a) < np.radians(24)
    r = np.where(front, np.minimum(r, np.interp(a, a[~front], r[~front], period=2 * np.pi)), r)
    rows = [b._points(a, r + up, z) for z, up in ((1.086, -0.010), (1.0855, 0.0), (1.034, 0.0), (1.0335, -0.010))]
    v, f, uv = b._grid(rows, True)
    b._object("belt", v, f, "leather", uv)


def buckles():
    """The boots' straps and buckles stand on the outer side only: his right ones are his left ones' mirror."""
    for side, s in (("l", 1), ("r", -1)):
        for part in (46, 47):
            me = bpy.data.objects["h_%02d" % part].data.copy()
            bm = bmesh.new()
            bm.from_mesh(me)
            if s < 0:
                bmesh.ops.transform(bm, matrix=Matrix.Scale(-1, 4, (1, 0, 0)), verts=bm.verts)
                bmesh.ops.reverse_faces(bm, faces=bm.faces)
            bm.to_mesh(me)
            bm.free()
            ob = bpy.data.objects.new("lp_bootstrap_%s_%d" % (side, part), me)
            for layer in list(me.uv_layers):
                me.uv_layers.remove(layer)
            ob["kind"] = "leather"
            _collection().objects.link(ob)
            m = ob.modifiers.new("d", "DECIMATE")
            m.ratio = 110 / len(me.polygons)
            dk._apply_modifier(ob, m)
            b._tidy(ob.data)
            b._shade(dk, ob, 45, None)


def _joined(name, parts, voxel):
    bm = bmesh.new()
    for i in parts:
        bm.from_mesh(bpy.data.objects["h_%02d" % i].data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    me = bpy.data.meshes.new("lp_" + name)
    bm.to_mesh(me)
    bm.free()
    for layer in list(me.uv_layers):
        me.uv_layers.remove(layer)
    if "custom_normal" in me.attributes:
        me.attributes.remove(me.attributes["custom_normal"])
    ob = bpy.data.objects.new("lp_" + name, me)
    _collection().objects.link(ob)
    if voxel:
        m = ob.modifiers.new("v", "REMESH")
        m.mode, m.voxel_size = "VOXEL", voxel
        dk._apply_modifier(ob, m)
    return ob


def _reduce_to(ob, n):
    m = ob.modifiers.new("d", "DECIMATE")
    m.ratio = min(1.0, n / sum(len(p.vertices) - 2 for p in ob.data.polygons))
    m.use_collapse_triangulate = True
    dk._apply_modifier(ob, m)


def _without_dents(ob, straps):
    """Where the import's straps on the inner side were let into the boot, its wall is drawn smooth."""
    boxes = []
    for i in straps:
        v = np.array([p.co for p in bpy.data.objects["h_%02d" % i].data.vertices])
        boxes.append((v.min(0) - (0.02, 0.014, 0.010), v.max(0) + (0.02, 0.014, 0.010)))
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    near = [v for v in bm.verts if not v.is_boundary and any((np.array(v.co) > lo).all() and (np.array(v.co) < hi).all() for lo, hi in boxes)]
    for _ in range(250):
        bmesh.ops.smooth_vert(bm, verts=near, factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.to_mesh(ob.data)
    bm.free()


def _seen():
    """What stands round him, coarse, for asking which faces can be seen."""
    v, f, n = [], [], 0
    for i in range(PARTS):
        ob = bpy.data.objects["h_%02d" % i]
        m = ob.modifiers.new("c", "DECIMATE")
        m.ratio = min(1.0, 2500 / len(ob.data.polygons))
        me = bpy.data.meshes.new_from_object(ob.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        ob.modifiers.remove(m)
        me.calc_loop_triangles()
        v += [p.co.copy() for p in me.vertices]
        f += [tuple(x + n for x in t.vertices) for t in me.loop_triangles]
        n = len(v)
        bpy.data.meshes.remove(me)
    return BVHTree.FromPolygons(v, f)


def _trim(ob, tree):
    from mathutils.kdtree import KDTree
    i = np.arange(DIRECTIONS) + 0.5
    z, a = 1 - 2 * i / DIRECTIONS, np.pi * (1 + 5 ** 0.5) * i
    dirs = [Vector(d) for d in np.stack([np.sqrt(1 - z * z) * np.cos(a), np.sqrt(1 - z * z) * np.sin(a), z], 1)]
    polys = ob.data.polygons
    seen = []
    for p in polys:
        start = p.center + p.normal * 0.004
        seen.append(any(d.dot(p.normal) > 0.1 and tree.ray_cast(start, d)[0] is None for d in dirs))
    seen = np.array(seen)
    kd = KDTree(int(seen.sum()))
    own = np.flatnonzero(seen)
    for j, k in enumerate(own):
        kd.insert(polys[k].center, j)
    kd.balance()
    drop = np.array([not any(polys[own[j]].normal.dot(p.normal) > 0.2 for _, j, _ in kd.find_range(p.center, MARGIN)) for p in polys])
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bm.faces.ensure_lookup_table()
    trim._despeckle(bm, drop)
    bmesh.ops.delete(bm, geom=[bm.faces[j] for j in np.flatnonzero(drop)], context="FACES")
    bmesh.ops.delete(bm, geom=b._crumbs(bm, 60), context="FACES")
    bm.to_mesh(ob.data)
    bm.free()


def reduce(only=None):
    tree, report = _seen(), {}
    for name, (parts, budget, kind, crease, voxel, smooth) in REDUCED.items():
        if only and name not in only:
            continue
        old = bpy.data.objects.get("lp_" + name)
        if old:
            bpy.data.meshes.remove(old.data)
        ob = _joined(name, parts, voxel)
        ob["kind"] = kind
        bpy.context.view_layer.update()
        if name in CUT:
            bm = bmesh.new()
            bm.from_mesh(ob.data)
            for where, way in CUT[name]:
                bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=where, plane_no=way, clear_outer=True)
            bm.to_mesh(ob.data)
            bm.free()
        _reduce_to(ob, MIDDLE * (3 if name == "torso" else 2 if voxel else 1))
        _trim(ob, tree)
        pre = dk.preflight(ob, recalc_normals=False)
        high = dk.snapshot(ob)
        if smooth:
            bm = bmesh.new()                            # an open edge would shrink: it is held
            bm.from_mesh(ob.data)
            inner = [v.index for v in bm.verts if not v.is_boundary]
            bm.free()
            ob.vertex_groups.new(name="inner").add(inner, 1.0, "REPLACE")
            m = ob.modifiers.new("smooth", "SMOOTH")
            m.factor, m.iterations, m.vertex_group = 0.5, smooth, "inner"
            dk._apply_modifier(ob, m)
            ob.vertex_groups.clear()
        if name.startswith("boot"):
            _without_dents(ob, (24, 44) if name == "boot_l" else (49, 43))
        dec = dk.decimate(ob, budget, max_step=0.5)
        ob.vertex_groups.clear()
        b._tidy(ob.data)
        b._shade(dk, ob, crease, high if kind in ("skin", "hair") else None)
        size = Vector(ob.dimensions).length
        audit = dk.audit_decimate(ob, high=high, budget=int(budget * 1.03), dev_p95=max(0.003, (0.0045 if name == "torso" else DEV) / size),
                                  dev_max=max(0.02, DEV_MAX / size), max_sliver=0.08)
        bpy.data.objects.remove(high)
        report[name] = (pre, dec, audit)
    return report


def setup(repo, kit):
    global b, dk, trim
    b = _load(repo + "/tools/units3d/mail_soldier/build.py", "mail_build")
    trim = _load(repo + "/tools/units3d/mail_soldier/trim.py", "mail_trim")
    dk = _load(kit, "decikit")
    b.SCALE, b.SOLE, b.COLUMNS, b.AXIS, b._collection = SCALE, SOLE, COLUMNS, AXIS, _collection


def grids():
    for n in ("sleeve_", "undersleeve_", "hose_", "skirt", "hem", "kneestrap_", "belt", "bootstrap_"):
        for o in [o for o in _collection().objects if o.name.startswith("lp_" + n)]:
            bpy.data.meshes.remove(o.data)
    sleeves("l", 4, 18), sleeves("r", 3, 19)
    hose("l", 9, 31), hose("r", 14, 37)
    skirts(), knee_strap("l"), knee_strap("r"), belt(), buckles()


def run(repo, kit):
    setup(repo, kit)
    highs()
    grids()
    return reduce()
