"""The halberdier's halberd: the spearman's spear with a halberd's head, built in Blender.

`build(maps)` makes `halberd` in the scene of the spearman's gear and replaces only itself. Its origin is where the
hand holds it and its spike points up, as the spear's; the axe blade stands to +X and the fluke to -X. Metres.

The shaft, its iron shoe, its length, the hand's place on it, the material and the atlas are the spear's
(`../spearman/gear.py`, `../spearman/gear_maps.py`): only the head is new, so a hand that holds the spear holds
the halberd. The head's iron takes its texels from the spearhead's strip of that atlas, so no map is made for it.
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
LEN, GRIP, SHAFT_R = G["SPEAR_LEN"], G["SPEAR_GRIP"], G["SHAFT_R"]

SPIKE, EYE, LANGET = 0.32, 0.27, 0.34    # the top spike, the socket round the shaft, the straps down the shaft
FOOT = LEN - SPIKE - EYE                 # the socket's foot, from the butt
EYE_X, EYE_Y = 0.0195, 0.018             # half the socket's width, towards the blade and across it
ROOT = (0.124, 0.216)                    # the blade's root on the socket: from, to, over the socket's foot
WAIST = (0.080, 0.112, 0.236)            # the blade's narrowest: out from the shaft, its lower and upper side
HORNS = ((0.190, 0.300), (0.182, 0.030)) # the edge's upper and lower end: out from the shaft, over the socket's foot
BULGE, BEVEL, EDGE = 0.027, 0.024, 6     # the edge's curve, the width ground to it, its segments
THICK = (0.0065, 0.0045, 0.0035)         # half the blade's thickness: at the root, at the waist, where the bevel starts
FLUKE = (0.175, 0.205, 0.166)            # the back spike: its root's height, its reach from the shaft, its point's height
STRAP = (0.007, 0.002, 0.0125, 0.0172)   # a langet: half its width, its chamfer, its foot in the shaft, its face
RIVETS = (-0.07, -0.24)                  # each langet's two rivets, from the socket's foot
FACET = 6                                # degrees: forged iron meets in edges, however little its faces turn
SPOT = (1.0, 0.0, 0.0)                   # where the halberd stands in the gear's scene, clear of the spear


def _lay(m, faces, across, along):
    """The head's texels, from the spearhead's strip of the atlas. A corner's place across the head (its x and
    its y, added: the two faces of a plate lie a plate's thickness apart, and no face is a line) and its height
    are each read straight between two values: `across` is (place, share, place, share) of the strip's width,
    `along` the same of its length, 0 at the spear's point and 1 at its socket's foot."""
    x, y, w, h = M["HEAD"]
    (c0, u0, c1, u1), (z0, s0, z1, s1) = across, along
    for f in faces:
        for lp in f.loops:
            c = lp.vert.co
            u = u0 + (u1 - u0) * (c.x + c.y - c0) / (c1 - c0)
            s = s0 + (s1 - s0) * (c.z - z0) / (z1 - z0)
            lp[m.uv].uv = uv_of(x + w * min(max(u, .03), .97), y + h * min(max(s, .003), .997))


def _edge():
    """The cutting edge from its upper horn to its lower, and the line the bevel starts on, as (out, height)."""
    top, low = (Vector(p) for p in HORNS)
    edge = [top.lerp(low, i / EDGE) + Vector((BULGE * 4 * (i / EDGE) * (1 - i / EDGE), 0)) for i in range(EDGE + 1)]
    inner = []
    for i, p in enumerate(edge):
        d = (edge[min(i + 1, EDGE)] - edge[max(i - 1, 0)]).normalized()
        end = 1 if i == 0 else -1 if i == EDGE else 0           # a horn's bevel runs back along the edge too
        inner.append(p - Vector((-d.y, d.x)) * BEVEL + d * (BEVEL * .5 * end))
    return edge, inner


def head(m):
    """The halberd's iron: socket, spike, blade, fluke, and two langets with their rivets."""
    bm, z = m.bm, FOOT - GRIP
    V = lambda x, y, h: bm.verts.new((x, y, z + h))
    skin = lambda rings: [f for a, b in zip(rings, rings[1:]) for f in m.bridge(a, b)]
    fan = lambda ring, tip, flip=False: [bm.faces.new((b, a, tip) if flip else (a, b, tip)) for a, b in zip(ring, ring[1:] + ring[:1])]

    # the socket: a flat-sided sleeve, its foot drawn in to the shaft, its top a low shoulder the spike stands in
    box = lambda h, sx, sy: [V(sx, sy, h), V(-sx, sy, h), V(-sx, -sy, h), V(sx, -sy, h)]
    eye = skin([box(-.006, .012, .012), box(0, EYE_X, EYE_Y), box(EYE - .012, EYE_X, EYE_Y), box(EYE + .004, .003, .003)])
    _lay(m, eye, (-EYE_X - EYE_Y, .04, EYE_X + EYE_Y, .96), (z - .006, 1.0, z + EYE + .004, .72))

    # the spike: four-sided, a neck, a shoulder and a long taper
    lozenge = lambda h, wx, wy: [V(wx, 0, h), V(0, wy, h), V(-wx, 0, h), V(0, -wy, h)]
    rings = [lozenge(EYE - .010, .009, .009), lozenge(EYE + .028, .0105, .0085), lozenge(EYE + .068, .027, .0075),
             lozenge(EYE + .190, .0175, .0055)]
    spike = skin(rings) + fan(rings[-1], V(0, 0, EYE + SPIKE))
    _lay(m, spike, (-.027, .04, .027, .96), (z + EYE - .010, .68, z + EYE + SPIKE, 0.0))

    # the blade: a plate that thins from the root to the bevel, ground from there to the edge
    edge, inner = _edge()
    x0, out, (wx, w_low, w_up) = EYE_X - .002, [V(p.x, 0, p.y) for p in edge], WAIST
    blade, face = [], {}
    for s in (1, -1):
        up = [V(x0, s * THICK[0], ROOT[1]), V(wx, s * THICK[1], w_up)]
        low = [V(wx, s * THICK[1], w_low), V(x0, s * THICK[0], ROOT[0])]
        line = [V(p.x, s * THICK[2], p.y) for p in inner]
        flat = up + line + low
        blade.append(bm.faces.new(flat if s > 0 else flat[::-1]))
        for i in range(EDGE):
            q = (line[i], out[i], out[i + 1], line[i + 1])
            blade.append(bm.faces.new(q if s > 0 else q[::-1]))
        face[s] = (up, low, line)
    # the plate's rim between its two faces: along the upper side, along the lower side, and across the root
    (up, low, line), (up_b, low_b, line_b) = face[1], face[-1]
    blade += [bm.faces.new(q) for q in ((up[0], up_b[0], up_b[1], up[1]), (up[1], up_b[1], line_b[0], line[0]), (line[0], line_b[0], out[0]),
                                        (low_b[1], low[1], low[0], low_b[0]), (low_b[0], low[0], line[-1], line_b[-1]), (line_b[-1], line[-1], out[-1]),
                                        (up[0], low[1], low_b[1], up_b[0]))]
    _lay(m, blade, (x0, .50, HORNS[1][0] + BULGE, .05), (z + HORNS[1][1], .62, z + HORNS[0][1], .10))

    # the fluke: a four-sided point at the back, a shoulder just clear of the socket
    h, reach, tip = FLUKE
    diamond = lambda x, a, b: [V(x, 0, h + a), V(x, b, h), V(x, 0, h - a), V(x, -b, h)]
    rings = [diamond(-x0, .030, .0055), diamond(-.070, .034, .0068)]
    fluke = skin(rings) + fan(rings[-1], V(-reach, 0, tip))
    _lay(m, fluke, (-reach, .95, -x0, .50), (z + h - .034, .45, z + h + .034, .25))

    # the langets: two straps of the head's iron down the shaft's flats, riveted through it
    w, c, r0, r1 = STRAP
    straps = []
    for s in (1, -1):
        cut = lambda hh: [V(-w * s, s * r0, hh), V((c - w) * s, s * r1, hh), V((w - c) * s, s * r1, hh), V(w * s, s * r0, hh)]
        a, b = cut(.010), cut(-LANGET)
        tip = V(0, s * (r0 + .002), -LANGET - .014)
        straps += [bm.faces.new((a[i], a[i + 1], b[i + 1], b[i])) for i in range(3)]
        straps += [bm.faces.new((b[i], b[i + 1], tip)) for i in range(3)]
        for hh in RIVETS:
            ring = [V(.0045 * s, s * (r1 - .0004), hh), V(0, s * (r1 - .0004), hh - .0045), V(-.0045 * s, s * (r1 - .0004), hh), V(0, s * (r1 - .0004), hh + .0045)]
            straps += fan(ring, V(0, s * (r1 + .0025), hh))
    _lay(m, straps, (-.026, .15, .026, .85), (z - LANGET - .014, 1.0, z + .010, .72))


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
    shaft, iron = Mesh(), Mesh()
    pole(shaft, FOOT)
    head(iron)
    # the shaft is round, so its eight sides shade as one; the head is forged, so its faces meet in edges
    ob = _joined("halberd", [shaft.finish("halberd_pole", mat, 50), iron.finish("halberd_head", mat, FACET)])
    ob.location = SPOT
    return ob


def build(maps):
    scene = bpy.data.scenes.get(SCENE) or bpy.data.scenes.new(SCENE)
    old = scene.objects.get("halberd")
    if old:
        me = old.data
        bpy.data.objects.remove(old)
        bpy.data.meshes.remove(me)
    ob = halberd(material(Path(maps)))
    return {ob.name: (sum(len(p.vertices) - 2 for p in ob.data.polygons), [round(d, 3) for d in ob.dimensions])}
