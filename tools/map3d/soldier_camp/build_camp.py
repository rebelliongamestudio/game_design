"""The soldiers' camp of issue #1896, one whole model for each of its sizes, run inside Blender.

A sign on the map, not a place in proportion: few things, all of them large. Metres of its own (a man would be 1.75),
Z up, the gate down -Y, the ground at Z = 0; what stands in the ground goes on below it, for sloping land.
UV2 holds, in metres, the spot whose height lifts each point when the camp is laid on sloping land: its own, or its
tower's middle, so that a tower stays level.
Three materials: camp_wood (Poly Haven rough_wood, CC0, cleaned by clean_wood.py), camp_canvas (make_canvas.py)
and camp_pennon, which takes the realm's colour. Shade in the corners, iron, stone and straw are vertex colour.
SIZE is set by whoever runs it (README.md)."""
import bpy, math, random
from mathutils import Vector as V, Matrix
from mathutils.bvhtree import BVHTree

ROOT = globals()["ROOT"]                                   # the checkout, set by whoever runs it, as SIZE is
OUT = ROOT + "/assets/3D/buildings/soldier_camp/"          # the pictures the materials wear
SIZE = globals().get("SIZE", "large")
def round_tents(r, *bearings): return [(r * math.sin(math.radians(d)), -r * math.cos(math.radians(d)), d, 3.7, 1.42) for d in bearings]


# The things are of one measure in every size; only the ring and their number differ. Bearings in degrees from the near
# side, right-handed; a tent is (x, y of its open end, the bearing it runs back on, length, half width).
PLAN = {
    "large": dict(ring=9.5, gate=0, towers=(-46, 46, -139, 139), tents=round_tents(4.55, -71, -97, -122, 71, 97, 122), pavilion=(0, 5.0, 2.75, 6.0, 1.15),
                  fire=(0, -1.1), logs=((20, 2.3), (140, 2.35), (262, 2.3)), cart=(-3.9, -5.7, -62), racks=((27, 6.3), (-160, 6.6)), barrels=((-3.05, 3.1), (-3.8, 2.7), (3.2, 2.95)),
                  sacks=((31.5, 5.0), (35, 5.6)), spears=(16, 18.2, 20.6, 23.2, -14.2, -15.8), wood=(170, 176, 182.5)),
    "medium": dict(ring=8.2, gate=-20, towers=(60, -175), tents=[(-3.2, -1.0, -90, 3.4, 1.42), (-3.1, 2.05, -98, 3.4, 1.42), (-2.1, 4.35, -135, 2.5, 1.25), (4.0, -.5, 90, 2.8, 1.25)],
                   pavilion=(2.2, 3.7, 2.5, 5.7, .9), fire=(0, -1.6), logs=((75, 2.2), (-62, 2.25), (178, 2.2)), cart=None, racks=((25, 5.5),), barrels=((-.95, 2.55), (-1.0, 3.4)),
                   sacks=((36, 6.2),), spears=(19, 21.4, 24), wood=(118, 125)),
    "small": dict(ring=6.7, gate=-28, towers=(62,), tents=[(-2.4, -.15, -90, 2.9, 1.25), (-1.95, 2.6, -130, 2.5, 1.2)],
                  pavilion=(1.5, 2.65, 2.2, 5.3, .8), fire=(.3, -1.3), logs=((20, 2.0), (98, 2.0), (-42, 2.1)), cart=None, racks=(), barrels=((4.5, .5), (4.95, -.25)),
                  sacks=((25, 5.6),), spears=(24, 27), wood=()),
}[SIZE]
NAME = "camp_" + SIZE
R = PLAN["ring"]
BURY = 0.6
WOOD, CANVAS, PENNON = 0, 1, 2
WOOD_TILE, CLOTH_TILE = 1.3, 3.8
IRON, STONE, STRAW, ROPE, SACK = (.20, .205, .22), (.80, .84, .92), (.98, .90, .70), (.82, .76, .66), (.88, .81, .70)
rnd = random.Random(1450)
verts, faces, uvs, mats, tints = [], [], [], [], []
feet = []                       # by point: where the land lifts it from, None for right under it
foot_of = [None]
frame = [Matrix.Identity(4)]


def grey(t): return (t, t, t) if isinstance(t, (int, float)) else t


