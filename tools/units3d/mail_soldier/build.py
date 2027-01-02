"""The mail soldier, step 2: his game mesh, part by part, in the import's own pose at the game's height.

After `trim.py`, in the same Blender: `run(REPO_SKILL)` with the path of the decimation kit (`decikit.py`).
What bends (sleeves, hose, the jacket's skirt, the mail's hem) is laid anew as grids of quads on the import's outer
surface: a grid folds at a joint where a decimated shell tears. Plates, face, hands, shoes, belt and the jacket's
body are the trimmed parts reduced each to its own budget and held to the kit's audit. The straps and buckles of the
greaves are built here, since the import has buckles on both sides of the shin: his are on the outer side.
Each object `lp_<name>` carries its material class in the property `kind`.
"""
import importlib.util

import bmesh
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

SCALE = 1.87
# name: (trimmed parts, triangles, kind, crease angle)
REDUCED = {
    "jacket": ((1,), 1250, "cloth", 48), "mantle": ((6,), 640, "mail", 52), "coif": ((4,), 540, "mail", 52),
    "face": ((27,), 960, "skin", 52), "helmet": ((17,), 480, "plate", 32), "buckle": ((20,), 340, "leather", 40),
    "hand_l": ((11,), 680, "skin", 52), "hand_r": ((13,), 680, "skin", 52),
    "knee_l": ((21,), 340, "plate", 35), "knee_r": ((22,), 340, "plate", 35),
    "shoe_l": ((12,), 500, "leather", 45), "shoe_r": ((10,), 500, "leather", 45),
    "toggles": ((38, 39, 40, 41, 42, 43), 220, "cord", 45),
}
# What lies past a plane goes: the straps of the knee cups (they are built), the jacket under the belt, the wrists
# deep in the forearm plates, the belt but for its buckle.
CUT = {"knee_l": [((0, 0.018, 0), (0, 1, 0))], "knee_r": [((0, 0.018, 0), (0, 1, 0))],
       "jacket": [((0, 0, 1.056), (0, 0, -1))], "hand_l": [((0.684, 0, 0), (-1, 0, 0))],
       "hand_r": [((-0.677, 0, 0), (1, 0, 0))],
       "buckle": [((-0.034, 0, 0), (-1, 0, 0)), ((0.142, 0, 0), (1, 0, 0)), ((0, -0.06, 0), (0, 1, 0))]}
NOSE_GAP = 0.003            # between the nose and the back of its bar
NOSE_END = 1.627            # where the bar ends: the tip of the nose
NOSE_TOP = 1.69             # above it the bar is the helmet's and stays
FLAT = np.radians(14)       # a fold up to this may turn its edge
# The kit's limits are shares of the audited part. A strap end or a rivet band is judged on the whole man instead:
DEV, DEV_MAX = 0.0016, 0.0085    # metres; 0.0016 is 0.06 % of his diagonal
DEV_MAIL = 0.003           # the import carves the rings a few millimetres deep; they are baked, not modelled
SLIVER = 0.08               # the rolled rims are long and thin by nature; they lie flat and shade clean
SMOOTH = {"mail": 40, "cloth": 6}
PREFIX = "lp_"              # of the objects made here; another man's builder sets its own
SOLE = 16                   # points round a sleeve and a leg


def _tree(ids, trimmed=False):
    v, f, n = [], [], 0
    for i in ids:
        ob = bpy.data.objects[("t_%02d" if trimmed else "tripo_part_%d") % i]
        me, m = ob.data, ob.matrix_world
        me.calc_loop_triangles()
        k = 1.0 if trimmed else SCALE
        v += [(m @ p.co) * k for p in me.vertices]
        f += [tuple(x + n for x in t.vertices) for t in me.loop_triangles]
        n = len(v)
    return BVHTree.FromPolygons(v, f)


def _collection():
    col = bpy.data.collections.get("mail_low")
    if col is None:
        col = bpy.data.collections.new("mail_low")
        bpy.data.collections["mail_soldier"].children.link(col)
    return col


def _object(name, verts, faces, kind, uvs=None, turn=True):
    me = bpy.data.meshes.new(PREFIX + name)
    if uvs is not None and turn:                        # a grid's faces look away from the limb it goes round
        x = np.mean([v[0] for v in verts])
        ref = Vector((np.sign(x) * 0.121, 0.045, 0)) if abs(x) > 0.08 else Vector((x, AXIS.y, 0))
        out = 0.0
        for f in faces:
            a, b, c = (Vector(verts[i]) for i in (f[0], f[1], f[2]))
            mid = (a + c) / 2
            if name.startswith(("sleeve", "vambrace")):
                away = Vector((0, mid.y - 0.045, mid.z - 1.375))
            else:
                away = Vector((mid.x - ref.x, mid.y - ref.y, 0))
            out += (b - a).cross(c - a).dot(away.normalized())
        if out < 0:
            faces, uvs = [tuple(f)[::-1] for f in faces], [q[::-1] for q in uvs]
    me.from_pydata([tuple(v) for v in verts], [], [tuple(f) for f in faces])
    if uvs is not None:
        layer = me.uv_layers.new(name="grid")
        for p in me.polygons:
            for li, uv in zip(p.loop_indices, uvs[p.index]):
                layer.data[li].uv = uv
    me.update()
    ob = bpy.data.objects.new(PREFIX + name, me)
    ob["kind"] = kind
    _collection().objects.link(ob)
    for p in me.polygons:
        p.use_smooth = True
    return ob


