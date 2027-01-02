"""The light horse's texture in the courier's colours: a white dapple coat, pale mane and tail, a blue saddle cloth with its gold edge.

grey(obj) repaints a copy of the horse's base colour. Every texel knows its place on the horse (rasterised from the UVs), so the
dapples and the dark legs lie on the body, not on the UV islands; straps, buckles, hooves and eyes keep their own colour.
"""
import numpy as np

SIZE = 2048
BODY, HEAD = 3846, 927                                  # the faces of the two skin pieces of Horse_light
HAIR = {187, 96, 60, 42, 18, 29, 28, 14}           # mane and forelock cards, told from the tack by colour too
PAD, FLAPS = 200, (106, 108)                            # the saddle cloth, the saddle's flaps
TAIL_Y = 0.98


def ss(x, a, b):
    u = np.clip((x - a) / (b - a), 0, 1)
    return u * u * (3 - 2 * u)


def islands(me):
    p = list(range(len(me.vertices)))

    def f(a):
        while p[a] != a:
            p[a] = p[p[a]]
            a = p[a]
        return a
    seen = {}
    for v in me.vertices:
        k = tuple(round(c, 5) for c in v.co)
        if k in seen:
            p[f(v.index)] = f(seen[k])
        else:
            seen[k] = v.index
    for e in me.edges:
        p[f(e.vertices[0])] = f(e.vertices[1])
    lab = np.array([f(q.vertices[0]) for q in me.polygons])
    _, inv, n = np.unique(lab, return_inverse=True, return_counts=True)
    return n[inv]                                       # each face: how many faces its piece has