def add(vs, fs, uv, mat, tint=1.0, closed=True):
    """One piece, in the frame of what is being built. A closed one is turned so that its faces look outward."""
    vs = [V(v) for v in vs]
    if closed:
        o = vs[0]
        vol = sum((vs[f[0]] - o).dot((vs[f[i]] - o).cross(vs[f[i + 1]] - o)) for f in fs for i in range(1, len(f) - 1))
        if vol < 0:
            fs = [tuple(reversed(f)) for f in fs]; uv = [list(reversed(u)) for u in uv]
    b = len(verts); idx, used = [], []                    # points that fall together are one point
    for v in vs:
        k = next((i for i, w in used if (w - v).length < .006), None)
        if k is None: k = len(used); used.append((k, v))
        idx.append(k)
    keep = []
    for f, u in zip(fs, uv):
        q = [(idx[i], w) for i, w in zip(f, u)]; q = [x for n, x in enumerate(q) if x[0] != q[n - 1][0]]
        if len({x[0] for x in q}) > 2: keep.append(q)
    seen = {}
    for q in keep:
        for i, _ in q: seen.setdefault(i, len(seen))
    verts.extend(frame[-1] @ used[i][1] for i in seen); feet.extend([foot_of[-1]] * len(seen))
    for q in keep:
        faces.append([b + seen[i] for i, _ in q]); uvs.append([w for _, w in q]); mats.append(mat); tints.append(grey(tint))


class at:
    """Builds what follows round `p`, turned by `a` radians."""
    def __init__(self, p, a=0.0): self.m = Matrix.Translation(V(p)) @ Matrix.Rotation(a, 4, "Z")
    def __enter__(self): frame.append(frame[-1] @ self.m)
    def __exit__(self, *_): frame.pop()


def pole(path, w, h=None, sides=4, taper=1.0, tint=None, mat=WOOD, wob=0.0, caps=(True, True), up=V((0, 0, 1)), tile=WOOD_TILE):
    """A timber along `path`; 4 sides a hewn beam, more a round pole."""
    h = h or w; pts = [V(p) for p in path]; ax = (pts[-1] - pts[0]).normalized()
    if abs(ax.dot(up)) > .95: up = V((0, 1, 0))
    sx = ax.cross(up).normalized(); sy = sx.cross(ax).normalized()
    k0 = .5 if sides == 4 else 0
    q = 2 ** .5 if sides == 4 else 1
    ring = [(q * math.cos(math.tau * (i + k0) / sides), q * math.sin(math.tau * (i + k0) / sides)) for i in range(sides)]
    side = math.dist((ring[0][0] * w / 2, ring[0][1] * h / 2), (ring[1][0] * w / 2, ring[1][1] * h / 2))
    vs, run, L = [], [0.0], 0.0
    for k, p in enumerate(pts):
        if k: L += (p - pts[k - 1]).length; run.append(L)
    for k, p in enumerate(pts):
        g = 1 + (taper - 1) * run[k] / L
        off = sx * rnd.uniform(-wob, wob) + sy * rnd.uniform(-wob, wob) if 0 < k < len(pts) - 1 else V()
        for x, y in ring:
            j = rnd.uniform(.95, 1.04); vs.append(p + off + sx * x * w / 2 * g * j + sy * y * h / 2 * g * j)
    u0, v0 = rnd.random(), rnd.random(); fs, uv = [], []
    for k in range(len(pts) - 1):
        for i in range(sides):
            n = (i + 1) % sides; fs.append((k * sides + i, k * sides + n, (k + 1) * sides + n, (k + 1) * sides + i))
            a, b = u0 + i * side / tile, u0 + (i + 1) * side / tile; c, d = v0 + run[k] / tile, v0 + run[k + 1] / tile
            uv.append([(a, c), (b, c), (b, d), (a, d)])
    for want, base in zip(caps, (0, (len(pts) - 1) * sides)):
        if want:
            fs.append([base + i for i in (range(sides - 1, -1, -1) if base == 0 else range(sides))])
            uv.append([(u0 + ring[i][0] * w / 2 / tile, v0 + ring[i][1] * .12 * h / tile) for i in (range(sides - 1, -1, -1) if base == 0 else range(sides))])
    add(vs, fs, uv, mat, tint if tint is not None else rnd.uniform(.8, 1.0))


def stake(p, h, w, lean=V(), tip=.45, sides=6, tint=None):
    """A sharpened stake, its foot in the ground."""
    a0 = rnd.random(); vs = []; u0, v0 = rnd.random(), rnd.random(); T = WOOD_TILE
    for z, g in ((-BURY, 1.06), (h - tip, .95)):
        for i in range(sides):
            a = math.tau * (i + a0) / sides; j = rnd.uniform(.92, 1.06)
            vs.append(V(p) + lean * max(z, 0) / h + V((math.cos(a) * w / 2 * g * j, math.sin(a) * w / 2 * g * j, z)))
    vs.append(V(p) + lean + V((rnd.uniform(-.03, .03), rnd.uniform(-.03, .03), h)))
    s = math.pi * w / sides / T; fs, uv = [], []
    for i in range(sides):
        n = (i + 1) % sides; fs += [(i, n, n + sides, i + sides), (i + sides, n + sides, 2 * sides)]
        a, b = u0 + i * s, u0 + (i + 1) * s; c = v0 + (h - tip + BURY) / T
        uv += [[(a, v0), (b, v0), (b, c), (a, c)], [(a, c), (b, c), ((a + b) / 2, c + tip / T)]]
    add(vs, fs, uv, WOOD, tint or rnd.uniform(.74, 1.0), closed=False)


