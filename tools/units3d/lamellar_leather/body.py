"""Step 2 for both men: the game mesh, part by part, in the import's own pose at the game's height. After `source.py` and
the mail soldier's `trim.py`, in the same Blender: `run("lamellar", KIT)` with the path of the decimation kit.

The ways are the mail soldier's (`mail_soldier/build.py`, whose tools this file uses): what bends is laid anew as grids
of quads on the import's outer surface, the rest is the import's part reduced to a budget and held to the kit's audit.
Only the left arm and leg are made. The right ones are their mirror (`join.py`), on the same place in the atlas.
Each object `<key>_lp_<name>` carries its material class in the property `kind`.
"""
import importlib.util
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

from shapes import LIFT, NECK, STEEP, THROAT
from source import Man, arrays

HERE = Path(__file__).resolve().parent


def module(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


ms = module("mail_build", HERE.parent / "mail_soldier" / "build.py")
Y, Z = np.array([0, 1.0, 0]), np.array([0, 0, 1.0])
DEG = np.pi / 180

# The belt's edges by the angle round the waist (0 in front, 90 his left), read off the import unrolled.
BELT = {"lamellar": {"at": (-180, -120, -90, -60, -30, -10, 10, 30, 60, 90, 120, 180),
                     "top": (1.096, 1.096, 1.088, 1.068, 1.048, 1.036, 1.032, 1.040, 1.068, 1.092, 1.097, 1.096),
                     "low": (1.066, 1.065, 1.058, 1.040, 1.017, 1.003, 1.000, 1.008, 1.037, 1.060, 1.065, 1.066)},
        "leather": {"at": (-180, -90, -60, -30, -10, 10, 30, 60, 90, 180),
                    "top": (1.102, 1.106, 1.104, 1.098, 1.095, 1.094, 1.097, 1.103, 1.106, 1.102),
                    "low": (1.073, 1.075, 1.070, 1.059, 1.052, 1.052, 1.060, 1.070, 1.074, 1.073)}}
WAIST = {"lamellar": (0,), "leather": (1,)}             # the part the belt is carved on
SKIRT = {"lamellar": dict(part=7, slit=0.885, spread=(0.055, -0.045), levels=(0.975, 0.945, 0.915, 0.885, 0.857, 0.83, 0.802, 0.775, 0.752, 0.73), foot=(0.75, 0.675)),
         "leather": dict(part=0, slit=0.905, spread=(0.02, -0.05), levels=(0.99, 0.965, 0.935, 0.905, 0.877, 0.848, 0.82, 0.792, 0.765), foot=(0.77, 0.70))}


def edge(man, which, angles):
    b = BELT[man.name]
    return np.interp((np.degrees(angles) + 180) % 360 - 180, b["at"], b[which])


def lay(name, rows, kind, closed=True):
    """Quads over the rows, their faces away from the rows' middles."""
    rows = [np.asarray(r, float) for r in rows]
    v, f, uv = ms._grid(rows, closed)
    m = len(rows[0])
    out = 0.0
    for t in f:
        a, b, c = (np.array(v[i]) for i in t[:3])
        ring = rows[t[0] // m]
        out += np.cross(b - a, c - a) @ ((a + c) / 2 - ring.mean(0))
    if out < 0:
        f, uv = [t[::-1] for t in f], [t[::-1] for t in uv]
    return ms._object(name, v, f, kind, uv, turn=False)


# --- the arm: rings round an axis that runs with x ------------------------------------------------------------------
def arm_ring(man, x, angles, parts, cover=(), gap=0.006, centre=(0.03, 1.385)):
    """The sleeve's points at `x`; where the import leaves it out, `gap` under what covers it there."""
    c = Vector((x, *centre))
    for _ in range(3):
        r = np.array([np.nan if q is None else q for q in ms._ring(man.tree(parts), c, Y, Z, angles)])
        if cover:
            over = np.array([np.nan if q is None else q for q in ms._ring(man.tree(cover), c, Y, Z, angles)]) - gap
            r = np.where(np.isnan(r), over, np.fmin(r, over))
        r = ms._fill([None if np.isnan(q) else q for q in r])
        p = np.array(c)[None] + (np.sin(angles)[:, None] * Y + np.cos(angles)[:, None] * Z) * r[:, None]
        c = Vector((x, (p[:, 1].min() + p[:, 1].max()) / 2, (p[:, 2].min() + p[:, 2].max()) / 2))
    return p


def shrink(ring, x, k):
    mid = ring.mean(0)
    q = mid + (ring - mid) * k
    q[:, 0] = x
    return q


def sleeve(man, xs, end, parts, cover, first, cuff, floor=1.283):
    """From inside the armhole to the cuff. `first`: the nearest place to the body where the ring is clean."""
    ang = np.arange(18) / 18 * 2 * np.pi
    rows = []
    for x in xs:
        ring = arm_ring(man, min(max(x, first), end - 0.004), ang, parts, cover)
        row = shrink(ring, x, 1.0 if x >= first else 0.96)
        row[:, 2] = np.maximum(row[:, 2], floor if x < 0.24 else 0)         # in the armhole: not down over his side
        rows.append(row)
    for x, k in cuff:
        rows.append(shrink(arm_ring(man, end - 0.004, ang, parts, cover), x, k))
    return lay("sleeve_l", rows, "cloth")


def patch(man, name, part, xs, clean, centre, floor, kind, columns, lift=0.0, thick=0.006, nearest=0.0):
    """A plate that lies over the arm's upper side and is open below: at each `x` the import's part from its front edge
    over the top to its edge behind, with its own thickness. Past `clean` (two places) the import's edge is ragged;
    nothing is read nearer the body than `nearest`."""
    tree = man.tree((part,))
    fine = np.arange(-150, 151, 1.5) * DEG
    seen = []
    for x in xs:
        x = min(max(x, nearest), clean[1])
        r = np.array([np.nan if q is None else q for q in ms._ring(tree, Vector((x, *centre)), Y, Z, fine, 0.25)])
        r[centre[1] + np.cos(fine) * np.nan_to_num(r) < floor] = np.nan
        lo = hi = len(fine) // 2
        while lo > 1 and not np.isnan(r[lo - 2:lo]).all():
            lo -= 1
        while hi < len(fine) - 2 and not np.isnan(r[hi + 1:hi + 3]).all():
            hi += 1
        ok = np.flatnonzero(~np.isnan(r[lo:hi + 1])) + lo
        near = np.interp(fine, fine[ok], r[ok])
        seen.append((x, fine[ok[0]], fine[ok[-1]], np.convolve(np.pad(near, 2, mode="edge"), np.ones(5) / 5, "valid") + lift))
    own = [q for q in seen if q[0] >= clean[0]]                             # its edges run straight from end to end
    fit = [np.polyfit([q[0] for q in own], [q[k] for q in own], 2 if len(own) > 4 else 1) for k in (1, 2)]
    rows = []
    for x, q in zip(xs, seen):
        a = np.linspace(*(np.polyval(p, min(max(x, clean[0]), clean[1])) for p in fit), columns)
        rows.append((x, a, np.interp(a, fine, q[3])))

    def points(x, a, r, down=0.0):
        r = r - down
        q = np.stack([np.full(columns, x), centre[0] + np.sin(a) * r, centre[1] + np.cos(a) * r], 1)
        under = [q[0] - (0, np.sin(a[0]) * thick, np.cos(a[0]) * thick), q[-1] - (0, np.sin(a[-1]) * thick, np.cos(a[-1]) * thick)]
        return np.vstack([under[0], q, under[1]])

    first, last = rows[0], rows[-1]
    grid = [points(first[0], first[1], first[2], thick)] + [points(*r) for r in rows] + [points(last[0], last[1], last[2], thick)]
    return lay(name, grid, kind, closed=False)


# --- the waist and the skirts ----------------------------------------------------------------------------------------
def ring_at(man, part, angles, z):
    """Radii at a height that may differ round the ring."""
    z = np.broadcast_to(z, angles.shape)
    out = []
    for a, h in zip(angles, z):
        d, c = Vector((np.sin(a), -np.cos(a), 0)), Vector((ms.AXIS.x, ms.AXIS.y, h))
        hit = man.tree((part,)).ray_cast(c + d * 0.5, -d, 0.42)[0]
        out.append((hit - c).length if hit else None)
    return ms._fill(out)


def skirt(man):
    s = SKIRT[man.name]
    part, (right, left) = s["part"], s["spread"]

    def turn(z):
        """The columns from one edge of the front slit round to the other; above its top the edges meet."""
        drop = max(0.0, s["slit"] - z)
        at = (-0.0015, -0.0015) if drop == 0 else (0.001 + right * drop, -0.004 + left * drop)
        return np.linspace(np.arctan2(at[0], 0.17), 2 * np.pi + np.arctan2(at[1], 0.17), ms.COLUMNS)

    rows = []
    a = turn(1.0)
    low = edge(man, "low", a)
    top = ring_at(man, part, a, low - 0.012)
    for up, back in ((0.022, 0.018), (0.006, 0.011)):           # in under the belt
        rows.append(ms._points(a, top - back, low + up))
    rows.append(ms._points(a, top, low - 0.012))
    between = (low - 0.012 + s["levels"][0]) / 2
    rows.append(ms._points(a, ring_at(man, part, a, between), between))
    foot = ms._foot(man.tree((part,)), turn(s["foot"][0]), *s["foot"])
    foot[[0, -1]] = foot[[1, -2]]
    for z in s["levels"]:
        a = turn(z)
        r = ring_at(man, part, a, z)
        r[0], r[-1] = r[1], r[-2]
        if z > s["slit"]:
            r[0] = r[-1] = (r[0] + r[-1]) / 2
        rows.append(ms._points(a, r, z))
    a = turn(s["foot"][0] - 0.03)
    foot = np.median([np.roll(foot, k) for k in (-1, 0, 1)], axis=0)
    r = ring_at(man, part, a, s["levels"][-1]) + 0.003
    r[0], r[-1] = r[1], r[-2]
    rows += [ms._points(a, r, foot), ms._points(a, r - 0.007, foot + 0.002), ms._points(a, r - 0.016, foot + 0.030)]
    ob = lay("skirt", rows, "cloth", closed=False)
    bm = bmesh.new()                                            # above the slit its two edges are one
    bm.from_mesh(ob.data)
    bmesh.ops.remove_doubles(bm, verts=[v for v in bm.verts if v.co.z > s["slit"] + 0.002 and v.co.y < -0.1], dist=0.0008)
    bm.to_mesh(ob.data)
    bm.free()
    return ob


def belt(man):
    a = np.arange(32) / 32 * 2 * np.pi
    high, low = edge(man, "top", a), edge(man, "low", a)
    r = ring_at(man, WAIST[man.name][0], a, (high + low) / 2)
    turn = np.minimum(a, 2 * np.pi - a)
    front = turn < 32 * DEG                                     # behind buckle and loop the band runs straight on
    ok = np.flatnonzero(~front)
    line = np.interp(a, a[ok], r[ok], period=2 * np.pi)
    r = np.where(front, np.minimum(r, line), r)
    r = (np.roll(r, 1) + 2 * r + np.roll(r, -1)) / 4
    r = r + 0.0025
    return lay("belt", [ms._points(a, r - 0.008, high - 0.001), ms._points(a, r, high), ms._points(a, r, low), ms._points(a, r - 0.008, low + 0.001)], "leather")


def strap_end(man, name, part, at, mid, half, over):
    """A strap's end that lies along the skirt: cuts of four points, as the hanging one has them."""
    angles = np.linspace(at[0], at[1], 13) * DEG
    zs = np.interp(angles, np.linspace(at[0], at[1], len(mid)) * DEG, mid)
    tree, rows = man.tree((part,)), []
    far = []
    for a, z in zip(angles, zs):
        d, c = Vector((np.sin(a), -np.cos(a), 0)), Vector((ms.AXIS.x, ms.AXIS.y, z))
        hits = [tree.ray_cast(c + Vector((0, 0, q)) + d * 0.5, -d, 0.42)[0] for q in (-0.005, 0, 0.005)]
        far.append(np.median([(Vector((h.x, h.y, z)) - c).length for h in hits if h]) if any(hits) else np.nan)
    far = np.array(far)
    ok = ~np.isnan(far)
    far = np.interp(np.arange(len(far)), np.flatnonzero(ok), far[ok])
    far = np.convolve(np.pad(far, 1, mode="edge"), (0.25, 0.5, 0.25), "valid")
    for i, (a, z, r) in enumerate(zip(angles, zs, far)):
        w = half * (0.55 if i == len(angles) - 1 else 1)
        d = np.array([np.sin(a), -np.cos(a), 0])
        o = np.array([ms.AXIS.x, ms.AXIS.y, 0])
        rows.append([o + d * (r - over) + Z * (z + w), o + d * r + Z * (z + w), o + d * r + Z * (z - w), o + d * (r - over) + Z * (z - w)])
    v, f, n = [], [], 0                                          # on the game's own belt and skirt it lies free, not in them
    for o in ("skirt", "belt"):
        p, q, _ = arrays(bpy.data.objects[ms.PREFIX + o].data)
        v.append(p), f.append(q + n)
        n += len(p)
    below = BVHTree.FromPolygons([tuple(p) for p in np.concatenate(v)], np.concatenate(f).tolist())
    for row in rows:
        need = 0.0
        for p in (row[1], row[2]):
            c, d = Vector((ms.AXIS.x, ms.AXIS.y, p[2])), Vector((p[0] - ms.AXIS.x, p[1] - ms.AXIS.y, 0))
            hit = below.ray_cast(c + d.normalized() * 0.5, -d.normalized(), 0.42)[0]
            if hit is not None:
                need = max(need, (hit - c).length + 0.0085 - d.length)
        out = np.array((row[1][0] + row[2][0] - 2 * ms.AXIS.x, row[1][1] + row[2][1] - 2 * ms.AXIS.y, 0))
        row[:] = [p + out / np.linalg.norm(out) * need for p in row]
    return capped(name, rows, "leather")


def capped(name, rows, kind):
    v, f, uv = ms._grid(rows, True)
    n = len(v)
    ob = lay(name, rows, kind)
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bm.verts.ensure_lookup_table()
    layer = bm.loops.layers.uv.active
    face = bm.faces.new([bm.verts[i] for i in range(n - 4, n)])
    for l, q in zip(face.loops, ((0, 0), (0.02, 0), (0.02, 0.005), (0, 0.005))):
        l[layer].uv = q
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    first = np.mean(rows[0], axis=0)                            # its second and third corners look away from the body
    face = min(bm.faces, key=lambda q: (q.calc_center_median() - Vector(np.mean([rows[0][1], rows[0][2], rows[1][1], rows[1][2]], axis=0))).length)
    if face.normal.dot(Vector(np.mean([rows[0][1], rows[0][2]], axis=0) - first)) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    bm.to_mesh(ob.data)
    bm.free()
    return ob


def hanging_end(man, part, box):
    """The strap that hangs from the belt: eight cuts of four corners, first inner right, then outer (as `rig.py` reads it)."""
    v = np.array([p.co for p in man.source(part).data.vertices])
    (x0, x1), (z0, z1) = box
    v = v[(v[:, 0] > x0) & (v[:, 0] < x1) & (v[:, 1] < -0.1)]
    rows = []
    for z in np.linspace(z1, z0, 8):
        near = v[np.abs(v[:, 2] - z) < 0.006]
        a, b = np.percentile(near[:, 0], (4, 96))
        y = np.percentile(near[:, 1], 30)
        rows.append([(a, y + 0.006, z), (a, y, z), (b, y, z), (b, y + 0.006, z)])
    rows = np.array(rows)
    rows[:, :, 0] = np.stack([np.full(4, 0)] * 8) + np.median(rows[:, :, 0], axis=0)
    return capped("belt_tail", rows, "leather")


# --- the cuirass -----------------------------------------------------------------------------------------------------


def ray(a, h):
    """From where and which way the cuirass is looked at: `h` is the height up to LIFT, and the rays' climb above it."""
    climb = max(0.0, h - LIFT) * STEEP
    return Vector((ms.AXIS.x, ms.AXIS.y, min(h, LIFT))), Vector((np.sin(a) * np.cos(climb), -np.cos(a) * np.cos(climb), np.sin(climb)))


def look(tree, a, h, reach=0.45):
    c, d = ray(a, h)
    hit = tree.ray_cast(c + d * reach, -d, reach - 0.04)
    return (hit[0] - c).length if hit[0] is not None else np.nan


# What follows is read off the import seen along `ray`, the angle by the height; both sides of him alike.
CUIRASS = {
    "lamellar": {
        "parts": (0, 17), "kind": "lames",
        "columns": (0, 10, 20, 30, 40, 50, 57, 60, 65, 72, 80, 90, 100, 108, 116, 123, 128, 131, 140, 150, 160, 170, 180),
        "hole": {"at": (57, 60, 70, 80, 100, 108, 116, 123, 128, 131), "low": (1.345, 1.285, 1.266, 1.260, 1.260, 1.268, 1.292, 1.315, 1.335, 1.362),
                 "high": (1.350, 1.388, 1.411, 1.417, 1.418, 1.413, 1.405, 1.393, 1.380, 1.365)},
        # the cords of the front and the back, each by angle and height
        "lines": [((0, 30, 70, 90, 110, 180), (h0, h0 - .002, h0 - .010, h0 - .008, h0 - .001, h0)) for h0 in (1.103, 1.147, 1.191, 1.232)]
        + [((0, 30, 60, 75, 110, 180), (1.273, 1.272, 1.264, 1.260, 1.274, 1.275)), ((0, 30, 57, 120, 140, 180), (1.308, 1.306, 1.296, 1.302, 1.308, 1.313)),
           ((0, 30, 55, 128, 150, 180), (1.343, 1.340, 1.327, 1.325, 1.342, 1.350)), ((0, 30, 55, 132, 150, 180), (1.374, 1.371, 1.355, 1.357, 1.370, 1.377))],
        "split": 6},                                                        # the lines under the armhole's height
    "leather": {
        "parts": (1,), "kind": "jerkin",
        "columns": (0, 9, 20, 32, 44, 53, 57, 60, 65, 72, 80, 90, 100, 110, 118, 123, 126, 134, 145, 156, 168, 180),
        "hole": {"at": (57, 60, 70, 80, 90, 100, 110, 118, 123, 126), "low": (1.345, 1.325, 1.299, 1.283, 1.277, 1.284, 1.299, 1.320, 1.338, 1.354),
                 "high": (1.350, 1.362, 1.373, 1.380, 1.386, 1.396, 1.393, 1.376, 1.364, 1.358)},
        "lines": [((0, 45, 78, 98, 139, 180), (a, b, c, c, b, a)) for a, b, c in
                  ((1.133, 1.130, 1.125), (1.170, 1.165, 1.156), (1.205, 1.197, 1.187), (1.236, 1.231, 1.220), (1.272, 1.265, 1.255), (1.297, 1.290, 1.272))],
        "split": 6}}
COLLAR = {"lamellar": dict(parts=(1, 18), wide=0.128, low=-0.012, slit=1.452), "leather": dict(parts=(13,), wide=0.2, low=-0.012, slit=1.462)}


def bands_all_round(man):
    """The leather's bands behind are four heavy ones in the import; the final picture's are the front's, all round. So
    the front's bands are bent round to the back, each half from the lacing's edge, on the back's own shape."""
    me = bpy.data.objects["%s_t_01" % man.key].data
    if me.get("banded"):
        return
    v, f, _ = arrays(me)
    tree = BVHTree.FromPolygons([tuple(p) for p in v], f.tolist())
    hs = np.arange(1.08, 1.335, 0.005)

    def shape(a):                                               # the body under the bands, without their steps
        r = np.array([look(tree, a, h) for h in hs])
        ok = ~np.isnan(r)
        return np.polyval(np.polyfit(hs[ok], r[ok], 3), hs)

    front, back = np.arange(13, 80, 3.0), np.arange(98, 181, 3.0)
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.faces.ensure_lookup_table()
    mid = np.array([q.calc_center_median() for q in bm.faces])
    a = np.degrees(around(mid))
    banded = (mid[:, 2] > 1.085) & (mid[:, 2] < 1.297)
    new = bmesh.new()
    for s in (1, -1):
        rf = np.array([shape(s * x * DEG) for x in front])
        rb = np.array([shape(s * x * DEG) for x in back])
        part = bmesh.new()
        part.from_mesh(me)
        part.faces.ensure_lookup_table()
        keep = banded & (s * a > 13) & (s * a < 79)
        bmesh.ops.delete(part, geom=[part.faces[i] for i in np.flatnonzero(~keep)], context="FACES")
        for p in part.verts:
            x, y = p.co.x, p.co.y - ms.AXIS.y
            fa, r = abs(np.degrees(np.arctan2(x, -y))), np.hypot(x, y)
            ba = 180 - (fa - 13) * (82 / 66)
            j = np.interp(p.co.z, hs, np.arange(len(hs)))
            k = int(min(j, len(hs) - 2))
            t = j - k
            r += np.interp(ba, back, rb[:, k] * (1 - t) + rb[:, k + 1] * t) - np.interp(fa, front, rf[:, k] * (1 - t) + rf[:, k + 1] * t)
            p.co.x, p.co.y = s * np.sin(ba * DEG) * r, ms.AXIS.y - np.cos(ba * DEG) * r
        for q in part.faces:
            q.normal_flip()
        tmp = bpy.data.meshes.new("tmp")
        part.to_mesh(tmp)
        part.free()
        new.from_mesh(tmp)
        bpy.data.meshes.remove(tmp)
    bmesh.ops.delete(bm, geom=[bm.faces[i] for i in np.flatnonzero(banded & (np.abs(a) > 98))], context="FACES")
    tmp = bpy.data.meshes.new("tmp")
    new.to_mesh(tmp)
    new.free()
    bm.from_mesh(tmp)
    bpy.data.meshes.remove(tmp)
    bm.to_mesh(me)
    bm.free()
    if "custom_normal" in me.attributes:
        me.attributes.remove(me.attributes["custom_normal"])
    me["banded"] = True
    me.update()


def cuirass(man):
    """One lattice round the body: rows along the cords or the bands, which stand out as they do on the import, the
    armholes left open and every edge turned in."""
    t = CUIRASS[man.name]
    v, f, n = [], [], 0
    for i in t["parts"]:
        a, b, _ = arrays(bpy.data.objects["%s_t_%02d" % (man.key, i)].data)
        v.append(a), f.append(b + n)
        n += len(a)
    v, f = np.concatenate(v), np.concatenate(f)
    mid = v[f].mean(1)
    if man.name == "lamellar":
        f = f[~((np.abs(mid[:, 0]) > 0.137) & (mid[:, 2] > 1.396))]         # the shoulder guards are their own plates
    tree = BVHTree.FromPolygons([tuple(p) for p in v], f.tolist())
    half = np.array(t["columns"], float)
    deg = np.concatenate([-half[:0:-1], half[:-1]])                         # -180 ... 170
    side = np.abs(deg)
    hole = t["hole"]
    inside = (side > hole["at"][0]) & (side < hole["at"][-1])
    low, high = np.interp(side, hole["at"], hole["low"]), np.interp(side, hole["at"], hole["high"])
    neck = np.interp(side, *NECK[man.name])
    for j in np.flatnonzero(inside) if man.name == "lamellar" else ():      # the armhole's own edge, where the import has one
        hs = np.arange(1.24, neck[j], 0.0015)
        open_ = np.isnan([look(tree, deg[j] * DEG, h) for h in hs])
        i = int(np.argmin(np.abs(hs - (low[j] + high[j]) / 2)))
        if open_[i]:
            a, b = i, i
            while a > 0 and open_[a]:
                a -= 1
            while b < len(hs) - 1 and open_[b]:
                b += 1
            low[j], high[j] = np.clip(hs[a], low[j] - 0.015, low[j] + 0.015), np.clip(hs[b], high[j] - 0.015, high[j] + 0.015)
    lames = man.name == "lamellar"
    flat = np.arange(1.07, 1.305 if not lames else 1.262, 0.006)            # the body without its cords and steps
    shape = []
    for d in deg * DEG:
        r = np.array([np.nanmedian([look(tree, d + q, h) for q in (-2 * DEG, 0, 2 * DEG)]) for h in flat])
        ok = ~np.isnan(r)
        shape.append(np.poly1d(np.polyfit(flat[ok], r[ok], 3)))
    rows = [(edge(man, "top", deg * DEG) - 0.010, "body", -0.003, -1)]      # height, where its place is read, out, line
    last = len(t["lines"])
    for k, line in enumerate(t["lines"]):
        h = np.interp(side, *line)
        for step, at, out in (((-0.0065, -0.008, 0), (0, 0, 0.0033), (0.0065, 0.008, 0)) if lames else ((-0.0015, -0.006, -0.0006), (0.0015, 0.005, 0.0030))):
            rows.append((h + step, "body" if k < (5 if lames else 6) else at - step, out if k < (5 if lames else 6) or at else 0.0006, k))
        if k == t["split"] - 1:                                             # the armhole opens between these two
            mid_h = np.interp(side, (0, 57, 131, 180), (1.323, 1.313, 1.315, 1.329)) if lames else np.interp(side, (0, 57, 126, 180), (1.345, 1.349, 1.356, 1.355))
            rows += [(mid_h, 0, 0, k), (mid_h, 0, 0, last)]
    rim = 0.016 if lames else 0.006
    rows += [(neck - rim, -0.002, 0.0, last)] + ([(neck - rim + 0.0005, 0.004, 0.0022, last), (neck - 0.006, 0, 0.001, last)] if lames else []) + [(neck, -0.004, 0.0, last)]

    def far(a, h):
        got = [look(tree, a + d, h + q) for d in (-1.2 * DEG, 0, 1.2 * DEG) for q in (-0.001, 0.001)]
        return np.nanmedian(got) if not np.isnan(got).all() else np.nan

    verts, lifted = np.zeros((len(rows), len(deg), 3)), []
    for i, (h, at, out, k) in enumerate(rows):
        upper = k >= t["split"]
        h = np.minimum(h, neck)
        h = np.where(inside, np.maximum(h, high + 0.001) if upper else np.minimum(h, low - 0.001), h)
        if isinstance(at, str):
            r = np.array([q(x) for q, x in zip(shape, h)]) + out
        else:
            look_at = np.clip(h + at, None, neck - 0.003)
            look_at = np.where(inside, np.maximum(look_at, high + 0.005) if upper else np.minimum(look_at, low - 0.005), look_at)
            r = np.array([far(a, q) for a, q in zip(deg * DEG, look_at)])
            for j in np.flatnonzero(np.isnan(r)):                           # past a torn edge: the nearest place that is there
                for q in np.arange(0.002, 0.03, 0.002) * (1 if upper else -1):
                    r[j] = far(deg[j] * DEG, look_at[j] + q)
                    if not np.isnan(r[j]):
                        break
            r = np.interp(deg, deg[~np.isnan(r)], r[~np.isnan(r)], period=360)
            calm = np.median([np.roll(r, q) for q in (-2, -1, 0, 1, 2)], axis=0)        # a thread or a torn edge is no shape
            r = np.where(np.abs(r - calm) > 0.006, calm, r) + out
        lifted.append(upper)
        for j, a in enumerate(deg * DEG):
            c, d = ray(a, h[j])
            verts[i, j] = np.array(c + d * r[j])
        if upper and not lifted[i - 1]:                                     # beside the armhole the two rows are one
            both = (verts[i] + verts[i - 1]) / 2
            verts[i, ~inside] = verts[i - 1, ~inside] = both[~inside]
    m = len(deg)
    faces = []
    for i in range(len(rows) - 1):
        for j in range(m):
            q = (j + 1) % m
            if lifted[i + 1] and not lifted[i] and (inside[j] or inside[q]):
                continue                                                    # the armhole
            faces.append((i * m + j, i * m + q, (i + 1) * m + q, (i + 1) * m + j))
    me = bpy.data.meshes.new(ms.PREFIX + "cuirass")
    me.from_pydata(verts.reshape(-1, 3).tolist(), [], faces)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0022)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=0.0015)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if sum(q.normal.dot(q.calc_center_median() - Vector((0, 0.015, q.calc_center_median().z))) for q in bm.faces) < 0:
        bmesh.ops.reverse_faces(bm, faces=bm.faces)
    rimmed = [e for e in bm.edges if e.is_boundary]                         # every edge has the thickness of the stuff
    made = [g for g in bmesh.ops.extrude_edge_only(bm, edges=rimmed)["geom"] if isinstance(g, bmesh.types.BMVert)]
    for p in made:
        back = Vector((0, ms.AXIS.y, min(p.co.z, LIFT))) - p.co
        p.co += back.normalized() * 0.007
    bmesh.ops.triangulate(bm, faces=bm.faces)
    for q in bm.faces:
        q.smooth = True
    for e in bm.edges:
        crease = 32 if max(v.co.z for v in e.verts) < 1.302 else 78             # cords and bands, then the shoulders
        e.smooth = not (len(e.link_faces) == 2 and e.calc_face_angle(0.0) > crease * DEG)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(ms.PREFIX + "cuirass", me)
    ob["kind"] = t["kind"]
    ms._collection().objects.link(ob)
    return ob