def _grid(rows, closed):
    """Quads over rows of points. A closed grid is a tube: its last column is its first. UVs in metres."""
    rows = [[Vector(p) for p in r] for r in rows]
    n, m = len(rows), len(rows[0])
    verts = [p for r in rows for p in r]
    span = m if closed else m - 1
    along = [0.0]
    for a, b in zip(rows, rows[1:]):
        along.append(along[-1] + float(np.mean([(p - q).length for p, q in zip(a, b)])))
    girth = np.mean([[(r[(j + 1) % m] - r[j]).length for j in range(span)] for r in rows], axis=0)
    round_ = np.concatenate([[0], np.cumsum(girth)])
    faces, uvs = [], []
    for i in range(n - 1):
        for j in range(span):
            k = (j + 1) % m
            faces.append((i * m + j, i * m + k, (i + 1) * m + k, (i + 1) * m + j))
            uvs.append([(round_[j], -along[i]), (round_[j + 1], -along[i]), (round_[j + 1], -along[i + 1]),
                        (round_[j], -along[i + 1])])
    return verts, faces, uvs


def _fill(row):
    """Radii round a ring with the misses filled from their neighbours and single spikes taken out."""
    r = np.array([np.nan if x is None else x for x in row], float)
    n = len(r)
    ok = np.flatnonzero(~np.isnan(r))
    if len(ok) == 0:
        return None
    r = np.interp(np.arange(n), np.concatenate([ok - n, ok, ok + n]), np.tile(r[ok], 3))
    med = np.median(np.stack([np.roll(r, k) for k in (-1, 0, 1)]), axis=0)
    return np.where(np.abs(r - med) > 0.012, med, r)


def _ring(tree, centre, u, w, angles, reach=0.35):
    out = []
    for a in angles:
        d = u * np.sin(a) + w * np.cos(a)
        d = Vector(d)
        hit = tree.ray_cast(centre + d * reach, -d, reach)[0]
        out.append((hit - centre).length if hit else None)
    return out


def sleeve(side, part):
    s = 1 if side == "l" else -1
    tree = _tree((part,))
    xs = [0.172, 0.2, 0.235, 0.272, 0.31, 0.345, 0.376, 0.402, 0.425, 0.445, 0.466, 0.476, 0.5]
    ang = np.arange(SOLE) / SOLE * 2 * np.pi
    u, w = np.array([0, 1.0, 0]), np.array([0, 0, 1.0])
    rows = []
    for x in xs:
        x0 = min(max(x, 0.205), 0.492)
        c = Vector((s * x0, 0.035, 1.375))
        for _ in range(3):                              # the ring's middle, from its own points
            r = _fill(_ring(tree, c, u, w, ang))
            pts = np.array(c)[None] + (np.sin(ang)[:, None] * u + np.cos(ang)[:, None] * w) * r[:, None]
            c = Vector((s * x0, (pts[:, 1].min() + pts[:, 1].max()) / 2, (pts[:, 2].min() + pts[:, 2].max()) / 2))
        k = 1.0 if x < 0.46 else 0.96 if x < 0.47 else 0.88 if x < 0.48 else 0.82                   # the end goes in under the vambrace
        mid = pts.mean(0)
        q = mid + (pts - mid) * k
        q[:, 0] = s * x
        rows.append(q)
    if s > 0:
        rows = [r[::-1] for r in rows]
    return _object("sleeve_" + side, *_named(_grid(rows, True), "mail"))


def _named(grid, kind):
    v, f, uv = grid
    return v, f, kind, uv