def cloth(grid, uvg, tint=1.0, inside=.42, mat=CANVAS, wrap=False):
    """A sheet of cloth: grid[row][col], seen from both sides, its inner side in shade."""
    n, m = len(grid), len(grid[0]); vs = [p for r in grid for p in r]; fs, uv = [], []
    for i in range(n - 1):
        for j in range(m - 1):
            f = [i * m + j, i * m + j + 1, (i + 1) * m + j + 1, (i + 1) * m + j]; u = [uvg[i][j], uvg[i][j + 1], uvg[i + 1][j + 1], uvg[i + 1][j]]
            keep = [k for k in range(4) if (V(vs[f[k]]) - V(vs[f[k - 1]])).length > 1e-4]
            if len(keep) > 2: fs.append([f[k] for k in keep]); uv.append([u[k] for k in keep])
    add(vs, fs, uv, mat, tint, closed=False)
    t = grey(tint); add(vs, [list(reversed(f)) for f in fs], [list(reversed(u)) for u in uv], mat, tuple(c * inside for c in t), closed=False)


def rope(a, b, r=.028):
    pole([a, b], r * 2, sides=3, tint=ROPE, mat=CANVAS, caps=(False, False))


def peg(p):
    pole([V(p) + V((0, 0, -.15)), V(p) + V((0, 0, .16))], .07, sides=4, caps=(False, True))


def lathe(prof, n, mat, tint, tile=WOOD_TILE, uoff=None):
    """A turned body: prof = (radius, z) from the bottom up."""
    u0 = rnd.random() if uoff is None else uoff; vs = [V((r * math.cos(math.tau * i / n), r * math.sin(math.tau * i / n), z)) for r, z in prof for i in range(n)]
    fs, uv, run = [], [], 0.0; big = max(r for r, _ in prof)
    for k in range(len(prof) - 1):
        nx = run + math.dist(prof[k], prof[k + 1])
        for i in range(n):
            j = (i + 1) % n; fs.append((k * n + i, k * n + j, (k + 1) * n + j, (k + 1) * n + i)); s = math.tau * big / n / tile
            uv.append([(u0 + i * s, run / tile), (u0 + (i + 1) * s, run / tile), (u0 + (i + 1) * s, nx / tile), (u0 + i * s, nx / tile)])
        run = nx
    for k, o in ((0, range(n - 1, -1, -1)), (len(prof) - 1, range(n))):
        fs.append([k * n + i for i in o]); uv.append([(u0 + vs[k * n + i].x / tile, vs[k * n + i].y / tile) for i in o])
    add(vs, fs, uv, mat, tint)


def spot(deg, r): a = math.radians(deg); return V((r * math.sin(a), -r * math.cos(a), 0))
def facing(deg): return math.radians(deg)       # a thing whose front is -Y, turned to look away from the middle