def collar(man):
    """The tunic's neck: a ring from under the cuirass to its own upper edge, which dips to the tied slit in front."""
    c = COLLAR[man.name]
    v, f, n = [], [], 0
    for i in c["parts"]:
        a, b, _ = arrays(man.source(i).data)
        v.append(a), f.append(b + n)
        n += len(a)
    v, f = np.concatenate(v), np.concatenate(f)
    mid = v[f].mean(1)
    f = f[(np.abs(mid[:, 0]) < c["wide"]) & (mid[:, 2] > 1.40)]
    tree = BVHTree.FromPolygons([tuple(p) for p in v], f.tolist())
    deg = np.arange(-180, 180, 11.25)
    side = np.abs(deg)

    def far(a, z):
        o, d = Vector((0, ms.AXIS.y, z)), Vector((np.sin(a), -np.cos(a), 0))
        hit = tree.ray_cast(o + d * 0.3, -d, 0.27)[0]
        return (hit - o).length if hit else np.nan

    zs = np.arange(1.43, 1.60, 0.002)
    seen = np.array([[far(a * DEG, z) for z in zs] for a in deg])
    top = np.array([zs[np.flatnonzero(~np.isnan(r))[-1]] if (~np.isnan(r)).any() else np.nan for r in seen])
    top = np.where(side < 8, c["slit"], top)
    ok = ~np.isnan(top)
    top = np.interp(deg, deg[ok], top[ok], period=360)
    top = np.where(side < 20, top, np.minimum(top, (np.roll(top, 1) + np.roll(top, -1)) / 2 + 0.004)) - 0.002
    hs = np.interp(side, *NECK[man.name]) + c["low"]
    foot = []
    body = BVHTree.FromPolygons([tuple(p) for p in v], f.tolist())
    outer = man.tree(CUIRASS[man.name]["parts"])
    for a, h in zip(deg * DEG, hs):                                         # a finger's breadth in under the cuirass
        o, d = ray(a, h)
        r = look(outer, a, h - 0.004)
        foot.append(np.array(o + d * ((r if not np.isnan(r) else 0.2) - 0.013)))
    foot = np.array(foot)
    rows = [foot]
    for t in (0.3, 0.62, 0.88, 1.0):
        row = []
        for j, a in enumerate(deg * DEG):
            z = foot[j, 2] + (top[j] - foot[j, 2]) * t
            r = far(a, min(z, top[j] - 0.004))
            if np.isnan(r):
                r = np.nan
            row.append((z, r))
        row = np.array(row)
        good = ~np.isnan(row[:, 1])
        r = np.interp(deg, deg[good], row[good, 1], period=360)
        straight = np.hypot(foot[:, 0], foot[:, 1] - ms.AXIS.y)
        r = np.minimum(r, straight + (0.001 if t < 0.5 else 0.004))
        rows.append(np.stack([np.sin(deg * DEG) * r, ms.AXIS.y - np.cos(deg * DEG) * r, row[:, 0]], 1))
    inner = rows[-1] - np.array([0, ms.AXIS.y, 0])
    for k, down in ((0.95, 0.0), (0.90, 0.014), (0.80, 0.040)):
        q = inner * (k, k, 1) + (0, ms.AXIS.y, -down)
        rows.append(q)
    return lay("collar", rows, "collar")


