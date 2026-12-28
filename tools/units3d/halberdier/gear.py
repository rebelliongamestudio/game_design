"""The halberdier's halberd: the spearman's pole with a halberd's head, built in Blender.

`build()` makes `halberd`, the mesh the game shows, and `halberd_high`, the same head in fine detail, in the scene
of the spearman's gear, and replaces only those two. `bake(maps, spearman_maps)` then draws the fine head onto the
low one (`head_maps.py`) and gives `halberd` its material. Its origin is where the hand holds it and its spike
points up, as the spear's; the axe blade stands to +X and the fluke to -X. Metres.

The shaft, its iron shoe and the hand's place on it are the spear's (`../spearman/gear.py`), so a hand that holds
the spear holds the halberd; the halberd is shorter, since a halberd is. One description makes both heads: the low
one samples each curve in a few steps, the fine one in many, with its edges rounded, its rivets and its collars.
What a few triangles cannot hold comes back as a normal map, the way a detailed part on a small budget is made.
"""
import math
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent


def _spearman(name):
    """The spearman's script `name`, run under its own path: it finds its neighbours from there."""
    path = HERE.parent / "spearman" / name
    ns = {"__file__": str(path), "__name__": "spearman_" + path.stem}
    exec(compile(path.read_text(), str(path), "exec"), ns)
    return ns


G = _spearman("gear.py")
Mesh, M, SCENE, uv_of, pole, material = (G[k] for k in ("Mesh", "M", "SCENE", "uv_of", "pole", "material"))
GRIP, SHAFT_R = G["SPEAR_GRIP"], G["SHAFT_R"]

LEN = 2.2                                # the halberd from butt to point; the spear is 2.5
SPIKE, EYE, LANGET = 0.32, 0.27, 0.34    # the top spike, the socket round the shaft, the straps down the shaft
FOOT = LEN - SPIKE - EYE                 # the socket's foot, from the butt
EYE_X, EYE_Y = 0.0195, 0.018             # half the socket's width, towards the blade and across it
X0 = EYE_X - 0.002                       # where the blade and the fluke stand in the socket
ROOT = (0.124, 0.216)                    # the blade's root on the socket: from, to, over the socket's foot
HORNS = ((0.190, 0.300), (0.182, 0.030)) # the edge's upper and lower end: out from the shaft, over the socket's foot
PULL = ((0.100, 0.228), (0.076, 0.124))  # what the blade's upper and lower side are drawn in towards
BULGE, BEVEL, EDGE, SIDE = 0.027, 0.024, 8, 4    # the edge's curve, the width ground to it; the low blade's steps
THICK = (0.0065, 0.0035)                 # half the blade's thickness: at the root, where the bevel starts
SPIKE_AT = ((-0.010, 0.009, 0.009), (0.028, 0.0105, 0.0085), (0.068, 0.027, 0.0075), (0.190, 0.0175, 0.0055))
FLUKE = (0.175, 0.205, 0.166)            # the back spike: its root's height, its reach from the shaft, its point's height
FLUKE_AT = ((0.0, 0.030, 0.0055), (0.0525, 0.034, 0.0068))   # from the socket: half its height, half its thickness
STRAP = (0.007, 0.002, 0.0125, 0.0172)   # a langet: half its width, its chamfer, its foot in the shaft, its face
RIVETS = (-0.06, -0.17, -0.28)           # each langet's rivets, from the socket's foot
COLLARS = ((0.004, 0.020), (EYE - 0.036, EYE - 0.020))   # the socket's two raised bands
ROUND = (0.0009, 3)                      # the fine head's edges: the bevel's width, its segments
SPOT = (1.0, 0.0, 0.0)                   # where the halberd stands in the gear's scene, clear of the spear
PAD, GUTTER = 8, 6                       # pixels: the map's margin, and between two islands of the head


def _bezier(a, c, b, n):
    a, c, b = Vector(a), Vector(c), Vector(b)
    return [a * (1 - t) ** 2 + c * (2 * (1 - t) * t) + b * (t * t) for t in (i / n for i in range(n + 1))]


def _edge(n):
    """The cutting edge from its upper horn to its lower in `n` steps, and the line its bevel starts on, as
    (out, height). Near a horn the bevel's line runs back along the edge, so a horn is ground to a point."""
    top, low = (Vector(p) for p in HORNS)
    edge = [top.lerp(low, i / n) + Vector((BULGE * 4 * (i / n) * (1 - i / n), 0)) for i in range(n + 1)]
    run, inner = (top - low).length, []
    for i, p in enumerate(edge):
        d = (edge[min(i + 1, n)] - edge[max(i - 1, 0)]).normalized()
        near = max(0.0, 1 - i / n * run / 0.04) - max(0.0, 1 - (1 - i / n) * run / 0.04)
        inner.append(p - Vector((-d.y, d.x)) * BEVEL + d * (BEVEL * .5 * near))
    return edge, inner