# ---- the watchtower: the trial tower's shape with fewer timbers
def tower():
    foot, head, floor, eave, ez, az = 1.38, 1.2, 3.35, 1.78, 5.35, 6.95
    half = lambda z: foot + (head - foot) * min(max(z, 0) / floor, 1)
    def q4(p, q):
        x, y, z = p
        for _ in range(q): x, y = -y, x
        return V((x, y, z))
    for q in range(4):
        P = lambda x, y, z: q4((x, y, z), q)
        pole([P(foot, foot, -BURY), P(foot, foot, 0), P(head, head, floor), P(head, head, ez + .1)], .3, sides=4, wob=.02, caps=(False, False))
        d = .05 * (q % 2)
        for z, w, o in ((.5, .2, .37), (floor - .17, .26, .34)):
            pole([P(-half(z) - o, -half(z) - .2, z - d), P(half(z) + o, -half(z) - .2, z - d)], w)
        for s, o in ((1, .08), (-1, .2)):
            pole([P(-s * half(.6), -half(.6) - o, .62), P(s * half(2.9), -half(2.9) - o, 3.0)], .17, .12)
        pole([P(-head - .28, -head - .17, floor + 1.0 - d), P(head + .28, -head - .17, floor + 1.0 - d)], .17)
        for i in range(6):
            x = -head + .3 + i * (2 * head - .6) / 5 + rnd.uniform(-.04, .04)
            pole([P(x, -head - .13, floor + .02), P(x + rnd.uniform(-.03, .03), -head - .13, floor + .95)], rnd.uniform(.13, .18), .06, caps=(False, False))
        pole([P(-head - .26, -head, ez + .05 - d), P(head + .26, -head, ez + .05 - d)], .2)
    n = 8; e = [-head - .42 + (2 * head + .84) * i / n for i in range(n + 1)]
    for i, (a, b) in enumerate(zip(e, e[1:])):
        z = floor + rnd.uniform(-.012, .012); x0 = .55 if 2 <= i <= 4 else -1.58
        pole([(x0 if x0 < 0 else -.45, (a + b) / 2, z), (1.58, (a + b) / 2, z)], b - a - .02, .07, tint=rnd.uniform(.85, 1))
    lo, hi = V((-1.0, .02, -.1)), V((-.72, -.02, floor + .95))        # the ladder stands under the floor's gap
    for s in (-.26, .26): pole([lo + V((0, s, 0)), hi + V((0, s, 0))], .1)
    for i in range(1, 11): p = lo.lerp(hi, i / 11.5); pole([p + V((0, -.28, 0)), p + V((0, .28, 0))], .065, caps=(False, False))
    # the roof: boards under courses of split shingles
    low = [q4((eave, eave, ez), q) for q in range(4)]; top = V((0, 0, az)); T = WOOD_TILE; sp, ri = 2 * eave / T, math.hypot(eave, az - ez) / T
    add(low + [top], [(i, (i + 1) % 4, 4) for i in range(4)] + [(3, 2, 1, 0)], [[(0, 0), (sp, 0), (sp / 2, ri)]] * 4 + [[(0, 0), (sp, 0), (sp, sp), (0, sp)]], WOOD, .5)
    up = V((0, eave, az - ez)); L = up.length; up /= L; nrm = V((0, -(az - ez), eave)).normalized(); C = 7
    for q in range(4):
        for c in range(C):
            t0 = c / C * L - .06; long = L / C * 1.45; wide = eave * (1 - max(t0, 0) / L); x = -wide
            while x < wide - .02:
                w = min(rnd.uniform(.26, .42), wide - x)
                if wide - x - w < .13: w = wide - x
                d, th = rnd.uniform(-.045, .03), rnd.uniform(.05, .085)
                def P(xx, t, m):
                    lim = eave * (1 - max(min(t, L), 0) / L) + .01
                    return q4(V((max(-lim, min(lim, xx)), -eave, ez)) + up * t + nrm * m, q)
                a, b, t1 = x + .01, x + w - .01, min(t0 + d + long, L - .02)
                vs = [P(a, t0 + d, th + .02), P(b, t0 + d, th + .02), P(b, t1, .02), P(a, t1, .02), P(a, t0 + d, .005), P(b, t0 + d, .005)]
                u, v = rnd.random(), rnd.random(); W, H = w / T, long / T
                add(vs, [(0, 1, 2, 3), (4, 5, 1, 0)], [[(u, v), (u + W, v), (u + W, v + H), (u, v + H)], [(u, v - .05), (u + W, v - .05), (u + W, v), (u, v)]], WOOD, rnd.uniform(.66, 1.0), closed=False)
                x += w
        pole([q4((eave + .04, eave + .04, ez + .06), q), (0, 0, az + .07)], .17, .1, caps=(True, False))
    pole([(0, 0, az - .1), (0, 0, az + .28)], .17, sides=5, taper=.5)


