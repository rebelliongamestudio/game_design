"""The spearman's spear and hand pavise, built in Blender from measured proportions of the approved pictures.

`build(maps)` makes two objects in the scene "spearman_gear": `spear` (its origin where the hand holds it, the
point up) and `pavise` (its origin at the grip, the painted side towards -Y). Metres; one material; the UVs lie
in the rectangles of `gear_maps.py`.
"""
import math
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
SCENE = "spearman_gear"
SPEAR_LEN, SHAFT_R = 2.5, 0.0155
BLADE, SOCKET = 0.33, 0.14               # the head's two parts
SPEAR_GRIP = 0.83                        # the hand's height from the butt: a third of the spear
BOARD = 0.006                            # half the boards' thickness
RIDGE = (0.05, 0.915, 0.043)             # top, foot (shares of the height), half width
RIDGE_UP, HOLLOW_IN = 0.030, 0.026
GRIP_V, GRIP_L, GRIP_H, GRIP_D = 0.453, 0.178, 0.040, 0.024


def _rects():
    """The rectangles and the outline, read from `gear_maps.py` without its picture libraries."""
    src = (HERE / "gear_maps.py").read_text()
    head = src[src.index("SIZE ="):src.index("PICTURES")]
    ns = {}
    exec(head, ns)
    return ns


M = _rects()
H, W = M["SHIELD_H"], M["SHIELD_W"]


def half_width(v):
    foot = math.sqrt(max(0.0, 1 - (max(v - M["ARC_FROM"], 0) / (1 - M["ARC_FROM"])) ** 2))
    top = max(M["CORNER"] - v, 0) / M["CORNER"]
    return min(foot, 1 - (1 - math.sqrt(max(0.0, 1 - top * top))) * 0.045 / (W / 2)) * W / 2


def uv_of(x, y):
    return x / M["SIZE"], 1 - y / M["SIZE"]


def outline():
    """The shield's edge as points (x, v), clockwise from the middle of the top; a mirror image of itself."""
    right = [(0.0, 0.0), (0.12, 0.0)]
    c = M["CORNER"]
    for a in (0, 30, 60, 90):
        s = math.radians(a)
        right.append((W / 2 - 0.045 + 0.045 * math.sin(s), c * (1 - math.cos(s))))
    right += [(W / 2, v) for v in (0.2, 0.38, 0.55)]
    for a in range(0, 90, 10):
        s = math.radians(a)
        right.append((W / 2 * math.cos(s), M["ARC_FROM"] + (1 - M["ARC_FROM"]) * math.sin(s)))
    return right + [(0.0, 1.0)] + [(-x, v) for x, v in reversed(right[1:])]


def inset(points, d):
    """The closed outline drawn in by `d` metres, square to itself."""
    out, n = [], len(points)
    p = [Vector((x, -v * H)) for x, v in points]
    for i in range(n):
        a, b = (p[i] - p[i - 1]).normalized(), (p[(i + 1) % n] - p[i]).normalized()
        na, nb = Vector((a.y, -a.x)), Vector((b.y, -b.x))
        m = (na + nb).normalized()
        q = p[i] + m * (d / max(m.dot(na), 0.5))
        out.append((q.x, -q.y / H))
    return out


def ridge_ring(r):
    """The ridge's outline drawn in to `r` of its half width, clockwise from its left upper corner."""
    top, foot, hw = RIDGE
    cap, turn = hw / H, [math.radians(30 * k) for k in range(7)]
    return ([(-math.cos(a) * hw * r, top + cap - math.sin(a) * cap * r) for a in turn]
            + [(math.cos(a) * hw * r, foot - cap + math.sin(a) * cap * r) for a in turn])