def hose(side, thigh, calf, greave):
    s = 1 if side == "l" else -1
    leg, plate, middles = _tree((thigh, calf)), _tree((greave,)), {}
    zs = [0.95, 0.88, 0.8, 0.72, 0.65, 0.6, 0.56, 0.525, 0.485, 0.455, 0.42, 0.385, 0.35, 0.25, 0.15, 0.085]
    ang = np.arange(SOLE) / SOLE * 2 * np.pi
    u, w = np.array([1.0, 0, 0]), np.array([0, 1.0, 0])
    rows = []
    for z in zs:
        c = Vector((s * 0.105, 0.02 if z > 0.4 else 0.05, z))
        low = z < 0.34
        for _ in range(3):
            r = _fill(_ring(plate if low else leg, c, u, w, ang, 0.2))
            if low:
                r = r - 0.011
                if z < 0.1:
                    r = np.minimum(r, 0.05)
            pts = np.array(c)[None] + (np.sin(ang)[:, None] * u + np.cos(ang)[:, None] * w) * r[:, None]
            c = Vector(((pts[:, 0].min() + pts[:, 0].max()) / 2, (pts[:, 1].min() + pts[:, 1].max()) / 2, z))
        if z > 0.83:                                    # the hip is inside the skirts: it need not meet the other
            over = np.sqrt((pts[:, 0] / 0.15) ** 2 + (pts[:, 1] / 0.115) ** 2)
            pts[:, :2] /= np.maximum(over, 1.0)[:, None]
            pts[:, 0] = s * np.maximum(s * pts[:, 0], 0.004)
        rows.append(pts)
        middles[z] = (c.x, c.y)
    ob = _object("hose_" + side, *_named(_grid(rows, True), "hose"))
    for z, c in middles.items():
        ob["middle_%d" % round(z * 1000)] = c
    return ob


AXIS = Vector((0.0, 0.015, 0.0))
COLUMNS = 37


def _round(tree, z, angles):
    c = Vector((AXIS.x, AXIS.y, z))
    return _fill(_ring(tree, c, np.array([1.0, 0, 0]), np.array([0, -1.0, 0]), angles, 0.5))


def _foot(tree, angles, top, low):
    """The height the cloth's lower edge has at each angle."""
    out = []
    for a in angles:
        d = Vector((np.sin(a), -np.cos(a), 0))
        zs = np.arange(top, low, -0.002)
        hit = [z for z in zs if tree.ray_cast(Vector((AXIS.x, AXIS.y, z)) + d * 0.5, -d, 0.42)[0]]
        out.append(min(hit) if hit else np.nan)
    out = np.array(out)
    ok = ~np.isnan(out)
    return np.interp(np.arange(len(out)), np.flatnonzero(ok), out[ok])


def _skirt_angles(z):
    """The columns from one edge of the front slit round to the other; above its top the edges meet."""
    drop = max(0.0, 0.945 - z)
    y = 0.17
    right, left = 0.001 + 0.095 * drop, -0.004 - 0.105 * drop
    if drop == 0:
        right = left = -0.0015
    return np.linspace(np.arctan2(right, y), 2 * np.pi + np.arctan2(left, y), COLUMNS)


def _points(angles, radii, z):
    z = np.broadcast_to(z, angles.shape)
    return np.stack([AXIS.x + np.sin(angles) * radii, AXIS.y - np.cos(angles) * radii, z], 1)


def skirt():
    tree = _tree((0,))
    foot = _foot(tree, _skirt_angles(0.84), 0.86, 0.79)
    foot[[0, -1]] = foot[[1, -2]]
    rows = []
    zs = [1.075, 1.045, 1.022, 1.0, 0.945, 0.905, 0.865]
    for z in zs:
        a = _skirt_angles(z)
        r = _round(tree, min(z, 1.02), a)
        r[0], r[-1] = r[1], r[-2]
        if z > 0.94:
            r[0] = r[-1] = (r[0] + r[-1]) / 2
        rows.append(_points(a, r - {1.075: 0.020, 1.045: 0.016, 1.022: 0.006}.get(z, 0), z))
    a = _skirt_angles(0.83)
    r = _round(tree, 0.848, a) + 0.003
    r[0], r[-1] = r[1], r[-2]
    rows.append(_points(a, r, foot))
    rows.append(_points(a, r - 0.007, foot + 0.002))    # the hem's thickness, then its inner side
    rows.append(_points(a, r - 0.016, foot + 0.030))
    ob = _object("skirt", *_named(_grid(rows, False), "cloth"))
    bm = bmesh.new()                                    # above the slit its two edges are one
    bm.from_mesh(ob.data)
    bmesh.ops.remove_doubles(bm, verts=[v for v in bm.verts if v.co.z > 0.94 and v.co.y < -0.1], dist=0.0005)
    bm.to_mesh(ob.data)
    bm.free()
    return ob


def hem():
    tree, over = _tree((5, 24)), _tree((0,))
    a = np.arange(36) / 36 * 2 * np.pi
    foot = np.maximum(_foot(tree, a, 0.78, 0.70), 0.728)
    front = np.minimum(a, 2 * np.pi - a)
    foot = np.where(front < 0.1, foot + 0.012, foot)    # the small notch in the middle of the front
    keep = _round(tree, 0.8, a)
    cloth = {z: _round(over, max(z, 0.85), a) for z in (0.965, 0.92, 0.875, 0.835)}
    slit = _round(over, 0.95, a)
    rows = []
    for z in (0.965, 0.92, 0.875, 0.835, 0.795, 0.76):
        r = _round(tree, min(z, 0.86), a) if z < 0.87 else keep
        r = np.maximum(r, 0.147)
        if z in cloth:
            r = np.minimum(r, np.minimum(cloth[z], slit + 0.03 * (0.965 - z) / 0.1) - np.where(front < 0.5, 0.017, 0.013))
        rows.append(_points(a, r, z))
    r = np.maximum(_round(tree, 0.752, a), 0.147)
    rows.append(_points(a, r, foot))
    rows.append(_points(a, r - 0.007, foot + 0.002))
    rows.append(_points(a, r - 0.010, foot + 0.04))
    return _object("hem", *_named(_grid(rows, True), "mail"))