# ---- tents
def ridge_tent(L, W, H=2.45):
    """Its open end at the origin, looking down -Y; it runs back along +Y."""
    CX, CY = 7, 5; panel = rnd.randrange(4) / 4; tone = rnd.uniform(.9, 1.0); T = CLOTH_TILE; slope = math.hypot(W, H)
    pts = {}
    for s in (-1, 1):
        g, ug = [], []
        for i in range(CY + 1):                          # from the hem to the ridge
            t = i / CY; row, ur = [], []
            for j in range(CX + 1):
                y = L * j / CX; k = math.sin(math.pi * j / CX)
                sag = .10 * math.sin(math.pi * t) + .045 * k * math.sin(math.pi * t)
                hem = (1 - t) ** 3 * .07 * math.cos(j * math.pi)
                x = (W * (1 - t) - sag * H / slope + hem) if i < CY else 0
                z = H * t - sag * W / slope - .10 * k * t + (0 if i else -.03)
                row.append(V((s * x, y, z))); ur.append((panel + y / T, max(.012, t * slope / T)))
            g.append(row); ug.append(ur)
        pts[s] = g
        if s < 0: g = [list(reversed(r)) for r in g]; ug = [list(reversed(r)) for r in ug]
        cloth(g, ug, tone)
    back = [[pts[-1][i][-1].lerp(pts[1][i][-1], j / 4) + V((0, .16 * math.sin(math.pi * j / 4) * (1 - i / CY), 0)) for j in range(5)] for i in range(CY + 1)]
    cloth([list(reversed(r)) for r in back], [[((4 - j) / 4 * 2 * W / T + .1, max(.012, i / CY * H / T)) for j in range(5)] for i in range(CY + 1)], tone * .97)
    for s in (-1, 1):                                    # the flaps, drawn aside and tied
        g, ug = [], []
        for i in range(5):
            t = i / 4; edge = pts[s][0][0].lerp(pts[s][CY][0], t) if True else None
            inner = V((s * (W * (1 - t) * .62 + .02), -.62 * (1 - t) ** .8 * (1 if t < 1 else 0), H * t - .02))
            mid = edge.lerp(inner, .5) + V((s * .1, -.12, 0)) * (1 - t)
            row = [edge, mid, inner]; ur = [(.1 + k * .11, max(.012, t * H / T)) for k in range(3)]
            g.append(row if s > 0 else list(reversed(row))); ug.append(ur if s > 0 else list(reversed(ur)))
        cloth([list(reversed(r)) for r in g], [list(reversed(r)) for r in ug], tone * .95, .5)
    pole([(0, -.06, -.3), (0, -.03, H + .12)], .11, sides=5); pole([(0, L + .05, -.3), (0, L + .02, H + .12)], .11, sides=5, caps=(False, True))
    for s in (-1, 1):
        a = V((s * .95, -1.35, 0)); rope((0, -.04, H), a); peg(a)
        for j in ((1.2, 2.6) if L > 3 else (L / 2,)):
            a = V((s * (W + .55), j, 0)); rope((s * W * .42, j, H * .52), a); peg(a)
    a = V((0, L + (1.0 if L > 3.5 else .7), 0)); rope((0, L + .03, H), a); peg(a)
    pole([(-.72, .5, .1), (-.66, L - .5, .12)], .8, .22, tint=STRAW, mat=CANVAS); pole([(.7, .7, .1), (.68, L - .5, .12)], .78, .2, tint=STRAW, mat=CANVAS)


def pavilion(r, peak, reach):
    """The commander's round tent, its door down -Y."""
    n, wall, over = 24, 2.15, r + .2; T = CLOTH_TILE
    def P(k, rad, z, bulge=0.0):
        a = math.tau * k / n - math.pi / 2; g = 1 + (bulge if k % 2 else -bulge); return V((rad * g * math.cos(a), rad * g * math.sin(a), z))
    circ = lambda k: k * 4 / n * 2 / 2
    prof = [(1.0, 0), (.80, .115), (.60, .25), (.42, .40), (.26, .57), (.12, .79), (.028, 1.0)]        # the roof hangs in from the pole
    grid = [[P(k, over * a, wall + (peak - wall) * z, .022 * (1 - z)) for k in range(n + 1)] for a, z in prof]
    cloth(grid, [[(circ(k), .30 + .68 * z) for k in range(n + 1)] for a, z in prof], .98)
    val = [[P(k, over + .02, wall - (.32 if k % 2 else .18)) for k in range(n + 1)], [P(k, over, wall, .022) for k in range(n + 1)]]        # the valance
    cloth(val, [[(circ(k), .62) for k in range(n + 1)], [(circ(k), .70) for k in range(n + 1)]], .86)
    door = 2
    w = [[P(k, r * g, z, .012) for k in range(door, n - door + 1)] for g, z in ((1.05, -.03), (1.0, 1.0), (.985, wall + .1))]
    cloth(w, [[(circ(k), v) for k in range(door, n - door + 1)] for v in (.012, .27, .58)], .95)
    for s in (-1, 1):
        g, ug = [], []
        for t in (0, .33, .66, 1):
            z = (wall + .02) * t - .02; edge = P(s * door, r * (1.05 - .06 * t), z); inner = V((s * (.06 + .62 * (1 - t) ** 1.2), -r - .1 - .28 * (1 - t), z)); mid = edge.lerp(inner, .5) + V((0, -.16 * (1 - t) - .03, 0))
            row = [inner, mid, edge]; ur = [(.05 + k * .1, max(.012, z / T)) for k in range(3)]
            g.append(row if s > 0 else list(reversed(row))); ug.append(ur if s > 0 else list(reversed(ur)))
        cloth(g, ug, .97, .5)
    pole([(0, 0, -.2), (0, 0, peak + 1.75)], .13, sides=6, taper=.6)
    lathe([(.16, peak - .22), (.13, peak + .05), (.07, peak + .16)], 8, CANVAS, (.5, .45, .38))
    for k in range(1, n, 2):
        if k in (1, n - 1): continue
        a = P(k, over + reach, 0); rope(P(k, over, wall - .02), a); peg(a)
    m = 9; g = []; ug = []                                 # the pennon, swallow-tailed
    for i in (0, .5, 1):
        row = []
        for j in range(m + 1):
            u = j / m; h = .92 - .42 * u; cut = .55 * (1 - abs(2 * i - 1)) * max(0, u - .55) / .45
            row.append(V((.07 + 2.15 * u - cut * 1.0, .20 * math.sin(u * 7.5) * u ** .6, peak + 1.62 - h * (1 - i) - .22 * u * u)))
        g.append(row); ug.append([(j / m, i) for j in range(m + 1)])
    cloth(g, ug, 1.0, .8, PENNON)