def throat(man, me):
    """The head's mesh cut along the line down to which the import's skin is whole."""
    line = np.array(THROAT[man.name]).T
    bm = bmesh.new()
    bm.from_mesh(me)
    for (y0, z0), (y1, z1) in zip(line[:-1], line[1:]):
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, y0, z0), plane_no=(0, z0 - z1, y1 - y0))
    low = [f for f in bm.faces if f.calc_center_median().z < np.interp(f.calc_center_median().y, *line.T)]
    bmesh.ops.delete(bm, geom=low, context="FACES")
    bmesh.ops.delete(bm, geom=ms._crumbs(bm, 100), context="FACES")
    # where a strap lay on the skin the import has a slit with teeth: its edge is evened and drawn in a little
    rim = {v: [e.other_vert(v) for e in v.link_edges if e.is_boundary] for v in bm.verts
           if v.is_boundary and v.co.z < 1.625 and abs(v.co.z - np.interp(v.co.y, *line.T)) > 0.001}
    for _ in range(25):
        to = {v: sum((q.co for q in near), Vector()) / len(near) for v, near in rim.items() if near}
        for v, p in to.items():
            v.co = v.co.lerp(p, 0.6)
    for v in rim:
        v.co.x, v.co.y = v.co.x * 0.965, v.co.y * 0.965
    bm.to_mesh(me)
    bm.free()