def _stations(st, sub, smooth):
    """The stations of a loft with `sub` steps between each two: straight, or through them in a smooth curve."""
    out = []
    for k in range(len(st) - 1):
        p = [Vector(st[min(max(k + j, 0), len(st) - 1)]) for j in (-1, 0, 1, 2)]
        for i in range(sub):
            t = i / sub
            out.append(tuple(.5 * (2 * p[1] + (p[2] - p[0]) * t + (2 * p[0] - 5 * p[1] + 4 * p[2] - p[3]) * t * t
                                   + (3 * p[1] - p[0] - 3 * p[2] + p[3]) * t ** 3) if smooth else p[1].lerp(p[2], t)))
    return out + [tuple(st[-1])]


def head(m, fine=False):
    """The halberd's iron: socket, spike, blade, fluke and two langets. Returns the faces the grinder left bright."""
    bm, z = m.bm, FOOT - GRIP
    V = lambda x, y, h: bm.verts.new((x, y, z + h))
    skin = lambda rings: [f for a, b in zip(rings, rings[1:]) for f in m.bridge(a, b)]
    fan = lambda ring, tip: [bm.faces.new((a, b, tip)) for a, b in zip(ring, ring[1:] + ring[:1])]

    # the socket: a flat-sided sleeve, its foot drawn in to the shaft, its top a low shoulder the spike stands in
    def sleeve(h, sx, sy):
        c = min(.004, .4 * min(sx, sy)) if fine else 0
        if not c:
            return [V(sx, sy, h), V(-sx, sy, h), V(-sx, -sy, h), V(sx, -sy, h)]
        return [V(sx, sy - c, h), V(sx - c, sy, h), V(c - sx, sy, h), V(-sx, sy - c, h),
                V(-sx, c - sy, h), V(c - sx, -sy, h), V(sx - c, -sy, h), V(sx, c - sy, h)]
    eye = [(-.006, .012, .012), (0, EYE_X, EYE_Y), (EYE - .012, EYE_X, EYE_Y), (EYE + .004, .003, .003)]
    skin([sleeve(*s) for s in eye])
    for a, b in COLLARS if fine else ():
        skin([sleeve(h, EYE_X + e, EYE_Y + e) for h, e in ((a - .001, -.0005), (a, .0012), (b, .0012), (b + .001, -.0005))])

    # the spike: four-sided, a neck, a shoulder and a long taper
    lozenge = lambda h, wx, wy: [V(wx, 0, EYE + h), V(0, wy, EYE + h), V(-wx, 0, EYE + h), V(0, -wy, EYE + h)]
    leaf = _stations(SPIKE_AT + ((SPIKE - .004, .0012, .0008),), 6, True)
    rings = [lozenge(*s) for s in (leaf if fine else leaf[0:7:6] + leaf[9:19:3])]
    skin(rings)
    fan(rings[-1], V(0, 0, EYE + SPIKE))

    # the blade: a plate between its root, its two drawn-in sides and the line of its bevel; ground from there
    ns, ne = (14, 40) if fine else (SIDE, EDGE)
    edge, inner = _edge(ne)
    r1, r0 = Vector((X0, ROOT[1])), Vector((X0, ROOT[0]))
    up, dn = _bezier(r1, PULL[0], inner[0], ns), _bezier(r0, PULL[1], inner[-1], ns)
    out, grid, ground = [V(p.x, 0, p.y) for p in edge], {}, []
    for s in (1, -1):
        g = []
        for i in range(ns + 1):
            u, col = i / ns, []
            for j in range(ne + 1):
                v = j / ne
                p = (up[i] * (1 - v) + dn[i] * v + r1.lerp(r0, v) * (1 - u) + inner[j] * u
                     - (r1 * ((1 - u) * (1 - v)) + inner[0] * (u * (1 - v)) + r0 * ((1 - u) * v) + inner[-1] * (u * v)))
                # the low plate is one flat face: it has no corner but on its outline
                col.append(V(p.x, s * (THICK[0] + (THICK[1] - THICK[0]) * u ** .7), p.y) if fine or i == ns or j in (0, ne) else None)
            g.append(col)
        if fine:
            for i in range(ns):
                for j in range(ne):
                    bm.faces.new((g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1]))
        else:
            bm.faces.new([c[0] for c in g] + g[ns][1:] + [c[ne] for c in g[-2::-1]])
        ground += [bm.faces.new((g[ns][j], out[j], out[j + 1], g[ns][j + 1])) for j in range(ne)]
        grid[s] = g
    a, b = grid[1], grid[-1]
    for j in (0, ne):                      # the plate's rim along its upper side and its lower
        for i in range(ns):
            bm.faces.new((a[i][j], b[i][j], b[i + 1][j], a[i + 1][j]))
        bm.faces.new((a[ns][j], b[ns][j], out[j]))
    root = lambda col: col if fine else [col[0], col[ne]]
    bm.faces.new(root(a[0]) + root(b[0])[::-1])       # and across its root, inside the socket

    # the fluke: a four-sided point at the back, a shoulder just clear of the socket
    h, reach, tip = FLUKE
    diamond = lambda x, up_, across: [V(-X0 - x, 0, h + up_), V(-X0 - x, across, h), V(-X0 - x, 0, h - up_), V(-X0 - x, -across, h)]
    rings = [diamond(*s) for s in FLUKE_AT]
    skin(rings)
    fan(rings[-1], V(-reach, 0, tip))

    # the langets: two straps of the head's iron down the shaft's flats, riveted through it
    w, c, r0_, r1_ = STRAP
    for s in (1, -1):
        cut = lambda hh: [V(-w * s, s * r0_, hh), V((c - w) * s, s * r1_, hh), V((w - c) * s, s * r1_, hh), V(w * s, s * r0_, hh)]
        top, end = cut(.010), cut(-LANGET)
        point = V(0, s * (r0_ + .002), -LANGET - .014)
        for i in range(3):
            bm.faces.new((top[i], top[i + 1], end[i + 1], end[i]))
            bm.faces.new((end[i], end[i + 1], point))
        for hh in RIVETS if fine else ():
            dome = bmesh.ops.create_uvsphere(bm, u_segments=12, v_segments=6, radius=.0042)["verts"]
            for v in dome:
                v.co = Vector((v.co.x, s * (r1_ - .0006) + v.co.z * .55, z + hh + v.co.y))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return ground