# ---- small things
def barrel(p, tint=None, lying=None):
    with at(p, rnd.random() * 6):
        t = tint or rnd.uniform(.72, .95); lathe([(.29, 0), (.37, .28), (.385, .45), (.37, .62), (.29, .9)], 10, WOOD, (t, t * .93, t * .83))
        for z, r in ((.13, .345), (.31, .39), (.59, .39), (.77, .345)): lathe([(r, z - .035), (r, z + .035)], 10, WOOD, IRON)


def sack(p, s=1.0):
    with at(p, rnd.random() * 6): lathe([(.24 * s, 0), (.36 * s, .14 * s), (.33 * s, .38 * s), (.12 * s, .56 * s), (.16 * s, .68 * s)], 8, CANVAS, SACK)


def spear(a, b):
    a, b = V(a), V(b); d = (b - a).normalized(); pole([a, b], .06, sides=4, caps=(False, False), tint=(.95, .88, .76)); pole([b - d * .02, b + d * .16, b + d * .42], .12, .04, taper=.1, tint=(.55, .57, .6), caps=(False, False))


def rack():
    for s in (-1, 1):
        for k in (-1, 1): pole([(s * .95 + k * .055, k * .38, -.2), (s * .95 + k * .055, -k * .06, 1.55)], .1)
    pole([(-1.15, 0, 1.42), (1.15, 0, 1.42)], .11)
    for i in range(6): x = -.8 + i * .32; spear((x, -.55, 0), (x + rnd.uniform(-.05, .05), .16 + rnd.uniform(0, .06), 2.5))


def handcart():
    for i in range(4): pole([(-.5 + i * .33, -1.05, .74), (-.5 + i * .33, 1.05, .74)], .31, .06)
    for s in (-1, 1):
        for z in (.92, 1.16): pole([(s * .68, -1.08, z), (s * .72, 1.08, z)], .05, .2)
        for y in (-.98, 0, .98): pole([(s * .64, y, .66), (s * .7, y, 1.3)], .08)
        pole([(s * .5, 1.0, .66), (s * .42, 2.5, .3)], .1)
        c = V((s * .86, -.1, .56)); n = 12
        for r0, w in ((.55, .1),):
            vs = []
            for i in range(n):
                a = math.tau * i / n
                for rr, dx in ((r0, -w / 2), (r0, w / 2), (r0 - .1, w / 2), (r0 - .1, -w / 2)): vs.append(c + V((dx, rr * math.cos(a), rr * math.sin(a))))
            fs = [(i * 4 + k, i * 4 + (k + 1) % 4, (i + 1) % n * 4 + (k + 1) % 4, (i + 1) % n * 4 + k) for i in range(n) for k in range(4)]
            add(vs, fs, [[(k * .1, i * .22), (k * .1 + .1, i * .22), (k * .1 + .1, i * .22 + .22), (k * .1, i * .22 + .22)] for i in range(n) for k in range(4)], WOOD, .85)
        for i in range(4): a = math.pi * i / 4 + .2; d = V((0, math.cos(a), math.sin(a))) * .47; pole([c - d, c + d], .06, caps=(False, False))
        pole([c - V((.12, 0, 0)), c + V((.12, 0, 0))], .18, sides=6)
    pole([(-.9, -.1, .56), (.9, -.1, .56)], .1, caps=(False, False)); pole([(-.55, -1.06, 1.05), (.55, -1.06, 1.05)], .05, .42)


def fire():
    for i in range(10):
        a = math.tau * i / 10; r = .78 + rnd.uniform(-.04, .04)
        with at((r * math.cos(a), r * math.sin(a), 0), rnd.random() * 6): g = rnd.uniform(.72, 1); lathe([(.17, -.06), (.2, .08), (.1, .2)], 5, CANVAS, tuple(c * g for c in STONE))
    for i in range(7): a = math.tau * i / 7 + .2; pole([(.62 * math.cos(a), .62 * math.sin(a), .05), (.06 * math.cos(a), .06 * math.sin(a), .36)], .14, sides=5, tint=(.2, .17, .15))
    lathe([(.5, -.02), (.42, .05), (.1, .08)], 9, CANVAS, (.12, .10, .09))
    for i in range(3): a = math.tau * i / 3 + .5; pole([(1.0 * math.cos(a), 1.0 * math.sin(a), -.1), (-.05 * math.cos(a), -.05 * math.sin(a), 2.15)], .08, sides=4)
    pole([(0, 0, 2.05), (0, 0, 1.28)], .035, sides=3, tint=IRON, caps=(False, False))
    lathe([(.17, .60), (.38, .72), (.45, .95), (.40, 1.18), (.45, 1.26)], 12, WOOD, IRON)