def behind_the_strap(man, parts):
    """Skin a little behind that slit, so that one sees no hollow beside the strap."""
    a = np.arange(20) / 20 * 2 * np.pi
    rows = []
    for z in (1.50, 1.53, 1.56, 1.59, 1.62):
        c = Vector((0, -0.010, z))
        r = ms._fill(ms._ring(man.tree(parts), c, np.array([1.0, 0, 0]), np.array([0, -1.0, 0]), a, 0.2))
        r = np.minimum(r, 0.078 + 0.030 * np.clip((z - 1.53) / 0.06, 0, 1))
        r = np.where(np.cos(a) < 0.1, np.minimum(r, 0.050), r)              # behind the ears the head itself is whole
        r = np.minimum((np.roll(r, 1) + 2 * r + np.roll(r, -1)) / 4, r) - 0.007
        rows.append(np.stack([np.sin(a) * r, -0.010 - np.cos(a) * r, np.full(20, z)], 1))
    return lay("neck", rows, "skin")


def into_collar(man, ob):
    """The neck below that line: the head's own edge drawn down into the collar, so that no seam shows when he turns."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    on = lambda v: abs(v.co.z - np.interp(v.co.y, *THROAT[man.name])) < 0.004
    rim = [e for e in bm.edges if e.is_boundary and all(on(v) for v in e.verts)]
    print("throat", len(rim), "edges; open elsewhere", sum(e.is_boundary for e in bm.edges) - len(rim))
    start = None
    for t, k in ((0.25, 0.99), (0.6, 0.97), (1.0, 0.95)):
        got = bmesh.ops.extrude_edge_only(bm, edges=rim)["geom"]
        new = [g for g in got if isinstance(g, bmesh.types.BMVert)]
        rim = [g for g in got if isinstance(g, bmesh.types.BMEdge)]
        if start is None:
            start = {v: v.co.copy() for v in new}
        else:                                                   # each new point over the one it was drawn from
            start = {v: min(start.values(), key=lambda p: (p.xy - v.co.xy).length) for v in new}
        for v in new:
            p = start[v]
            v.co = (p.x * k, p.y * k, p.z + (1.440 - p.z) * t)
    for f in bm.faces:
        f.smooth = True
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
    bm.to_mesh(ob.data)
    bm.free()


def under(name, deep=0.016):
    """What of a part (the sleeve's first rings) would lie over the cuirass is drawn in under it."""
    me = bpy.data.objects[ms.PREFIX + "cuirass"].data
    tree = BVHTree.FromPolygons([tuple(p.co) for p in me.vertices], [tuple(p.vertices) for p in me.polygons])
    for v in bpy.data.objects[ms.PREFIX + name].data.vertices:
        x, y, z = v.co.x, v.co.y - ms.AXIS.y, v.co.z
        if x > 0.215:
            continue
        climb = np.arctan2(z - LIFT, np.hypot(x, y))
        o, d = ray(np.arctan2(x, -y), LIFT + climb / STEEP if z > LIFT else z)
        r, hit = (v.co - o).length, tree.ray_cast(o + d * 0.45, -d, 0.44)[0]
        if hit is not None and r > (hit - o).length - deep:
            v.co = o + d * ((hit - o).length - deep)


def settle():
    """The shoulders' edges stand off the sleeve in the import, and a dark gap shows there as soon as he moves: they are
    laid down to a few millimetres from it."""
    me = bpy.data.objects[ms.PREFIX + "sleeve_l"].data
    tree = BVHTree.FromPolygons([tuple(p.co) for p in me.vertices], [tuple(p.vertices) for p in me.polygons])
    for v in bpy.data.objects[ms.PREFIX + "cuirass"].data.vertices:
        s = 1 if v.co.x > 0 else -1
        k = np.clip((abs(v.co.x) - 0.125) / 0.045, 0, 1) * np.clip((v.co.z - 1.385) / 0.05, 0, 1)
        if not k:
            continue
        p = Vector((abs(v.co.x), v.co.y, v.co.z))
        q, _, _, d = tree.find_nearest(p)
        if d > 0.004 and p.z > q.z - 0.02:
            p = p.lerp(q, k * (1 - (0.004 + (d - 0.004) * 0.12) / d))
            v.co = (s * p.x, p.y, p.z)


def frame(name, at, along, up, out, half, thick=0.005, bar=0.005):
    """A buckle's square frame, standing on its strap."""
    at, along, up, out = (np.asarray(q, float) for q in (at, along, up, out))
    ring = [[at + along * (x * (half[0] - k)) + up * (y * (half[1] - k)) + out * h for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            for k, h in ((0, 0.0), (0, thick), (bar, thick), (bar, 0.001))]
    v, f, uv = ms._grid(ring, True)
    a, b, c = (np.array(v[i]) for i in f[4][:3])
    if np.cross(b - a, c - a) @ out < 0:
        f, uv = [t[::-1] for t in f], [t[::-1] for t in uv]
    return ms._object(name, v, f, "buckle", uv, turn=False)


def belt_buckle(man, deg, z):
    """The belt's buckle, laid on the belt and its point."""
    a = deg * DEG
    d = np.array([np.sin(a), -np.cos(a), 0])
    o = np.array([ms.AXIS.x, ms.AXIS.y, z])
    me = bpy.data.objects[ms.PREFIX + "belt_end"].data
    tree = BVHTree.FromPolygons([p.co for p in me.vertices], [tuple(p.vertices) for p in me.polygons])
    hit = tree.ray_cast(Vector(o + d * 0.4), Vector(-d), 0.4)[0]
    return frame("buckle", o + d * ((hit - Vector(o)).length - 0.0005), (np.cos(a), np.sin(a), 0), Z, d, (0.017, 0.0225))


def arm_strap(man):
    """The strap above the elbow's bend, once round the sleeve. The import has it on
    the bend itself, where a raised forearm would fold it in."""
    me = bpy.data.objects[ms.PREFIX + "sleeve_l"].data
    tree = BVHTree.FromPolygons([p.co for p in me.vertices], [tuple(p.vertices) for p in me.polygons])

    def strand(name, turn, mid, lift, half=0.0085):
        rows = []
        for a in turn * DEG:
            d = Vector((0, np.sin(a), np.cos(a)))
            row = []
            for dx, up in ((-half, -0.001), (-half, lift), (half, lift), (half, -0.001)):
                c = Vector((mid(a) + dx, 0.022, 1.373))
                hit = tree.ray_cast(c + d * 0.2, -d, 0.2)[0]
                row.append(np.array(c + d * ((hit - c).length + up)))
            rows.append(row)
        return rows

    rows = strand("a", np.arange(0, 360, 22.5), lambda a: 0.417, 0.0058, 0.0105)
    v, f, uv = ms._grid(rows + rows[:1], False)
    a, b, c = (np.array(v[i]) for i in f[1][:3])
    if np.cross(b - a, c - a) @ ((a + c) / 2 - np.array([(a + c)[0] / 2, 0.022, 1.373])) < 0:
        f, uv = [t[::-1] for t in f], [t[::-1] for t in uv]
    ms._object("armstrap_l", v, f, "leather", uv, turn=False)
    a = 215 * DEG
    d = np.array([0, np.sin(a), np.cos(a)])
    c = Vector((0.417, 0.022, 1.373))
    hit = tree.ray_cast(c + Vector(d) * 0.2, -Vector(d), 0.2)[0]
    frame("buckle_l_arm", np.array(c) + d * ((hit - c).length + 0.0075), (0, np.cos(a), -np.sin(a)), (1, 0, 0), d, (0.0125, 0.0135), 0.004, 0.0038)


# --- the leg ---------------------------------------------------------------------------------------------------------
def hose(man, parts, cover, zs, plate=None, bottom=None):
    """The left leg's hose: from the hip, hidden by the skirt, down into greave or boot (`plate`, from `bottom` on)."""
    ang = np.arange(ms.SOLE) / ms.SOLE * 2 * np.pi
    u, w = np.array([1.0, 0, 0]), np.array([0, 1.0, 0])
    rows, middles = [], {}

    def leg(ids):                                               # this leg alone: a ray would meet the other first
        v, f, n = [], [], 0
        for i in ids:
            a, b, _ = arrays(man.source(i).data)
            v.append(a), f.append(b + n)
            n += len(a)
        v, f = np.concatenate(v), np.concatenate(f)
        return BVHTree.FromPolygons([tuple(p) for p in v], f[v[f].mean(1)[:, 0] > 0.001].tolist())

    own = leg(parts)
    for z in zs:
        low = plate is not None and z < bottom
        c = Vector((0.105, 0.0 if z > 0.6 else 0.045, z))
        for _ in range(3):
            r = np.array([np.nan if q is None else q for q in ms._ring(man.tree(plate) if low else own, c, u, w, ang, 0.2)])
            if low:
                r = r - 0.011
                r = np.minimum(r, 0.05) if z < 0.1 else r
            elif cover:
                over = np.array([np.nan if q is None else q for q in ms._ring(man.tree(cover), c, u, w, ang, 0.2)]) - 0.006
                r = np.where(np.isnan(r), over, np.fmin(r, over))
            with np.errstate(divide="ignore"):                  # not past the middle, where the other leg begins
                r = np.where(np.sin(ang) < -0.05, np.fmin(r, (c.x - 0.006) / np.maximum(-np.sin(ang), 1e-6)), r)
            r = ms._fill([None if np.isnan(q) else q for q in r])
            p = np.array(c)[None] + (np.sin(ang)[:, None] * u + np.cos(ang)[:, None] * w) * r[:, None]
            c = Vector(((p[:, 0].min() + p[:, 0].max()) / 2, (p[:, 1].min() + p[:, 1].max()) / 2, z))
        if z > 0.75:                                            # inside the skirt: it need not meet the other
            over = np.sqrt((p[:, 0] / 0.165) ** 2 + ((p[:, 1] - 0.01) / 0.118) ** 2)
            p[:, :2] = (p[:, :2] - (0, 0.01)) / np.maximum(over, 1.0)[:, None] + (0, 0.01)
            p[:, 0] = np.maximum(p[:, 0], 0.004)
        rows.append(p)
        middles[z] = (c.x, c.y)
    ob = lay("hose_l", rows, "hose")
    for z, c in middles.items():
        ob["middle_%d" % round(z * 1000)] = c
    return ob


# --- what is reduced -------------------------------------------------------------------------------------------------
def cut(man, parts, keep, weld=0.0, least=400, planes=()):
    """A mesh of the trimmed parts' faces whose middles `keep` (an array of places -> bools) wants."""
    bm = bmesh.new()
    for i in parts:
        bm.from_mesh(bpy.data.objects["%s_t_%02d" % (man.key, i)].data)
    if weld:                                                    # the import's parts end on each other's edge
        bmesh.ops.remove_doubles(bm, verts=[v for v in bm.verts if v.is_boundary], dist=weld)
    bm.faces.ensure_lookup_table()
    mids = np.array([f.calc_center_median() for f in bm.faces])
    bad = np.flatnonzero(~keep(mids)) if keep else []
    bmesh.ops.delete(bm, geom=[bm.faces[i] for i in bad], context="FACES")
    for where, way in planes:
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=where, plane_no=way, clear_outer=True)
    bmesh.ops.delete(bm, geom=ms._crumbs(bm, least), context="FACES")
    me = bpy.data.meshes.new("cut")
    bm.to_mesh(me)
    bm.free()
    return me


def reduced(dk, man, name, me, budget, kind, crease, smooth=None, dev=None):
    me.name = ms.PREFIX + name
    while me.uv_layers:
        me.uv_layers.remove(me.uv_layers[0])
    ob = bpy.data.objects.new(ms.PREFIX + name, me)
    ob["kind"] = kind
    ms._collection().objects.link(ob)
    bpy.context.view_layer.update()
    bpy.ops.object.select_all(action="DESELECT")
    return ms.reduce_object(dk, ob, budget, crease, smooth, dev)


def into(ob, way, k=0.94):
    """The open edge of a hand drawn on by `way`, so that it goes into the sleeve."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    rim = [e for e in bm.edges if e.is_boundary]
    new = [g for g in bmesh.ops.extrude_edge_only(bm, edges=rim)["geom"] if isinstance(g, bmesh.types.BMVert)]
    mid = sum((v.co for v in new), Vector()) / len(new)
    for v in new:
        v.co = mid + (v.co - mid) * k + Vector(way)
    for f in bm.faces:
        f.smooth = True
    bm.to_mesh(ob.data)
    bm.free()


def around(mids):
    return np.arctan2(mids[:, 0] - ms.AXIS.x, -(mids[:, 1] - ms.AXIS.y))


def fit_nose_bar(man, helmet, face, top, gap=0.004):
    """The import's bar stands off the face: it is laid along the bridge of the nose, `gap` off it."""
    me = bpy.data.objects["%s_t_%02d" % (man.key, helmet)].data
    if me.get("fitted"):
        return
    v, f, _ = arrays(me)
    bar, nose = BVHTree.FromPolygons([tuple(p) for p in v], f.tolist()), man.tree((face,))
    zs = np.linspace(v[:, 2].min() + 0.002, top, 30)
    shift = []
    for z in zs:
        n = min((h.y for h in (nose.ray_cast(Vector((x, -0.5, z + q)), Vector((0, 1, 0)))[0] for q in (-0.002, 0, 0.002) for x in (-0.004, 0, 0.004)) if h), default=np.nan)
        b = bar.ray_cast(Vector((0, 0.0, z)), Vector((0, -1, 0)))[0]
        shift.append(n - gap - b.y if b else np.nan)
    shift = np.array(shift)
    ok = ~np.isnan(shift)
    shift = np.interp(zs, zs[ok], np.maximum(shift[ok], 0))
    shift = np.convolve(np.pad(shift, 3, mode="edge"), np.ones(7) / 7, "valid") * np.clip((top - zs) / 0.012, 0, 1)
    own = (v[:, 2] < top) & (np.abs(v[:, 0]) < 0.024) & (v[:, 1] < -0.10)
    v[own, 1] += np.interp(v[own, 2], zs, shift)
    me.vertices.foreach_set("co", v.astype(np.float32).ravel())
    me["fitted"] = True
    me.update()
    return np.round(shift * 1000, 1).tolist()


def tuck(man, part):
    """The stocking inside the shoe's mouth drawn in, so that the ankle can bend under the greave."""
    me = bpy.data.objects["%s_t_%02d" % (man.key, part)].data
    if me.get("tucked"):
        return
    mid = np.array((0.155, 0.055))
    for v in me.vertices:
        k = 1 - 0.20 * np.clip((v.co.z - 0.062) / 0.026, 0, 1)
        v.co.x, v.co.y = mid + (np.array(v.co.xy) - mid) * k
    me["tucked"] = True
    me.update()


def lamellar(dk, man):
    tuck(man, 15)
    report = {"nose": fit_nose_bar(man, 4, 12, 1.690)}
    over = (0, 11, 14)
    sleeve(man, (0.118, 0.145, 0.17, 0.20, 0.235, 0.272, 0.31, 0.35, 0.385, 0.415, 0.44, 0.465, 0.495, 0.53, 0.58, 0.64, 0.688),
           0.694, (1,), over, 0.145, ((0.694, 0.96), (0.690, 0.90), (0.66, 0.86)), 1.245)
    patch(man, "guard_l", 0, (0.114, 0.135, 0.16, 0.19, 0.22, 0.25, 0.28, 0.31, 0.332), (0.145, 0.326), (0.02, 1.36), 1.398, "steel", 17)
    patch(man, "splint_l", 14, (0.511, 0.53, 0.58, 0.64, 0.69, 0.703), (0.518, 0.696), (0.0, 1.40), 1.36, "steel", 13, thick=0.004, nearest=0.518)
    hose(man, (3,), (), (0.95, 0.88, 0.8, 0.72, 0.65, 0.6, 0.56, 0.525, 0.485, 0.455, 0.42, 0.385, 0.35, 0.28), (8,), 0.36)
    skirt(man), belt(man)
    strap_end(man, "belt_end", 0, (-12, 77), (1.027, 1.019, 1.006, 0.988, 0.967), 0.0145, 0.006)
    belt_buckle(man, -8, 1.026), arm_strap(man), cuirass(man), collar(man), under("sleeve_l"), under("collar", 0.010), settle()
    ms._tree = lambda ids, trimmed=False: man.tree(tuple(ids))
    ms.greave("l", 8)
    ms.straps("l", (0.327, 0.118))

    tables = {
        "head": ((5, 6, 12), None, 2000, "head", 53, 0, None, 100, ()),
        "helmet": ((4,), None, 1100, "plate", 32, 0, None, 100, ()),
        "hand_l": ((1,), lambda m: (m[:, 0] > 0.69) & ((m[:, 0] > 0.712) | (m[:, 1] < 0.0015)) & ((m[:, 0] > 0.725) | (m[:, 2] > 1.364)), 680, "skin", 52, 0, None, 400, (((0.698, 0, 0), (-1, 0, 0)),)),
        "shoe_l": ((9, 15), None, 760, "leather", 45, 0, None, 200, ()),
    }
    reduce_all(dk, man, tables, report)
    into(bpy.data.objects[ms.PREFIX + "hand_l"], (-0.035, 0, 0))
    return report


def leather(dk, man):
    report = {}
    sleeve(man, (0.118, 0.145, 0.17, 0.20, 0.235, 0.272, 0.31, 0.35, 0.385, 0.415, 0.44, 0.465, 0.49), 0.50, (11,), (3,), 0.172,
           ((0.505, 0.93), (0.528, 0.72)))
    bracer(man, 3)
    hose(man, (4, 17), (15,), (0.95, 0.88, 0.8, 0.72, 0.65, 0.6, 0.56, 0.525, 0.485, 0.455, 0.42, 0.39, 0.33), (2,), 0.385)
    skirt(man), belt(man)
    strap_end(man, "belt_end", 1, (-13, 38), (1.073, 1.074, 1.075, 1.060, 1.037), 0.0140, 0.006)
    belt_buckle(man, -7, 1.073), bands_all_round(man), cuirass(man), collar(man), under("sleeve_l"), under("collar", 0.010), settle()
    behind_the_strap(man, (7, 21))
    hanging_end(man, 1, ((0.030, 0.062), (0.945, 1.062)))
    ms._tree = lambda ids, trimmed=False: man.tree(tuple(ids))
    ms.knee_straps("l", ((0.518, 0.017),))

    tables = {
        "head": ((7, 21), None, 1700, "head", 53, 0, None, 100, ()),
        "chinstrap": ((16,), None, 560, "leather", 45, 2, 0.002, 200, (((0, 0, 1.514), (0, 0, -1)),)),
        "helmet": ((6,), lambda m: np.abs(m - (-0.092, 0.0025, 1.674)).max(1) > 0.006, 1060, "plate", 34, 0, None, 100, ()),
        "hand_l": ((5,), None, 680, "skin", 52, 0, None, 400, (((0.690, 0, 0), (-1, 0, 0)),)),
        "knee_l": ((15,), None, 320, "leather", 42, 2, 0.002, 200, (((0, 0.030, 0), (0, 1, 0)),)),
        "boot_l": ((2,), None, 1700, "leather", 45, 1, 0.002, 200, ()),
    }
    reduce_all(dk, man, tables, report)
    into(bpy.data.objects[ms.PREFIX + "hand_l"], (-0.030, 0, 0))
    return report


def bracer(man, part):
    """The laced bracer: a tapered tube with a turned-in edge at both ends, drawn to inside the elbow's so that
    nobody looks through it; its laces are baked."""
    ang = np.arange(20) / 20 * 2 * np.pi
    rows = []
    for x, at, k in ((0.550, 0.55, 0.22), (0.515, 0.505, 0.94), (0.494, 0.505, 0.99), (0.492, 0.505, 1.03), (0.497, 0.505, 1.04), (0.53, 0.53, 1.01),
                     (0.57, 0.57, 1.01), (0.62, 0.62, 1.01), (0.67, 0.67, 1.01), (0.706, 0.702, 1.05), (0.710, 0.702, 1.02), (0.695, 0.70, 0.95), (0.660, 0.68, 0.86)):
        rows.append(shrink(arm_ring(man, at, ang, (part,), centre=(0.0, 1.38)), x, k))
    return lay("vambrace_l", rows, "leather")


def reduce_all(dk, man, tables, report):
    for name, (parts, keep, budget, kind, crease, smooth, dev, least, planes) in tables.items():
        me = cut(man, parts, keep, 0.0005 if len(parts) > 1 else 0.0, least, planes)
        if name == "head":
            throat(man, me)
        report[name] = reduced(dk, man, name, me, budget, kind, crease, smooth, dev)
        if name == "head":
            into_collar(man, bpy.data.objects[ms.PREFIX + name])


def run(name, kit):
    man = Man(name)
    low = man.collection(man.key + "_low", man.collection(man.work))
    for o in list(low.objects):
        bpy.data.meshes.remove(o.data)
    ms.PREFIX = man.key + "_lp_"
    ms._collection = lambda: low
    dk = module("decikit", kit)
    return {"lamellar": lamellar, "leather": leather}[name](dk, man)