def raster(me, size, n):
    """(n of its face, rest position) of every texel a face covers, grown a few texels over the seams."""
    me.calc_loop_triangles()
    uv = np.array([d.uv[:] for d in me.uv_layers.active.data]) * size
    co = np.array([v.co[:] for v in me.vertices])
    piece = np.zeros((size, size), np.int32)
    pos = np.zeros((size, size, 3), np.float32)
    for t in me.loop_triangles:
        a, b, c = uv[list(t.loops)]
        x0, y0 = np.maximum(np.floor(np.minimum(np.minimum(a, b), c)).astype(int), 0)
        x1, y1 = np.minimum(np.ceil(np.maximum(np.maximum(a, b), c)).astype(int) + 1, size)
        d = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(d) < 1e-9 or x1 <= x0 or y1 <= y0:
            continue
        X, Y = np.meshgrid(np.arange(x0, x1) + .5, np.arange(y0, y1) + .5)
        v = ((X - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (Y - a[1])) / d
        w = ((b[0] - a[0]) * (Y - a[1]) - (X - a[0]) * (b[1] - a[1])) / d
        m = (v >= -.02) & (w >= -.02) & (v + w <= 1.02)
        P = co[list(t.vertices)]
        piece[y0:y1, x0:x1][m] = n[t.polygon_index]
        pos[y0:y1, x0:x1][m] = (P[0] + v[..., None] * (P[1] - P[0]) + w[..., None] * (P[2] - P[0]))[m]
    for _ in range(6):
        for ax, s in ((0, 1), (0, -1), (1, 1), (1, -1)):
            r, q = np.roll(piece, s, ax), np.roll(pos, s, ax)
            m = (piece == 0) & (r > 0)
            piece[m] = r[m]
            pos[m] = q[m]
    return piece, pos


def noise(p, scale, seed):
    """Smooth 3D value noise in 0..1."""
    g = np.random.default_rng(seed).random((32, 32, 32))
    q = p / scale + 1000
    i = np.floor(q).astype(int)
    f = q - i
    f = f * f * (3 - 2 * f)
    out = 0
    for k in range(8):
        o = np.array([k & 1, k >> 1 & 1, k >> 2 & 1])
        out = out + np.prod(np.where(o, f, 1 - f), -1) * g[tuple(np.moveaxis((i + o) % 32, -1, 0))]
    return out


def grey(ob):
    import bpy
    mat = ob.data.materials[0] = ob.data.materials[0].copy()
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    node = bsdf.inputs["Base Color"].links[0].from_node
    im = node.image.copy()
    im.scale(SIZE, SIZE)
    a = np.array(im.pixels[:], np.float32).reshape(SIZE, SIZE, 4)
    c = a[..., :3]
    piece, pos = raster(ob.data, SIZE, islands(ob.data))
    hi, lo = c.max(-1), c.min(-1)
    sat = (hi - lo) / np.maximum(hi, 1e-4)
    lum = c @ np.array([.3, .59, .11], np.float32)
    y, z = pos[..., 1], pos[..., 2]
    skin = np.isin(piece, (BODY, HEAD))
    face = y < -.84
    orange = np.where(face, ss(hi, .24, .34) * ss(sat, .25, .40), ss(hi, .30, .42) * ss(sat, .42, .55))      # bay hair; straps are darker
    green = ss(c[..., 1] - c[..., 0], -.015, .015) * ss(c[..., 1] - c[..., 2], .0, .03)
    straps = (y > -.80) * (y < .12) * (z < 1.52) * (z > .80)             # where the breast collar and the girth are painted on the skin
    straps = np.maximum(straps, face * (z < 1.95))                 # the bridle, the eyes and the muzzle
    bare = (piece == BODY) * (1 - straps) + (piece == HEAD) * (z > 1.93)
    legs = skin * (1 - ss(z, .95, 1.08)) * (piece == BODY)               # below the belly nothing but leg
    hoof = 1 - ss(z, .075, .095)
    coat = np.maximum(skin * orange, legs)
    coat = np.maximum(coat, bare * np.maximum(ss(sat, .12, .25), (y > .5) * (y < TAIL_Y) * 1.0))                    # the brown shading under the mane and the bedroll too
    coat = coat * (1 - hoof * (piece == BODY))
    dark = skin * (1 - orange) * ss(.30 - sat, 0, .12)                   # muzzle, crest and the painted mane: neutral
    tail = skin * (y > TAIL_Y) * (piece == BODY)
    blotch = noise(pos, .050, 3) * .7 + noise(pos, .024, 5) * .3
    dapple = ss(blotch, .40, .62)
    where = .25 + .75 * np.maximum(ss(y, .15, .55), (1 - ss(y, -.45, -.25)) * (1 - ss(z, 1.35, 1.6)) * .6)
    local = np.where(orange > .5, lum / .42, np.clip(lum / .22, .6, 1.3))
    shade = (.93 - .13 * where * (1 - dapple)) * np.clip(local, .72, 1.12) ** .55
    low = ss(z, .16, .72)                                                # knees and hocks smoky, pale above the hoof
    shade = shade * (1 - .42 * (1 - low) * ss(z, .20, .40))
    new = shade[..., None] * np.array([1.0, .99, .965], np.float32)
    c[:] = c * (1 - coat[..., None]) + new * coat[..., None]
    pale = np.clip(.68 + 1.0 * (lum - .12), .54, .94)[..., None] * np.array([1.0, .985, .95], np.float32)
    hair = np.maximum(tail, np.isin(piece, list(HAIR)) * (z > 1.45) * (y < -.2))
    hair = np.maximum(hair, dark * (z > 1.5) * (piece == BODY) * (y > -1.0))
    c[:] = c * (1 - hair[..., None]) + pale * hair[..., None]
    cloth = (piece == PAD) * green + (piece == PAD) * (1 - green) * (sat < .35) + (piece == BODY) * green * (1 - hair) * (y > -.3) * (y < .5) * (z > 1.05)
    flap = np.isin(piece, FLAPS) * ss(.45 - sat, 0, .08)
    c[:] = c * (1 - flap[..., None]) + np.clip(lum / .30, .5, 1.5)[..., None] * np.array([.36, .22, .15], np.float32) * flap[..., None]
    pad = np.clip(cloth, 0, 1) * (1 - ss(hi, .50, .62))
    blue = np.clip(lum / .26, .55, 1.6)[..., None] * np.array([.055, .185, .52], np.float32)
    c[:] = c * (1 - pad[..., None]) + blue * pad[..., None]
    edge = (piece == PAD) * ss(hi, .50, .62)
    c[:] = c * (1 - edge[..., None]) + np.clip(lum / .6, .5, 1.3)[..., None] * np.array([.80, .58, .17], np.float32) * edge[..., None]
    a[..., :3] = np.clip(c, 0, 1)
    im.pixels.foreach_set(a.ravel())
    im.name = "courier_horse_base"
    im.pack()
    node.image = im
    return im