# ---- the camp
C_FIRE = V((*PLAN["fire"], 0)); GATE = math.radians(PLAN["gate"])
gate = 1.42
legs = []
for d in PLAN["towers"]:
    with at(spot(d, R + .25), facing(d)):
        foot_of.append(frame[-1].translation.copy()); tower(); foot_of.pop(); legs += [frame[-1] @ V((x, y, 0)) for x in (-1.38, 1.38) for y in (-1.38, 1.38)]
step = .37 / R; n = round((math.tau - 2 * (gate + .45) / R) / step)
for i in range(n + 1):
    a = GATE + (gate + .45) / R + i * (math.tau - 2 * (gate + .45) / R) / n; r = R + rnd.uniform(-.05, .05); p = V((r * math.sin(a), -r * math.cos(a), 0))
    if min((p - l).length for l in legs) < .30: continue
    stake(p, rnd.uniform(2.5, 2.95), rnd.uniform(.38, .44), V((rnd.uniform(-.05, .05), rnd.uniform(-.05, .05), 0)))
seg = 30; A = lambda i: GATE + (gate + .4) / R + i * (math.tau - 2 * (gate + .4) / R) / seg
for i in range(seg):                                       # the rail that ties the stakes, within
    for r, z in ((R - .27, 1.85),):
        pole([(r * math.sin(A(i) - .012), -r * math.cos(A(i) - .012), z + .04 * (i % 2)), (r * math.sin(A(i + 1) + .012), -r * math.cos(A(i + 1) + .012), z + .04 * (i % 2))], .15, .15, caps=(False, False))
with at(spot(PLAN["gate"], R), GATE):                                       # the gate
    for s in (-1, 1):
        stake((s * (gate + .2), 0, 0), 3.75, .5, tip=.4, sides=7, tint=.95)
        stake((s * (gate + .18), .95, 0), 3.35, .36, tip=.35, tint=.9); pole([(s * (gate + .2), -.25, 2.62), (s * (gate + .2), 1.15, 2.62)], .2)
        for i in range(4): x = s * (.19 + i * .35); pole([(x, .1, .08), (x, .1, 2.42 + rnd.uniform(-.04, .04))], .335, .09, up=V((0, 1, 0)))
        for z in (.55, 1.9): pole([(s * .05, -.0, z), (s * 1.36, -.0, z)], .1, .2, up=V((0, 1, 0)))
        pole([(s * .12, .0, .65), (s * 1.3, .0, 1.8)], .08, .17, up=V((0, 1, 0)))
    for y in (-.2, 1.05): pole([(-gate - .5, y, 2.62), (gate + .5, y, 2.62)], .22)
    for i in range(8): x = -1.42 + i * .405; z = 2.755 + rnd.uniform(-.008, .008); pole([(x, -.42, z), (x + rnd.uniform(-.02, .02), 1.28, z)], .385, .07)
    pole([(-.75, -.12, 1.25), (.75, -.12, 1.25)], .13)
for x, y, d, long, half in PLAN["tents"]:
    with at((x, y, 0), facing(d) + math.pi): ridge_tent(long, half)
with at((*PLAN["pavilion"][:2], 0)): pavilion(*PLAN["pavilion"][2:])
with at(C_FIRE): fire()
for d, r in PLAN["logs"]:          # logs to sit on
    p = C_FIRE + spot(d, r); a = math.radians(d); t = V((math.cos(a), math.sin(a), 0)); pole([p - t * .85 + V((0, 0, .2)), p + t * .85 + V((0, 0, .2))], .42, sides=7)
if PLAN["cart"]:
    with at((*PLAN["cart"][:2], 0), math.radians(PLAN["cart"][2])): handcart()
for d, r in PLAN["racks"]:
    with at(spot(d, r), facing(d)): rack()
for p in PLAN["barrels"]: barrel((p[0], p[1], 0))
K = 9.5 / R                                                # outside, by the gate: spaced as on the largest ring
for d in (-19.5, -23.6): barrel(spot(PLAN["gate"] + d * K, R + .75))
for d, r in ((PLAN["gate"] - 27.2 * K, R + .8), *PLAN["sacks"]): sack(spot(d, r), 1.15)
for d in (PLAN["gate"] + d * K for d in PLAN["spears"]): q = spot(d, R + .95); spear(q, spot(d + rnd.uniform(-.8, .8), R + .24) + V((0, 0, 2.6)))
for d in PLAN["wood"]:                                # firewood by the back stakes
    for j in range(3): p = spot(d, R - .85 + .0 * j) + V((0, 0, .16 + .27 * j)); a = math.radians(d); t = V((math.cos(a), math.sin(a), 0)); pole([p - t * .45, p + t * .45], .3, sides=6, tint=(1, .92, .8))