def vambrace(side, part):
    """A forearm plate: a tapered tube, its two rims rolled."""
    s = 1 if side == "l" else -1
    tree = _tree((part,))
    ang = np.arange(SOLE) / SOLE * 2 * np.pi
    u, w = np.array([0, 1.0, 0]), np.array([0, 0, 1.0])
    rows = []
    plate = bpy.data.objects["tripo_part_%d" % part]
    far = max(abs((plate.matrix_world @ v.co).x) * SCALE for v in plate.data.vertices)
    for x, at, k in ((0.496, 0.51, 0.99), (0.4785, 0.51, 1.03), (0.4785, 0.51, 1.09), (0.4865, 0.51, 1.08),
                     (0.4905, 0.51, 1.045), (0.59, 0.59, 1.01), (0.683, 0.675, 1.02), (0.687, 0.692, 1.05),
                     (0.6975, 0.692, 1.05), (0.6975, 0.692, 0.99), (0.68, 0.675, 0.96)):
        x, at = (0.479 + (q - 0.479) * (far - 0.479) / 0.219 for q in (x, at))    # his right plate is 7 mm shorter
        c = Vector((s * at, 0.035, 1.37))
        for _ in range(3):
            r = _fill(_ring(tree, c, u, w, ang))
            pts = np.array(c)[None] + (np.sin(ang)[:, None] * u + np.cos(ang)[:, None] * w) * r[:, None]
            c = Vector((s * at, (pts[:, 1].min() + pts[:, 1].max()) / 2, (pts[:, 2].min() + pts[:, 2].max()) / 2))
        r = (np.roll(r, 1) + 2 * r + np.roll(r, -1)) / 4        # the riveted seam and its step are baked
        pts = np.array(c)[None] + (np.sin(ang)[:, None] * u + np.cos(ang)[:, None] * w) * r[:, None] * k
        pts[:, 0] = s * x
        rows.append(pts if s < 0 else pts[::-1])
    return _object("vambrace_" + side, *_named(_grid(rows, True), "plate"))


def greave(side, part):
    """A full greave without the import's grooves: its rings are measured between the straps."""
    s = 1 if side == "l" else -1
    tree = _tree((part,))
    n = 24
    ang = np.arange(n) / n * 2 * np.pi                          # 0 in front, a quarter on the outer side
    u, w = np.array([s, 0, 0.0]), np.array([0, -1.0, 0])

    def cast(z):
        return np.array([np.nan if r is None else r for r in _ring(tree, Vector((s * 0.121, 0.045, z)), u, w, ang, 0.2)])

    calf = _fill(cast(0.25))

    def ring(z):                                                # a ray through the notch behind hits the front's inside
        r = cast(z)
        return _fill([None if not x > 0.78 * q else x for x, q in zip(r, calf)])

    def edge(up):
        zs = np.arange(0.30, 0.368, 0.0015) if up else np.arange(0.12, 0.062, -0.0015)
        seen = np.array([np.nan_to_num(cast(z)) > (0.78 if up else 0.62) * calf for z in zs])
        last = np.where(seen.all(0), len(zs), seen.argmin(0)) - 1
        z = zs[np.maximum(last, 0)]
        return (np.roll(z, 1) + 6 * z + np.roll(z, -1)) / 8

    top, low = edge(True), edge(False)
    levels = {z: ring(z) for z in (0.345, 0.33, 0.25, 0.245, 0.178, 0.112, 0.1, 0.09, 0.08)}
    zs = sorted(levels)

    def at(z):                                                  # radii at a height that differs round the ring
        z = np.broadcast_to(z, ang.shape)
        return np.array([np.interp(z[i], zs, [levels[q][i] for q in zs]) for i in range(n)])

    def points(z, lift=0.0):
        r = at(z) + lift
        z = np.broadcast_to(z, ang.shape)
        return np.stack([s * (0.121 + np.sin(ang) * r), 0.045 - np.cos(ang) * r, z], 1)

    rows = [points(top - 0.02, -0.007), points(top, -0.004), points(top, 0.0012), points(top - 0.008, 0.0012),
            points(top - 0.0095), points(0.25), points(0.178), points(np.maximum(0.112, low + 0.012)),
            points(low + 0.003), points(low), points(low + 0.004, -0.006)]
    ob = _object("greave_" + side, *_named(_grid([r[::s] for r in rows], True), "plate"))
    return ob