def _islands(bm):
    """The low head cut into pieces that each lie nearly flat to one axis, as (faces, each corner's place on that
    axis' plane). Faces that look the same way and touch are one piece."""
    bm.normal_update()
    way = {f: max(range(3), key=lambda k: abs(f.normal[k]) * (1.25 if k == 1 else 1.0)) for f in bm.faces}
    key = {f: (way[f], f.normal[way[f]] > 0) for f in bm.faces}
    left, out = set(bm.faces), []
    for first in bm.faces:                 # in the mesh's own order, so that every build lays the same map
        if first not in left:
            continue
        left.discard(first)
        todo, piece = [first], []
        while todo:
            f = todo.pop()
            piece.append(f)
            for e in f.edges:
                for g in e.link_faces:
                    if g in left and key[g] == key[f]:
                        left.discard(g)
                        todo.append(g)
        ax = [k for k in range(3) if k != key[piece[0]][0]]
        flat = {lp: Vector((lp.vert.co[ax[0]], lp.vert.co[ax[1]])) for f in piece for lp in f.loops}
        area = sum((flat[f.loops[1]] - flat[f.loops[0]]).cross(flat[f.loops[2]] - flat[f.loops[0]]) for f in piece)
        if area < 0:                       # every piece is laid the same way round, so no texel is mirrored
            flat = {lp: Vector((-p.x, p.y)) for lp, p in flat.items()}
        out.append((piece, flat))
    return out