# ---- mesh, materials, shade
old = bpy.data.objects.get(NAME)
if old: m = old.data; bpy.data.objects.remove(old); bpy.data.meshes.remove(m)
me = bpy.data.meshes.new(NAME); me.from_pydata(verts, [], faces)
ob = bpy.data.objects.new(NAME, me); bpy.context.scene.collection.objects.link(ob)


def mat(name, img=None, nor=None, rough=.9, colour=None, strength=1.0):
    m = bpy.data.materials.get(name)
    if m and m.users: return m                              # another size wears it
    if m: bpy.data.materials.remove(m)
    m = bpy.data.materials.new(name); m.use_nodes = True; m.use_backface_culling = True; nt = m.node_tree
    bs = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"); bs.inputs["Roughness"].default_value = rough
    if colour: bs.inputs["Base Color"].default_value = (*colour, 1); return m
    t = nt.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(img, check_existing=True); t.image.reload()
    vc = nt.nodes.new("ShaderNodeVertexColor"); vc.layer_name = "Col"; mx = nt.nodes.new("ShaderNodeMix"); mx.data_type = "RGBA"; mx.blend_type = "MULTIPLY"; mx.inputs[0].default_value = 1
    nt.links.new(t.outputs["Color"], mx.inputs[6]); nt.links.new(vc.outputs["Color"], mx.inputs[7]); nt.links.new(mx.outputs[2], bs.inputs["Base Color"])
    k = nt.nodes.new("ShaderNodeTexImage"); k.image = bpy.data.images.load(nor, check_existing=True); k.image.reload(); k.image.colorspace_settings.name = "Non-Color"
    nm = nt.nodes.new("ShaderNodeNormalMap"); nm.inputs["Strength"].default_value = strength; nt.links.new(k.outputs["Color"], nm.inputs["Color"]); nt.links.new(nm.outputs["Normal"], bs.inputs["Normal"])
    return m


me.materials.append(mat("camp_wood", OUT + "camp_wood_base.jpg", OUT + "camp_wood_normal.jpg"))
me.materials.append(mat("camp_canvas", OUT + "camp_canvas_base.jpg", OUT + "camp_canvas_normal.jpg", .95, strength=.8))
me.materials.append(mat("camp_pennon", colour=(.03, .10, .36), rough=.85))
layer = me.uv_layers.new(name="UVMap"); feet_uv = me.uv_layers.new(name="Foot"); col = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
tree = BVHTree.FromPolygons([v.co for v in me.vertices], [p.vertices[:] for p in me.polygons]); dirs = []; ND, FAR = 14, 1.7
for i in range(ND): z = 1 - (i + .5) / ND; a = i * 2.399963; r = math.sqrt(1 - z * z); dirs.append((r * math.cos(a), r * math.sin(a), z))
shade = {}
for p in me.polygons:
    p.material_index = mats[p.index]; nn = p.normal; tx = nn.orthogonal().normalized(); ty = nn.cross(tx); tt = tints[p.index]
    for k, li in enumerate(p.loop_indices):
        f = feet[me.loops[li].vertex_index] or me.vertices[me.loops[li].vertex_index].co; feet_uv.data[li].uv = (f.x, 1 + f.y)   # glTF turns v over: (x, z) there
        layer.data[li].uv = uvs[p.index][k]; co = me.vertices[me.loops[li].vertex_index].co; o = co.lerp(p.center, .14) + nn * .02; hit = 0.0
        for x, y, z in dirs:
            d = tx * x + ty * y + nn * z; got = tree.ray_cast(o, d, FAR)
            if got[0] is not None: hit += 1 - got[3] / FAR
            elif d.z < 0 and max(o.z, 0) / -d.z < FAR: hit += 1 - max(o.z, 0) / -d.z / FAR
        shade.setdefault(me.loops[li].vertex_index if mats[p.index] == CANVAS else -li - 1, []).append((1 - .74 * hit / ND, li, tt, co.z, mats[p.index]))
for got in shade.values():
    s = sum(g[0] for g in got) / len(got)
    for _, li, tt, h, m in got:
        k = s * (1 - max(0.0, 1 - max(h, 0) / .8) * .25) if m == WOOD else s
        col.data[li].color_srgb = (k * tt[0], k * tt[1] * .985, k * tt[2] * .95, 1)
me.color_attributes.active_color = col
for p in me.polygons: p.use_smooth = True
me.set_sharp_from_angle(angle=math.radians(40)); me.calc_loop_triangles()
z = [v.co.z for v in me.vertices]
print(NAME, "tris", len(me.loop_triangles), "verts", len(me.vertices), "size", tuple(round(x, 2) for x in ob.dimensions), "z", round(min(z), 2), round(max(z), 2), "stakes", n, "zero", sum(p.area < 1e-7 for p in me.polygons))