class Mesh:
    def __init__(self):
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new("UVMap")

    def ring(self, points, y):
        return [self.bm.verts.new((x, y, (GRIP_V - v) * H)) for x, v in points]

    def bridge(self, a, b, flip=False):
        out = []
        for i in range(len(a)):
            j = (i + 1) % len(a)
            f = (a[i], a[j], b[j], b[i])
            out.append(self.bm.faces.new(tuple(reversed(f)) if flip else f))
        return out

    def map_panel(self, faces, front):
        ox, oy = M["FRONT"] if front else M["BACK"]
        for f in faces:
            for lp in f.loops:
                c = lp.vert.co
                u = (c.x if front else -c.x) / W + .5
                lp[self.uv].uv = uv_of(ox + u * M["PANEL_W"], oy + (GRIP_V - c.z / H) * M["PANEL_H"])

    def tube(self, rings, rect, along=(0, 1), caps=True, turn=False):
        """Skin over rings of equal count; u runs along the tube, v round it, inside `rect`."""
        x, y, w, h = rect
        n, m = len(rings[0]), len(rings)
        vs = [[self.bm.verts.new(p) for p in r] for r in rings]
        at = [0.0]
        for i in range(1, m):
            at.append(at[-1] + (Vector(rings[i][0]) - Vector(rings[i - 1][0])).length)
        at = [along[0] + (along[1] - along[0]) * a / (at[-1] or 1) for a in at]
        faces = []
        for i in range(m - 1):
            for k in range(n):
                f = self.bm.faces.new((vs[i][k], vs[i][(k + 1) % n], vs[i + 1][(k + 1) % n], vs[i + 1][k]))
                for lp, (a, b) in zip(f.loops, ((at[i], k), (at[i], k + 1), (at[i + 1], k + 1), (at[i + 1], k))):
                    s, t = a, b / n
                    lp[self.uv].uv = uv_of(x + (t if turn else s) * w, y + (s if turn else t) * h)
                faces.append(f)
        if caps:
            for r, i in ((vs[0], 0), (vs[-1], m - 1)):
                f = self.bm.faces.new(r if i else tuple(reversed(r)))
                for q, lp in enumerate(f.loops):
                    a = 2 * math.pi * q / n
                    lp[self.uv].uv = uv_of(x + w * (.5 + .3 * math.cos(a)), y + h * (.5 + .3 * math.sin(a)))
                faces.append(f)
        return faces

    def finish(self, name, material, sharp=42):
        """The mesh as an object. An edge is sharp where its faces meet at more than `sharp` degrees; with
        `sharp` None the edges keep what the builder set on them."""
        bm = self.bm
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
        for f in bm.faces:
            f.smooth = True
        for e in bm.edges if sharp is not None else ():
            e.smooth = not (len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(sharp))
        me = bpy.data.meshes.new(name)
        bm.to_mesh(me)
        bm.free()
        me.materials.append(material)
        ob = bpy.data.objects.new(name, me)
        bpy.data.scenes[SCENE].collection.objects.link(ob)
        return ob