def _unwrap(m):
    """The low head's texels: its pieces side by side over the map's upper part, one scale for all of them, and
    an edge sharp wherever two pieces meet. Returns the scale, pixels a metre."""
    bm = m.bm
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    pieces = _islands(bm)
    box = []
    for piece, flat in pieces:
        lo = Vector((min(p.x for p in flat.values()), min(p.y for p in flat.values())))
        hi = Vector((max(p.x for p in flat.values()), max(p.y for p in flat.values())))
        box.append((lo, hi - lo))
    order = sorted(range(len(pieces)), key=lambda i: -box[i][1].y)
    wide, tall = M["SIZE"] - 2 * PAD, M["SHAFT"][1] - 2 * PAD

    def shelves(scale):
        x = y = row = 0.0
        at = {}
        for i in order:
            w, h = box[i][1].x * scale + GUTTER, box[i][1].y * scale + GUTTER
            if x + w > wide:
                x, y, row = 0.0, y + row, 0.0
            at[i] = (x, y)
            x, row = x + w, max(row, h)
        return at if y + row <= tall else None

    scale = next(s for s in range(4000, 100, -20) if shelves(s))
    at = shelves(scale)
    owner = {}
    for i, (piece, flat) in enumerate(pieces):
        (lo, size), (px, py) = box[i], at[i]
        for f in piece:
            owner[f] = i
            for lp in f.loops:
                p = flat[lp]
                lp[m.uv].uv = uv_of(PAD + px + (p.x - lo.x) * scale, PAD + py + (lo.y + size.y - p.y) * scale)
    for f in bm.faces:
        f.smooth = True
    for e in bm.edges:
        e.smooth = len({owner[f] for f in e.link_faces}) == 1
    return scale


def _joined(name, parts):
    """One object of several, each part's edges and texels kept as it was finished; the parts are removed."""
    bm = bmesh.new()
    for ob in parts:
        bm.from_mesh(ob.data)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(parts[0].data.materials[0])
    out = bpy.data.objects.new(name, me)
    bpy.data.scenes[SCENE].collection.objects.link(out)
    for ob in parts:
        old = ob.data
        bpy.data.objects.remove(ob)
        bpy.data.meshes.remove(old)
    return out


def halberd(mat):
    """The halberd the game shows. The shaft is round, so its eight sides shade as one; the head's faces shade
    as one within a piece of its map and meet in an edge where two pieces do, as a baked normal map needs."""
    shaft, iron = Mesh(), Mesh()
    pole(shaft, FOOT)
    head(iron)
    scale = _unwrap(iron)
    ob = _joined("halberd", [shaft.finish("halberd_pole", mat, 50), iron.finish("halberd_head", mat, None)])
    ob.location = SPOT
    return ob, scale


def fine(mat):
    """The same head in fine detail, for the bake: every curve in many steps, the socket's corners cut, its two
    collars, the rivets' heads, and every edge that is neither a knife's nor nearly flat rounded."""
    iron = Mesh()
    layer, weight = iron.bm.faces.layers.float.new("ground"), iron.bm.edges.layers.float.new("bevel_weight_edge")
    for f in head(iron, fine=True):
        f[layer] = 1.0
    for e in iron.bm.edges:
        if len(e.link_faces) == 2 and math.radians(22) < e.calc_face_angle() < math.radians(140):
            e[weight] = 1.0
    ob = iron.finish("halberd_high", mat, 30)
    ob.location = SPOT
    bevel = ob.modifiers.new("Bevel", "BEVEL")
    bevel.limit_method, bevel.width, bevel.segments, bevel.harden_normals = "WEIGHT", ROUND[0], ROUND[1], True
    ob.modifiers.new("WeightedNormal", "WEIGHTED_NORMAL").keep_sharp = True
    ob.hide_render = True
    return ob


def build():
    scene = bpy.data.scenes.get(SCENE) or bpy.data.scenes.new(SCENE)
    for name in ("halberd", "halberd_high"):
        old = scene.objects.get(name)
        if old:
            me = old.data
            bpy.data.objects.remove(old)
            bpy.data.meshes.remove(me)
    plain = bpy.data.materials.get("halberd_plain") or bpy.data.materials.new("halberd_plain")
    low, scale = halberd(plain)
    high = fine(plain)
    tris = lambda ob: sum(len(p.vertices) - 2 for p in ob.data.polygons)
    return {"halberd": (tris(low), [round(d, 3) for d in low.dimensions]), "halberd_high": tris(high), "pixels_a_metre": scale}


def bake(maps, spearman_maps, size=None, samples=24):
    """Draw the fine head onto the low one and give `halberd` its material: `halberd_{base,normal,orm}.png` in
    `maps`, the head from the bake and the shaft's and the shoe's rows from the spearman's maps."""
    ns = {"__file__": str(HERE / "head_maps.py"), "M": M, "SCENE": SCENE}
    exec(compile((HERE / "head_maps.py").read_text(), ns["__file__"], "exec"), ns)
    out = ns["write"](Path(maps), Path(spearman_maps), size or M["SIZE"], samples)
    low = bpy.data.scenes[SCENE].objects["halberd"]
    low.data.materials[0] = material(Path(maps), "halberd")
    return out