def knee_straps(side, bands=((0.5, 0.0105), (0.47, 0.0105))):
    """Straps behind the knee, from one side of the knee cup to the other, on the hose."""
    s = 1 if side == "l" else -1
    me = bpy.data.objects[PREFIX + "hose_" + side].data
    tree = BVHTree.FromPolygons([v.co for v in me.vertices], [tuple(p.vertices) for p in me.polygons])
    turn = np.radians(np.arange(45, 316, 22.5))
    out = []
    for z, half in bands:
        out.append(_strap("kneestrap_%s_%d" % (side, round(z * 1000)), tree, s, Vector((*bpy.data.objects[PREFIX + "hose_" + side]["middle_485"], z)), turn, half, 0.005))
    return out


def _strap(name, tree, s, c, turn, half, lift=0.0038):
    rows = []
    for a in turn:
        d = Vector((s * np.sin(a), -np.cos(a), 0))
        row = []
        for dz, up in ((-half, -0.001), (-half, lift), (half, lift), (half, -0.001)):
            p = c + Vector((0, 0, dz))
            hit = tree.ray_cast(p + d * 0.2, -d, 0.2)[0]
            row.append(p + d * (((hit - p).length if hit else 0.06) + up))
        rows.append(row)
    v, f, uv = _grid(rows, False)
    if s < 0:
        f, uv = [t[::-1] for t in f], [t[::-1] for t in uv]
    return _object(name, v, f, "leather", uv)