def pavise(material):
    m = Mesh()
    edge = outline()
    ridge = [ridge_ring(r) for r in (1.0, 0.93, 0.70, 0.36)]
    rim = ((0.024, BOARD), (0.017, 0.0115), (0.008, 0.0115), (0.0, 0.004))
    sides = {}
    for front in (True, False):
        s = -1 if front else 1
        loops = [m.ring(inset(edge, d), s * y) for d, y in rim]
        up = [0, .38, .80, .985] if front else [0, -.40, -.80, -.97]
        tall = RIDGE_UP if front else HOLLOW_IN
        rr = [m.ring(r, s * (BOARD + k * tall)) for r, k in zip(ridge, up)]
        faces = []
        for a, b in zip(loops, loops[1:]):
            faces += m.bridge(a, b)
        for a, b in zip(rr, rr[1:]):
            faces += m.bridge(a, b)
        faces.append(m.bm.faces.new(rr[-1]))
        edges = [m.bm.edges.get((l[i], l[(i + 1) % len(l)])) for l in (loops[0], rr[0]) for i in range(len(l))]
        faces += [g for g in bmesh.ops.triangle_fill(m.bm, edges=edges, use_beauty=True)["geom"] if isinstance(g, bmesh.types.BMFace)]
        m.map_panel(faces, front)
        sides[front] = (loops[-1], faces)
    # the rim's outer face: seen edge on from the front, so its far side reads the rawhide a little further in
    side, inner = m.bridge(sides[True][0], sides[False][0]), inset(edge, .007)
    m.map_panel(side, True)
    ox, oy = M["FRONT"]
    far = {v: uv_of(ox + (x / W + .5) * M["PANEL_W"], oy + s * M["PANEL_H"]) for v, (x, s) in zip(sides[False][0], inner)}
    for f in side:
        for lp in f.loops:
            lp[m.uv].uv = far.get(lp.vert, lp[m.uv].uv)
    # the grip: a rounded bar over the hollow, its ends on the boards
    ring = lambda x, k: [(x, BOARD + GRIP_D * (.5 + a * k), GRIP_H * b * k) for a, b in
                         ((-.5, -.36), (-.5, .36), (-.2, .5), (.25, .5), (.5, .25), (.5, -.25), (.25, -.5), (-.2, -.5))]
    m.tube([ring(-GRIP_L / 2, .86), ring(-GRIP_L / 2 + .006, 1), ring(GRIP_L / 2 - .006, 1), ring(GRIP_L / 2, .86)], M["OAK"])

    def nail(x, z, y, r):
        disc = lambda k, h: [(x + r * k * math.cos(a), y + h, z + r * k * math.sin(a)) for a in (2 * math.pi * i / 8 for i in range(8))]
        m.tube([disc(1, -.002), disc(1, .0015), disc(.55, .004)], M["IRON"])

    for s in (-1, 1):
        nail(s * (GRIP_L / 2 - .016), 0, BOARD + GRIP_D, .0065)
    # the strap, nailed at both upper corners, hanging free of the boards in between
    nx, nz, sag, wide, thick = 0.215, (GRIP_V - 0.052) * H, 0.150, 0.026, 0.004
    n, rings = 14, []
    for i in range(n + 1):
        t = -0.03 + 1.06 * i / n
        q = 4 * t * (1 - t)
        x, z, y = -nx + 2 * nx * t, nz - sag * q, BOARD + .003 + .016 * max(q, 0)
        dx, dz = 2 * nx, -sag * 4 * (1 - 2 * t)
        ln = math.hypot(dx, dz)
        ax, az = -dz / ln, dx / ln
        rings.append([(x + ax * wide * k, y + thick * g, z + az * wide * k) for k, g in ((-.5, -.5), (.5, -.5), (.5, .5), (-.5, .5))])
    m.tube(rings, M["LEATHER"])
    for s in (-1, 1):
        nail(s * nx, nz, BOARD + .005, .017)
    return m.finish("pavise", material)


def pole(m, top):
    """The ash shaft from its iron-shod butt to `top` metres up it, where a head's iron begins: the part of a
    polearm a hand holds, the same under any head."""
    z0 = -SPEAR_GRIP
    circle = lambda z, r, n=8: [(r * math.cos(a), r * math.sin(a), z0 + z) for a in (2 * math.pi * (i + .5) / n for i in range(n))]
    m.tube([circle(.030, SHAFT_R), circle(top * .5, SHAFT_R), circle(top + .02, SHAFT_R)], M["SHAFT"], caps=False)
    m.tube([circle(0, SHAFT_R * .85), circle(.004, SHAFT_R * 1.12), circle(.034, SHAFT_R * 1.12), circle(.0345, SHAFT_R * .98)], M["IRON"])


def spear(material):
    m = Mesh()
    z0 = -SPEAR_GRIP
    top = SPEAR_LEN - BLADE - SOCKET
    pole(m, top)
    # the head: a round socket that flattens into a leaf with a raised rib
    x, y, w, h = M["HEAD"]
    share = lambda z: 1 - (z - top) / (BLADE + SOCKET)
    rows = [(top - .001, SHAFT_R * .98, SHAFT_R * .98, 1), (top, SHAFT_R * 1.16, SHAFT_R * 1.16, 1), (top + SOCKET * .55, SHAFT_R * .95, SHAFT_R * .95, 1),
            (top + SOCKET, .0085, .0085, .8)]
    leaf = ((.05, .0125), (.14, .0205), (.27, .0245), (.42, .0232), (.58, .0195), (.74, .0142), (.88, .0080), (.97, .0028))
    rows += [(top + SOCKET + BLADE * t, wx, .0072 * (1 - t) ** .35 + .0008, 0) for t, wx in leaf]
    vs = []
    for z, wx, wy, rnd in rows:
        ring = []
        for i in range(8):
            a = math.pi * i / 4
            cx, sy = math.cos(a), math.sin(a)
            flat = (cx if i % 4 == 0 else math.copysign(.24, cx) if i % 2 else 0, sy if i % 4 == 2 else math.copysign(.42, sy) if i % 2 else 0)
            ring.append(m.bm.verts.new((wx * (cx * rnd + flat[0] * (1 - rnd)), wy * (sy * rnd + flat[1] * (1 - rnd)), z0 + z)))
        vs.append((z, ring))
    tip = m.bm.verts.new((0, 0, z0 + SPEAR_LEN))
    across = (1, .72, .5, .28, 0, .28, .5, .72, 1)
    for (za, a), (zb, b) in zip(vs, vs[1:]):
        for i in range(8):
            f = m.bm.faces.new((a[i], a[(i + 1) % 8], b[(i + 1) % 8], b[i]))
            for lp, (z, k) in zip(f.loops, ((za, i), (za, i + 1), (zb, i + 1), (zb, i))):
                lp[m.uv].uv = uv_of(x + w * (.04 + .92 * across[k]), y + h * share(z))
    z, a = vs[-1]
    for i in range(8):
        f = m.bm.faces.new((a[i], a[(i + 1) % 8], tip))
        for lp, (zz, u) in zip(f.loops, ((z, across[i]), (z, across[i + 1]), (SPEAR_LEN, .5))):
            lp[m.uv].uv = uv_of(x + w * (.04 + .92 * u), y + h * min(max(share(zz), .002), 1))
    return m.finish("spear", material, 50)


def material(maps: Path, name="spearman_gear"):
    """The one material of a piece of gear, `name`, on its three maps `<name>_{base,orm,normal}.png` in `maps`."""
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(bsdf.outputs[0], out.inputs[0])

    def tex(kind, colour):
        old = bpy.data.images.get(f"{name}_{kind}.png")
        img = old or bpy.data.images.load(str(maps / f"{name}_{kind}.png"))
        if old:
            img.reload()
        img.colorspace_settings.name = "sRGB" if colour else "Non-Color"
        node = nt.nodes.new("ShaderNodeTexImage")
        node.image = img
        return node.outputs["Color"]

    nt.links.new(tex("base", True), bsdf.inputs["Base Color"])
    split = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(tex("orm", False), split.inputs[0])
    nt.links.new(split.outputs[1], bsdf.inputs["Roughness"])
    nt.links.new(split.outputs[2], bsdf.inputs["Metallic"])
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(tex("normal", False), nm.inputs["Color"])
    nt.links.new(nm.outputs[0], bsdf.inputs["Normal"])
    return mat


def build(maps):
    scene = bpy.data.scenes.get(SCENE) or bpy.data.scenes.new(SCENE)
    for name in ("spear", "pavise"):
        ob = scene.objects.get(name)
        if ob:
            me = ob.data
            bpy.data.objects.remove(ob)
            bpy.data.meshes.remove(me)
    mat = material(Path(maps))
    made = [spear(mat), pavise(mat)]
    return {o.name: (sum(len(p.vertices) - 2 for p in o.data.polygons), [round(d, 3) for d in o.dimensions]) for o in made}