def straps(side, heights=(0.297, 0.218, 0.140)):
    """Straps round the back of a greave, each with its buckle on the outer side and its tongue past it."""
    s = 1 if side == "l" else -1
    me = bpy.data.objects[PREFIX + "greave_" + side].data
    tree = BVHTree.FromPolygons([v.co for v in me.vertices], [tuple(p.vertices) for p in me.polygons])
    out = []
    for z in heights:
        c = Vector((s * 0.121, 0.045, z))
        turn = np.radians(np.arange(75, 241, 15))  # 90 out, 180 back
        out.append(_strap("strap_%s_%d" % (side, round(z * 1000)), tree, s, c, turn, 0.0105))
        # the buckle: a square frame standing on the strap at 98 degrees
        a = np.radians(98)
        d = Vector((s * np.sin(a), -np.cos(a), 0))
        along = Vector((s * np.cos(a), np.sin(a), 0))
        hit = tree.ray_cast(c + d * 0.2, -d, 0.2)[0]
        mid = c + d * ((hit - c).length + 0.0022)
        up = Vector((0, 0, 1))
        ring = [[mid + along * (x * k) + up * (y * q) + d * h for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
                for k, q, h in ((0.0135, 0.0165, 0.0), (0.0135, 0.0165, 0.0046), (0.0085, 0.0115, 0.0046),
                                (0.0085, 0.0115, 0.001))]
        v, f, uv = _grid(ring, True)
        if s > 0:
            f, uv = [t[::-1] for t in f], [t[::-1] for t in uv]
        out.append(_object("buckle_%s_%d" % (side, round(z * 1000)), v, f, "buckle", uv))
    return out


def belt():
    """The band of the belt all the way round; its buckle and point are the import's, laid over it."""
    tree = _tree((20,))
    a = np.arange(30) / 30 * 2 * np.pi
    zs = np.arange(1.03, 1.11, 0.0015)
    hits = np.array([[x is not None and x > 0.1 for x in _ring(tree, Vector((AXIS.x, AXIS.y, z)), np.array([1.0, 0, 0]),
                                                              np.array([0, -1.0, 0]), a, 0.3)] for z in zs])
    low = np.array([zs[h.argmax()] for h in hits.T])
    high = np.array([zs[len(zs) - 1 - h[::-1].argmax()] for h in hits.T])
    front = np.minimum(a, 2 * np.pi - a) < np.radians(50)       # behind the buckle the band runs straight on
    ok = np.flatnonzero(~front)
    low, high = (np.interp(np.arange(30), np.concatenate([ok, [ok[0] + 30]]), np.append(q[ok], q[ok[0]]), period=30)
                 for q in (low, high))
    low, high = ((np.roll(q, 1) + 2 * q + np.roll(q, -1)) / 4 for q in (low, high))
    r = np.array([(tree.ray_cast(Vector((AXIS.x, AXIS.y, z)) + d * 0.4, -d, 0.4)[0] - Vector((AXIS.x, AXIS.y, z))).length
                  for z, d in zip((low + high) / 2, (Vector((np.sin(t), -np.cos(t), 0)) for t in a))])
    r = np.where(front, np.minimum(r, 0.166), r) - 0.003 * ((a < np.radians(66)) | (a > np.radians(340)))
    rows = [_points(a, r + up, z) for z, up in ((high, -0.006), (high, 0.0), (low, 0.0), (low, -0.006))]
    return _object("belt", *_named(_grid(rows, True), "leather"))


def belt_tail():
    """The belt's hanging end: a flat strap, laid as a ring of four points down its length."""
    v = np.array([p.co for p in bpy.data.objects["t_23"].data.vertices])
    rows = []
    for z in np.linspace(v[:, 2].max() - 0.004, v[:, 2].min() + 0.002, 8):
        near = v[np.abs(v[:, 2] - z) < 0.008]
        x0, x1 = np.percentile(near[:, 0], (2, 98))
        y0, y1 = np.percentile(near[:, 1], (4, 96))
        rows.append([(x0, y1, z), (x0, y0, z), (x1, y0, z), (x1, y1, z)])
    v, f, uv = _grid(rows, True)
    return _object("belt_tail", v, list(f) + [(28, 29, 30, 31)], "leather", uv + [[(0, 0), (0.02, 0), (0.02, 0.005), (0, 0.005)]])


def _nose_bar():
    """The bar of the trimmed helmet follows the bridge of the nose with NOSE_GAP and ends at NOSE_END."""
    face, me = _tree((27,), True), bpy.data.objects["t_28"].data
    if me.get("fitted"):
        return
    bar = _tree((28,), True)
    lowest = min(v.co.z for v in me.vertices)
    zs = np.linspace(lowest + 0.002, NOSE_TOP, 30)
    shift = []
    for z in zs:
        new = NOSE_TOP - (NOSE_TOP - z) * (NOSE_TOP - NOSE_END) / (NOSE_TOP - lowest)
        nose = min(h.y for h in (face.ray_cast(Vector((0, -0.5, new + q)), Vector((0, 1, 0)))[0]
                                 for q in (-0.002, 0, 0.002)) if h)
        back = bar.ray_cast(Vector((0, 0.2, z)), Vector((0, -1, 0)))[0]
        shift.append(nose - NOSE_GAP - back.y)
    shift = np.convolve(np.pad(shift, 3, mode="edge"), np.ones(7) / 7, "valid")
    fade = np.clip((NOSE_TOP - zs) / 0.012, 0, 1)
    for v in me.vertices:
        if v.co.z < NOSE_TOP and abs(v.co.x) < 0.0225:
            dy = float(np.interp(v.co.z, zs, shift * fade))
            v.co.y += dy
            v.co.z = NOSE_TOP - (NOSE_TOP - v.co.z) * (NOSE_TOP - NOSE_END) / (NOSE_TOP - lowest)
    me["fitted"] = True
    me.update()


def _even(values, angles, waves=3):
    """A line round the head without the import's notches: its first waves, and single misses left out."""
    a = np.concatenate([[np.ones_like(angles)]] + [[np.cos(k * angles), np.sin(k * angles)] for k in range(1, waves + 1)]).T
    ok = ~np.isnan(values)
    for _ in range(4):
        fit = a @ np.linalg.lstsq(a[ok], values[ok], rcond=None)[0]
        off = np.abs(values - fit)
        ok = ~np.isnan(values) & (off < max(0.0012, 2 * np.nanstd(off[ok])))
    return fit


def brow_band():
    """The helmet's rim in one ring (the import has it in five pieces with torn joints), and its rivets."""
    band, bowl = _tree((33, 34, 37)), _tree((17,))
    front = _tree((28,), True)
    n = 40
    ang = np.arange(n) / n * 2 * np.pi
    low, high, r = np.full(n, np.nan), np.full(n, np.nan), np.full(n, np.nan)

    def cast(tree, a, z):
        c, d = Vector((0, -0.02, z)), Vector((np.sin(a), -np.cos(a), 0))
        hit = tree.ray_cast(c + d * 0.3, -d, 0.235)[0]
        return (hit - c).length if hit else np.nan

    for i, a in enumerate(ang):
        if min(a, 2 * np.pi - a) < np.radians(13):               # the bar of the nose stands there
            continue
        zs = np.arange(1.655, 1.72, 0.001)
        got = np.array([np.fmax(cast(band, a, z), cast(front, a, z)) for z in zs])
        seen = np.flatnonzero(~np.isnan(got))
        if len(seen) > 8:
            low[i], high[i], r[i] = zs[seen[0]], zs[seen[-1]], np.nanmedian(got)
    low, high, r = _even(low, ang), _even(high, ang), _even(r, ang, 4)
    bowl_r = _even(np.array([cast(bowl, a, z) for a, z in zip(ang, high)]), ang, 4)
    top = np.maximum(r, bowl_r + 0.0022)

    def ring(radius, z):
        return np.stack([np.sin(ang) * radius, -0.02 - np.cos(ang) * radius, z], 1)

    _object("brow_band", *_named(_grid([ring(np.minimum(bowl_r, top) - 0.008, high + 0.0025), ring(top, high), ring(r, low), ring(r - 0.008, low)],
                                       True), "plate"))
    verts, faces, uvs = [], [], []
    for a in np.radians(np.linspace(21, 339, 15)):
        z, q = (np.interp(a, ang, x, period=2 * np.pi) for x in ((low + high) / 2, (top + r) / 2))
        out, side, up = Vector((np.sin(a), -np.cos(a), 0)), Vector((np.cos(a), np.sin(a), 0)), Vector((0, 0, 1))
        c, m = Vector((0, -0.02, z)) + out * q, len(verts)
        turn = np.arange(6) / 6 * 2 * np.pi
        for k, h in ((0.0027, -0.0006), (0.0018, 0.0013)):
            verts += [c + side * (np.cos(t) * k) + up * (np.sin(t) * k) + out * h for t in turn]
        verts.append(c + out * 0.0019)
        new = [(m + j, m + (j + 1) % 6, m + 6 + (j + 1) % 6, m + 6 + j) for j in range(6)]
        new += [(m + 6 + j, m + 6 + (j + 1) % 6, m + 12) for j in range(6)]
        faces += new
        uvs += [[((verts[i] - c).dot(side) + 0.01 * len(uvs), (verts[i] - c).dot(up)) for i in f] for f in new]
    return _object("rivets", verts, faces, "plate", uvs)


def nose_bar():
    """The bar of the nose, one plate with a ridge: from a point on the bowl, over the band, to the tip of the nose."""
    bar, behind, face = _tree((28,), True), _tree((17,)), _tree((27,), True)
    me = bpy.data.objects[PREFIX + "brow_band"].data
    band = BVHTree.FromPolygons([v.co for v in me.vertices], [tuple(p.vertices) for p in me.polygons])
    zs = np.array([1.752, 1.744, 1.733, 1.720, 1.710, 1.7045, 1.695, 1.6855, 1.679, 1.668, 1.652, 1.6365, NOSE_END])
    wide = np.interp(zs, [NOSE_END, 1.6365, 1.708, 1.752], [0.0012, 0.0185, 0.0185, 0.0012])

    def y(tree, x, z):
        hit = tree.ray_cast(Vector((x, -0.5, z)), Vector((0, 1, 0)), 0.42)[0]
        return hit.y if hit else np.nan

    fine = np.arange(NOSE_END, 1.753, 0.001)
    line = np.array([np.nanmin([y(bar, x, np.clip(z, 1.629, 1.747)) for x in (-0.001, 0.0, 0.001)]) for z in fine])
    line = np.convolve(np.pad(line, 3, mode="edge"), np.ones(7) / 7, "valid")
    rows = []
    for z, w in zip(zs, wide):
        ridge = np.interp(z, fine, line)
        side = ridge + 0.0055 * w / 0.0185
        for tree in (behind, band):                              # it lies on the bowl and on the band
            if z > 1.68:
                near = np.nanmin([y(tree, x, z + q) for x in (-w, w) for q in (-0.003, 0, 0.003)] + [0.0])
                side = min(side, near - 0.0016)
        ridge = min(ridge, side - 0.0035 * w / 0.0185)
        deep = side + 0.012
        if z < 1.68:                                             # thin before the nose, and off it
            nose = np.nanmin([y(face, x, z + q) for x in (-0.003, 0, 0.003) for q in (-0.003, 0, 0.003)])
            deep = min(side + 0.003, nose - NOSE_GAP)
            side = min(side, deep - 0.0022)
            ridge = min(ridge, side - 0.0045 * w / 0.0185)
        rows.append([(-w, side, z), (0, ridge, z), (w, side, z), (w, deep, z), (-w, deep, z)])
    v, f, uv = _grid(rows, True)
    return _object("nasal", v, [t[::-1] for t in f], "plate", [t[::-1] for t in uv], turn=False)


def _crumbs(bm, least=8):
    left, out = set(bm.faces), []
    while left:
        patch, stack = [], [left.pop()]
        while stack:
            f = stack.pop()
            patch.append(f)
            for g in {g for e in f.edges for g in e.link_faces} & left:
                left.discard(g)
                stack.append(g)
        if len(patch) < least:
            out += patch
    return out


def _tidy(me):
    """Thin triangles beside a flatter neighbour turn their shared edge; what is left without area goes."""
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=0.0006)
    for _ in range(3):
        flat = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0.0) < FLAT]
        near = {f for e in flat for f in e.link_faces}
        bmesh.ops.beautify_fill(bm, faces=list(near), edges=flat, method="ANGLE")
        bmesh.ops.collapse(bm, edges=[e for e in bm.edges if e.calc_length() < 0.0012], uvs=False)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    while True:                                         # no edge with three faces, then no crumb broken off
        extra = {sorted(e.link_faces, key=lambda f: f.calc_area())[0] for e in bm.edges if len(e.link_faces) > 2}
        if not extra:
            break
        bmesh.ops.delete(bm, geom=list(extra), context="FACES")
    folded = {sorted(e.link_faces, key=lambda f: f.calc_area())[0] for e in bm.edges
              if len(e.link_faces) == 2 and not e.is_contiguous}
    bmesh.ops.delete(bm, geom=list(folded), context="FACES")
    bmesh.ops.delete(bm, geom=[e for e in bm.edges if e.is_wire], context="EDGES")
    bmesh.ops.delete(bm, geom=_crumbs(bm), context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.to_mesh(me)
    bm.free()


def _shade(dk, ob, crease, high):
    """Hard edges by the angle of the faces. The import's own split normals go first: with them on the mesh
    Blender finds hardly an edge to harden."""
    me = ob.data
    if "custom_normal" in me.attributes:
        me.attributes.remove(me.attributes["custom_normal"])
    bm = bmesh.new()
    bm.from_mesh(me)
    for f in bm.faces:
        f.smooth = True
    for e in bm.edges:
        e.smooth = not (len(e.link_faces) == 2 and e.calc_face_angle(0.0) > np.radians(crease))
    bm.to_mesh(me)
    bm.free()
    for kind in ("DATA_TRANSFER",) * (high is not None) + ("WEIGHTED_NORMAL",):
        m = ob.modifiers.new("shade", kind)
        if kind == "DATA_TRANSFER":
            m.object = high
            m.use_loop_data = True
            m.data_types_loops = {"CUSTOM_NORMAL"}
            m.loop_mapping = "POLYINTERP_NEAREST"
        else:
            m.keep_sharp = True
        dk._apply_modifier(ob, m)


def reduce_object(dk, ob, budget, crease, smooth=None, dev=None):
    """One part brought to its budget: smoothed (`smooth` rounds, or what its `kind` takes), decimated, tidied, shaded
    and audited; `dev` is how far nineteen of twenty points may lie off the import, in metres."""
    kind = ob["kind"]
    smooth = SMOOTH.get(kind, 0) if smooth is None else smooth
    dev = dev or (DEV_MAIL if kind == "mail" else DEV)
    high = dk.snapshot(ob)
    pre = dk.preflight(ob, recalc_normals=False)    # the import's faces are the right way out
    if smooth:                                      # the rings and the weave are baked, not modelled
        m = ob.modifiers.new("smooth", "SMOOTH")
        m.factor, m.iterations = 0.5, smooth
        bm = bmesh.new()                            # an open edge would shrink: it is held
        bm.from_mesh(ob.data)
        inner = [v.index for v in bm.verts if not v.is_boundary]
        bm.free()
        ob.vertex_groups.new(name="inner").add(inner, 1.0, "REPLACE")
        m.vertex_group = "inner"
        dk._apply_modifier(ob, m)
    dec = dk.decimate(ob, budget, max_step=0.5)
    ob.vertex_groups.clear()
    _tidy(ob.data)
    _shade(dk, ob, crease, high if kind in ("skin", "mail") else None)
    size = (Vector([max(v.co[i] for v in ob.data.vertices) for i in range(3)])
            - Vector([min(v.co[i] for v in ob.data.vertices) for i in range(3)])).length
    audit = dk.audit_decimate(ob, high=high, budget=int(budget * 1.03), dev_p95=max(0.003, dev / size),
                              dev_max=max(0.02, DEV_MAX / size), max_sliver=SLIVER)
    bpy.data.objects.remove(high)
    return pre, dec, audit


def reduce(dk, only=None):
    report = {}
    for name, (parts, budget, kind, crease) in REDUCED.items():
        if only and name not in only:
            continue
        bpy.ops.object.select_all(action="DESELECT")
        me = bpy.data.meshes.new(PREFIX + name)
        bm = bmesh.new()
        for i in parts:
            bm.from_mesh(bpy.data.objects["t_%02d" % i].data)
        if name in CUT:
            for where, way in CUT[name]:
                bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=where, plane_no=way,
                                       clear_outer=True)
            bmesh.ops.delete(bm, geom=_crumbs(bm, 400), context="FACES")
        bm.to_mesh(me)
        bm.free()
        ob = bpy.data.objects.new(PREFIX + name, me)
        ob["kind"] = kind
        _collection().objects.link(ob)
        bpy.context.view_layer.update()
        for layer in list(me.uv_layers):
            me.uv_layers.remove(layer)
        report[name] = reduce_object(dk, ob, budget, crease)
    return report


def run(kit):
    for o in list(_collection().objects):
        bpy.data.meshes.remove(o.data)
    spec = importlib.util.spec_from_file_location("decikit", kit)
    dk = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(dk)
    _nose_bar()
    sleeve("l", 3), sleeve("r", 2)
    hose("l", 8, 26, 9), hose("r", 7, 25, 14)
    skirt(), hem(), belt(), belt_tail()
    vambrace("l", 15), vambrace("r", 16)
    greave("l", 9), greave("r", 14)
    brow_band(), nose_bar()
    straps("l"), straps("r")
    knee_straps("l"), knee_straps("r")
    return reduce(dk)
