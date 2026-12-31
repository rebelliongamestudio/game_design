"""The besiegers' trebuchet before a besieged town, run inside Blender.

A counterweight engine of about 1450, drawn and ready: its long arm is wound down behind it, its box of earth, the weight, hangs
high in front from the short end, and the sling of the long end lies in its trough with the stone to throw. No round stones
in the box: they would read as the shot, and the engine as built the wrong way round. Metres of its own, on the camp's measure (a man is about
1.75), Z up, it throws towards +Y, the ground at Z = 0; the timbers that lie on the ground go on a little below it.
Two materials: camp_wood, the camp's own (build_camp.py), so the two stand together as one work, and siege_trim
(make_trim.py: stone and iron, wicker, rope).
UV2 ("Foot") as the camp's: the engine is lifted by its middle and stays level, what lies beside it by its own foot."""
import bpy, bmesh, math
from mathutils import Vector as V, Matrix

ROOT = globals()["ROOT"]                                   # the checkout, set by whoever runs it (README.md)
HERE = ROOT + "/assets/3D/buildings/trebuchet/"             # the pictures siege_trim wears
src = open(ROOT + "/tools/map3d/soldier_camp/build_camp.py").read()
G = {"ROOT": ROOT, "SIZE": "large", "__name__": "trebuchet"}
exec(compile(src.split("# ---- the watchtower")[0], "camp helpers", "exec"), G)
add, pole, lathe, frame, foot_of, rnd, at = (G[k] for k in ("add", "pole", "lathe", "frame", "foot_of", "rnd", "at"))
exec(compile("# ---- small things" + src.split("# ---- small things")[1].split("def spear")[0], "camp small things", "exec"), G)
barrel, sack = G["barrel"], G["sack"]
WOOD, CANVAS, TRIM, T = 0, 1, 2, G["WOOD_TILE"]
IRON, STONE, ROPE, EARTH, HIDE, WITHY = (.27, .28, .31), (1.0, 1.0, 1.0), (.90, .90, .88), (.52, .41, .30), (.50, .35, .23), (1.0, .95, .85)
STEP = .85
X, Y, Z = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))


def beam(path, w, h=None, up=Z, c=.09, tint=None, taper=1.0, mat=WOOD, caps=(True, True), wob=.012):
    """A hewn timber with its edges taken off (`c` of its lesser side); `w` across, `h` along `up`."""
    h = h or w; ends = [V(p) for p in path]; pts = ends[:1]
    for a, b in zip(ends, ends[1:]):                                                    # the shade is worked out point by point: none may lie far from the next
        n = max(1, round((b - a).length / STEP)); pts += [a.lerp(b, (i + 1) / n) for i in range(n)]
    ax = (pts[-1] - pts[0]).normalized()
    if abs(ax.dot(up)) > .97: up = Y if abs(ax.dot(Y)) < .9 else X
    sx = ax.cross(up).normalized(); sy = sx.cross(ax).normalized(); k = c * min(w, h) * 2
    ring = [(w / 2 - k / 2, -h / 2), (w / 2, -h / 2 + k / 2), (w / 2, h / 2 - k / 2), (w / 2 - k / 2, h / 2),
            (-w / 2 + k / 2, h / 2), (-w / 2, h / 2 - k / 2), (-w / 2, -h / 2 + k / 2), (-w / 2 + k / 2, -h / 2)]
    n = 8; run = [0.0]
    for a, b in zip(pts, pts[1:]): run.append(run[-1] + (b - a).length)
    arc = [0.0]
    for i in range(n): arc.append(arc[-1] + math.dist(ring[i], ring[(i + 1) % n]))
    vs = []
    for j, p in enumerate(pts):
        g = 1 + (taper - 1) * run[j] / run[-1]; off = sx * rnd.uniform(-wob, wob) + sy * rnd.uniform(-wob, wob) if 0 < j < len(pts) - 1 else V()
        for x, y in ring: vs.append(p + off + sx * x * g + sy * y * g)
    u0, v0 = rnd.random(), rnd.random(); fs, uv = [], []
    for j in range(len(pts) - 1):
        for i in range(n):
            m = (i + 1) % n; fs.append((j * n + i, j * n + m, (j + 1) * n + m, (j + 1) * n + i))
            a, b, e, d = u0 + arc[i] / T, u0 + arc[i + 1] / T, v0 + run[j] / T, v0 + run[j + 1] / T; uv.append([(a, e), (b, e), (b, d), (a, d)])
    for want, base, order in ((caps[0], 0, range(n - 1, -1, -1)), (caps[1], (len(pts) - 1) * n, range(n))):
        if want: fs.append([base + i for i in order]); uv.append([(u0 + ring[i][0] / T, v0 + ring[i][1] * .3 / T) for i in order])
    if mat == TRIM:                                                                     # iron: its longer side along the sheet
        flip = run[-1] > arc[-1]; uv = [[((b - v0 if flip else a - u0) * T * .8 + u0, .68 + max(-.16, min(((a - u0) if flip else (b - v0)) * T * .8, .30))) for a, b in f] for f in uv]
    add(vs, fs, uv, mat, tint if tint is not None else rnd.uniform(.80, 1.0))


def shade_of(c, least): k = rnd.uniform(least, 1); return tuple(q * k for q in c)


def along(a, b, n, lift=0.0):
    a, b = V(a), V(b); return [a.lerp(b, i / n) + Z * lift * math.sin(math.pi * i / n) for i in range(n + 1)]


def band(p, ax, w, h, up=Z, wide=.10, thick=.035):
    """An iron strap round a timber `w` by `h` whose length runs along `ax`."""
    ax = V(ax).normalized(); beam([V(p) - ax * wide / 2, V(p) + ax * wide / 2], w + thick, h + thick, up, tint=IRON, mat=TRIM, wob=0)


def coil(p, ax, ring, r, tint):
    """One turn of rope round what stands along `ax`: `ring` is its path, points from the middle `p`."""
    n = len(ring); vs = []
    for e, out in ((-.52, 0), (-.26, .8), (.26, .8), (.52, 0)): vs += [V(p) + c + c.normalized() * r * out + ax * r * e for c in ring]
    arc = [0.0]
    for a, b in zip(ring, ring[1:] + ring[:1]): arc.append(arc[-1] + (b - a).length)
    fs, uv = [], []; u0 = rnd.random()
    for k in range(3):
        for i in range(n):
            m = (i + 1) % n; f = (k * n + i, k * n + m, (k + 1) * n + m, (k + 1) * n + i); w = [(u0 + arc[i], .03 + k * .066), (u0 + arc[i + 1], .03 + k * .066), (u0 + arc[i + 1], .03 + (k + 1) * .066), (u0 + arc[i], .03 + (k + 1) * .066)]
            if (vs[f[1]] - vs[f[0]]).cross(vs[f[2]] - vs[f[0]]).dot((vs[f[0]] + vs[f[2]]) / 2 - V(p)) < 0: f, w = f[::-1], w[::-1]
            fs.append(f); uv.append(w)
    add(vs, fs, uv, TRIM, tint, closed=False)


def lash(p, ax, w, h, up=Z, turns=5, r=.062):
    """Rope wound round a timber."""
    ax = V(ax).normalized(); sx = ax.cross(up).normalized(); sy = sx.cross(ax); k = .14 * min(w, h)
    ring = [sx * x + sy * y for x, y in ((w / 2 - k, -h / 2), (w / 2, -h / 2 + k), (w / 2, h / 2 - k), (w / 2 - k, h / 2), (-w / 2 + k, h / 2), (-w / 2, h / 2 - k), (-w / 2, -h / 2 + k), (-w / 2 + k, -h / 2))]
    for i in range(turns): coil(V(p) + ax * (i - (turns - 1) / 2) * r, ax, ring, r, shade_of(ROPE, .82))


def on_sheet(first, move):
    """Lays the pieces built since face `first` on siege_trim: `move` takes their old place to the new."""
    for k in range(first, len(G["uvs"])): G["uvs"][k] = [move(*w) for w in G["uvs"][k]]


def cord(path, r=.045, sides=6, tint=ROPE):
    """A rope: the strip of the sheet goes once round it."""
    k = len(G["faces"]); pole(path, r * 2, sides=sides, tint=tint, mat=TRIM, caps=(False, False), tile=1.0)
    lo = min(a for f in G["uvs"][k:] for a, _ in f); hi = max(a for f in G["uvs"][k:] for a, _ in f)
    on_sheet(k, lambda a, b: (b * 1.6, .015 + (a - lo) / (hi - lo) * .22))


def bolt(p, d, r=.05):
    d = V(d).normalized(); pole([V(p) - d * .02, V(p) + d * .045], r * 2, sides=6, tint=IRON, mat=TRIM, caps=(False, True)); on_sheet(len(G["uvs"]) - 7, lambda a, b: (a, .7 + b % .1))


def wheel(c, ax, r, w, n=16, tint=None):
    """A drum or a disc about `ax`."""
    ax = V(ax).normalized(); t = ax.orthogonal().normalized(); s = ax.cross(t); vs = []; u0 = rnd.random()
    for e in (-1, 1): vs += [V(c) + ax * e * w / 2 + (t * math.cos(math.tau * i / n) + s * math.sin(math.tau * i / n)) * r for i in range(n)]
    st = math.tau * r / n / T; fs = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] + [list(range(n - 1, -1, -1)), list(range(n, 2 * n))]
    uv = [[(u0 + i * st, 0), (u0 + (i + 1) * st, 0), (u0 + (i + 1) * st, w / T), (u0 + i * st, w / T)] for i in range(n)]
    disc = [(u0 + math.cos(math.tau * i / n) * r / T, math.sin(math.tau * i / n) * r / T) for i in range(n)]
    uv += [list(reversed(disc)), disc]
    if tint is IRON: uv = [[(a, .55 + abs(b) % .4) for a, b in f] for f in uv[:n]] + [[(a, .75 + (b * .5)) for a, b in f] for f in uv[n:]]
    add(vs, fs, uv, TRIM if tint is IRON else WOOD, tint or rnd.uniform(.8, .95))


def ball(p, r, tint=None):
    """A stone dressed round by hand: not quite a ball."""
    k = tint or rnd.uniform(.80, 1.0); n, u0, a0 = 10, rnd.random(), rnd.random() * 6; lat = (.42, .94, 1.42, 1.90, 2.42); vs, uv = [], []; axis = Matrix.Rotation(rnd.random() * 3, 3, V((rnd.random(), rnd.random(), .3)).normalized())
    for a in lat: vs += [V((math.sin(a) * math.cos(math.tau * i / n + a0), math.sin(a) * math.sin(math.tau * i / n + a0), -math.cos(a))) * r * rnd.uniform(.955, 1.03) for i in range(n)]
    vs += [V((0, 0, -r)), V((0, 0, r))]; S = math.tau * r * 1.1; at_v = lambda a: .55 + a / math.pi * .40; fs = []
    for q in range(4):
        for i in range(n): m = (i + 1) % n; fs.append((q * n + i, q * n + m, (q + 1) * n + m, (q + 1) * n + i)); uv.append([(u0 + i / n * S, at_v(lat[q])), (u0 + (i + 1) / n * S, at_v(lat[q])), (u0 + (i + 1) / n * S, at_v(lat[q + 1])), (u0 + i / n * S, at_v(lat[q + 1]))])
    for i in range(n):
        m = (i + 1) % n; fs += [(m, i, 5 * n), (4 * n + i, 4 * n + m, 5 * n + 1)]
        uv += [[(u0 + (i + 1) / n * S, at_v(lat[0])), (u0 + i / n * S, at_v(lat[0])), (u0 + (i + .5) / n * S, .55)], [(u0 + i / n * S, at_v(lat[4])), (u0 + (i + 1) / n * S, at_v(lat[4])), (u0 + (i + .5) / n * S, .95)]]
    add([V(p) + axis @ v for v in vs], fs, uv, TRIM, tuple(c * k for c in STONE))


# ---- measures
AXLE = V((0, 0, 5.15)); LONG, SHORT = 7.9, 2.0; DOWN = math.radians(31.5)           # the arm, about its axle, drawn
arm = V((0, -math.cos(DOWN), -math.sin(DOWN))); over = arm.cross(X).normalized()       # towards its tip, and square to it
if over.z < 0: over = -over
TIP, HEEL = AXLE + arm * LONG, AXLE - arm * SHORT
SIDE = 1.5                                                                            # the middle of each side frame
UNDER = -.35                                                                          # how far the ground timbers go down
foot_of[-1] = V((0, 0, 0))

# ---- the ground frame: two sills, the timbers across them, the outriggers
def lying(a, b, w, top, tint=None):                                                    # a timber on the ground, bedded in it
    a, b = V(a), V(b); low = UNDER - top * .1; m = Z * (top + low) / 2; beam([a + m, a.lerp(b, .5) + m, b + m], w, top - low, tint=tint)
for s in (-1, 1): lying((s * SIDE, -8.75, 0), (s * SIDE, 3.75, 0), .46, .42)
for y, w, reach in ((3.05, .42, 2.05), (0, .46, 3.75), (-2.95, .42, 2.05), (-5.55, .40, 2.0), (-8.1, .44, 2.1)):
    lying((-reach, y, 0), (reach, y, 0), w, .60 if y in (0, 3.05) else .50)
    for s in (-1, 1): bolt((s * SIDE, y, .60 if y in (0, 3.05) else .50), Z, .07)
for s in (-1, 1):                                                                      # stakes that hold the outriggers
    for y in (-.36, .36): pole([(s * 3.45, y, -.3), (s * 3.45, y, .95)], .15, sides=6, taper=.85)

# ---- the side frames
top = AXLE.z - .42
for s in (-1, 1):
    x = s * SIDE
    beam(along((x, 0, .40), (x, 0, top + .1), 2), .44, .46, Y)                           # the king post
    for f in (-1, 1):                                                                  # the two long legs
        a, b = V((x, f * 2.98, .52)), V((x, f * .20, top - .12)); beam(along(a, b, 2), .36, .38, X)
        d = (b - a).normalized(); band(a + d * .42, d, .36, .38, X); band(b - d * .55, d, .36, .38, X)
        beam([(x, f * 2.1, .36), (x, f * .12, 1.95)], .22, .24, X)                         # and the short brace inside them
        g = lambda z: f * (2.98 - 2.78 * (z - .52) / (top - .64))
        bolt((x + s * .19, g(2.55), 2.55), X * s, .06)
    beam([(x + s * .30, -2.28, 2.55), (x + s * .30, 2.28, 2.55)], .20, .26)                # the rail across the legs
    beam([(x - s * .30, -1.42, 3.72), (x - s * .30, 1.42, 3.72)], .18, .24)
    a, b = V((s * 3.42, 0, .55)), V((x + s * .22, 0, top - .55)); beam(along(a, b, 2), .32, .34, Y)    # the prop from the outrigger
    d = (b - a).normalized(); band(a + d * .4, d, .32, .34, Y); beam([(s * 2.55, 0, .5), (x + s * .15, 0, 1.75)], .2, .22, Y)
    for f in (-1, 1):                                                                  # the cheeks that hold the axle
        beam([(x, f * .31, top - .55), (x, f * .31, AXLE.z + .30)], .50, .25, Y); band((x, f * .31, top + .02), Z, .50, .25, Y, .12)
    beam([(x, -.52, AXLE.z + .36), (x, .52, AXLE.z + .36)], .46, .18)                       # the cap over it, strapped down
    for f in (-1, 1): band((x, f * .315, AXLE.z + .362), Y, .46, .18, Z, .09); bolt((x, f * .31, AXLE.z + .46), Z, .055)
    for i in range(9):                                                                 # treads up a leg, for whoever greases the axle
        z = .95 + i * .42; g = -(2.98 - 2.78 * (z - .52) / (top - .64));
        if s > 0: beam([(x + s * .10, g - .08, z), (x + s * .52, g - .08, z)], .09, .08, caps=(False, True))
wheel(AXLE, X, .19, 3.98, 12, .62)                                                      # the axle, shod with iron
for s in (-1, 1):
    for x, r in ((SIDE - .33, .23), (SIDE + .40, .225), (.40, .235)): wheel(AXLE + X * s * x, X, r, .10, 12, IRON)

ARM = len(G["faces"])
# ---- the arm: a great timber with two lighter ones strapped on, stout at the axle, thin at the tip
P = lambda d, o=0.0, x=0.0: AXLE + arm * d + over * o + X * x
WH = lambda d: 1 - .60 * max(0, d) / LONG
beam([P(-SHORT - .25), P(-.6), P(.9)], .50, .62, over); beam([P(.88), P(LONG * .35), P(LONG * .7), P(LONG)], .50, .62, over, taper=.42)
for x in (-.33, .33): beam([P(-SHORT - .1, 0, x), P(0, 0, x), P(2.7, 0, x * .92)], .17, .44, over, taper=.8)
beam([P(-1.1, -.40), P(1.7, -.40)], .40, .22, over)                                         # the saddle on the axle
for d in (-1.55, -.72, .72, 1.55): band(P(d, -.06 if abs(d) < 1.2 else 0), arm, .86, .70 if abs(d) > 1.2 else 1.0, over, .11)
for d, w in ((2.45, .80), (3.55, .46), (4.6, .42), (5.7, .37), (6.75, .33)):
    (lash if d in (2.45, 4.6, 6.75) else band)(P(d), arm, w, .62 * (1 - .58 * max(0, d - .88) / (LONG - .88)) + .02, over)
OTHER = len(G["faces"])
# the iron horn at the tip, and the two cords of the sling
pole([P(LONG - .1), P(LONG + .22, .02), P(LONG + .42, .10)], .10, sides=6, taper=.6, tint=IRON, mat=TRIM); on_sheet(len(G["uvs"]) - 14, lambda a, b: (b, .6 + a % .3)); wheel(P(LONG - .12), arm, .19, .12, 10, IRON)
POUCH = V((0, -3.75, .66))
for x in (-.13, .13):
    a = P(LONG + (.12 if x > 0 else .28), .0, x * .4); cord([a, a + V((x * .4, .35, -.22)), V((x, TIP.y + 1.2, .60)), V((x, -5.0, .61)), V((x * .5, POUCH.y - .66, .71))], .046)

# ---- the trough, the pouch and its stone
for x in (-.37, .37): beam([(x, -7.0, .60), (x, -.75, .60)], .07, .28)
for i in range(4): x = -.255 + .17 * i; beam([(x, -7.0, .55), (x, -.75, .55)], .165, .07, tint=rnd.uniform(.78, .95))
for y in (-6.6, -4.3, -2.2): beam([(-.47, y, .50), (.47, y, .50)], .12, .10)
def sheet(p, L, W, sag, tint):                                                         # the leather the stone lies in
    n, m = 8, 4; g = [[V(p) + V(((j / m - .5) * W * (1 - .75 * abs(2 * i / n - 1) ** 2), (i / n - .5) * L, sag * (abs(2 * i / n - 1) ** 2 * .5 + abs(2 * j / m - 1) ** 2))) for j in range(m + 1)] for i in range(n + 1)]
    G["cloth"](g, [[(i * .12, .6 + j * .09) for j in range(m + 1)] for i in range(n + 1)], tint, .7, TRIM)
sheet(POUCH + Z * -.04, 1.5, .62, .20, HIDE); ball(POUCH + Z * .31, .32, 1.0)

# ---- the box of stones, hung on its own axle from the arm's heel
H = P(-SHORT + .12, 0); BW, BD, BH = 1.05, .95, 1.62; TOP = H.z - .78                     # half its width and depth, and its height
wheel(H, X, .13, 2.5, 10, .6)
for s in (-1, 1): wheel(H + X * s * 1.18, X, .19, .07, 10, IRON)
c0 = V((0, H.y, TOP - BH))
for s in (-1, 1):                                                                      # its hangers
    for f in (-1, 1):
        a, b = V((s * (BW + .02 + .008 * f), H.y + f * .10, H.z + .08 - .008 * f)), V((s * (BW + .11 + .008 * f), H.y + f * (BD - .16), TOP - BH + .1)); beam([a, a.lerp(b, .5), b], .13, .22, X)
        bolt(a.lerp(b, .55) + X * s * .06, X * s, .05); bolt(a.lerp(b, .9) + X * s * .06, X * s, .05)
    band(H + X * s * (BW + .02) + Z * .05, X, .42, .34, Z, .20)
for i in range(6):                                                                     # its planks
    z = TOP - BH + BH * (i + .5) / 6; h = BH / 6 - .018
    for s in (-1, 1):
        beam([(-BW + .03, H.y + s * BD, z), (BW - .03, H.y + s * BD, z)], .09, h, tint=rnd.uniform(.74, 1)); beam([(s * BW, H.y - BD - .06, z), (s * BW, H.y + BD + .06, z)], .09, h, tint=rnd.uniform(.74, 1))
for s in (-1, 1):
    for x in (-.78, 0, .78): beam([(x, H.y + s * (BD + .10), TOP - BH - .06), (x, H.y + s * (BD + .10), TOP + .07)], .15, .11, Y)
for i in range(5): y = H.y - BD + .19 + i * (2 * BD - .38) / 4; beam([(-BW - .12, y, TOP - BH - .05), (BW + .12, y, TOP - BH - .05)], .34, .11)
for z in (TOP - BH + .30, TOP - .26):                                                      # iron round it, close to the planks
    for s in (-1, 1):
        beam([(-BW - .06, H.y + s * (BD + .055), z), (BW + .06, H.y + s * (BD + .058), z)], .025, .10, tint=IRON, mat=TRIM, wob=0)
        beam([(s * (BW + .052), H.y - BD - .06, z), (s * (BW + .052), H.y + BD + .064, z)], .025, .092, tint=IRON, mat=TRIM, wob=0)
nx, ny = 9, 9; vs = [V(((i / (nx - 1) - .5) * 2 * (BW - .05), H.y + (j / (ny - 1) - .5) * 2 * (BD - .05), TOP - .07 + .40 * math.sin(math.pi * i / (nx - 1)) * math.sin(math.pi * j / (ny - 1)) + rnd.uniform(-.03, .03))) for i in range(nx) for j in range(ny)]
add(vs, [(i * ny + j, (i + 1) * ny + j, (i + 1) * ny + j + 1, i * ny + j + 1) for i in range(nx - 1) for j in range(ny - 1)],
    [[(p.x, .72 + (p.y - H.y) * .22) for p in (vs[i * ny + j], vs[(i + 1) * ny + j], vs[(i + 1) * ny + j + 1], vs[i * ny + j + 1])] for i in range(nx - 1) for j in range(ny - 1)], TRIM, EARTH, closed=False)

# ---- the windlass behind, and its ropes to the arm through the blocks on the timber before it
W0 = V((0, -8.1, 1.22))
for s in (-1, 1):
    beam([(s * 1.12, W0.y, .45), (s * 1.12, W0.y, 1.62)], .26, .36, Y); band((s * 1.12, W0.y, 1.42), Z, .26, .36, Y, .09)
    beam([(s * 1.12, W0.y + .95, .50), (s * 1.12, W0.y + .1, 1.25)], .16, .18, X)
    beam([(s * 1.12, W0.y, .55), (s * 1.12, W0.y + 1.05, .55)], .22, .18)
wheel(W0, X, .24, 2.05, 14, .8)
for s in (-1, 1):
    wheel(W0 + X * s * 1.42, X, .20, .42, 10, .85); wheel(W0 + X * s * 1.27, X, .235, .05, 10, IRON); wheel(W0 + X * s * 1.60, X, .225, .05, 10, IRON)
    for i in range(2):                                                                 # the handspikes
        a = math.radians(38 + 90 * i + 14 * s); d = V((0, math.cos(a), math.sin(a))); beam([W0 + X * s * 1.42 - d * .95 + X * s * .06 * (i * 2 - 1), W0 + X * s * 1.42 + d * .95 + X * s * .06 * (i * 2 - 1)], .085, .085, X)
    c = V((s * .62, -5.55, .74)); wheel(c, X, .17, .10, 12, .75)                             # the block
    for e in (-.08, .08): beam([c + V((e, 0, -.26)), c + V((e, 0, .20))], .035, .24, Y, tint=IRON, mat=TRIM, wob=0)
    A = P((5.75), .02, s * .22)
    cord([W0 + V((s * .62, .15, -.23)), V((s * .62, -6.8, .72)), c + V((0, -.02, -.15)), c + V((0, .165, .04)), c.lerp(A, .5) + V((0, .06, 0)), A], .036)
    for i in range(7):                                                                 # its turns on the drum
        coil(W0 + X * s * (.38 + i * .078), X, [V((0, math.cos(math.tau * k / 14), math.sin(math.tau * k / 14))) * .24 for k in range(14)], .074, shade_of(ROPE, .80))
lash(P(5.75), arm, .37, .40, over, 5)

# ---- what holds the arm down until the order: a rope from each side of it to a ring in the timber below, clear of the trough
HOLD = P(6.75)
for s in (-1, 1):
    foot = V((s * .50, -5.62, .60)); cord([HOLD + X * s * .13 - Z * .05, HOLD.lerp(foot, .5) + X * s * .10, foot], .042)
    for i in range(6):                                                                 # the ring
        a, b = math.tau * i / 6, math.tau * (i + 1) / 6; k = len(G["faces"]); c = V((s * .50, -5.62, .55)); pole([c + V((0, math.cos(a), math.sin(a))) * .085, c + V((0, math.cos(b), math.sin(b))) * .085], .045, sides=4, tint=IRON, mat=TRIM, caps=(False, False)); on_sheet(k, lambda a, b: (a, .6 + b % .3))

# ---- beside it: the stones to throw, a basket of earth, the mallet, a spare timber
foot_of[-1] = None
r = .30; c = V((-3.1, -4.1, 0)); st = r * 2.02
for l, n in ((0, 3), (1, 2), (2, 1)):
    for i in range(n):
        for j in range(n): ball(c + V(((i - (n - 1) / 2) * st, (j - (n - 1) / 2) * st, r * .92 + l * st * .707)), r * rnd.uniform(.94, 1.03))
for p in ((-2.25, -5.6), (-4.1, -5.45), (-2.2, -2.75)): ball(V((*p, r * .8)), r * rnd.uniform(.9, 1.05))
def basket(x, y):
    with at((x, y, 0), rnd.random() * 6):
        for prof, tint, lo, hi in (([(.27, 0), (.35, .26), (.40, .54)], WITHY, .27, .48), ([(.40, .53), (.435, .56), (.42, .61), (.36, .59)], WITHY, .34, .44), ([(.37, .54), (.26, .68), (.09, .76)], EARTH, .6, .9)):
            k = len(G["faces"]); lathe(prof, 14, TRIM, tint, tile=1.0, uoff=0); top = max(b for f in G["uvs"][k:-2] for _, b in f)
            on_sheet(k, lambda a, b: (a, lo + (b / top if 0 <= b <= top else b % top / top) * (hi - lo)))
basket(2.65, 2.35); basket(3.35, 2.9)
for i, (x, z) in enumerate(((2.75, .15), (3.08, .15), (2.92, .42))): pole([(x, -6.9 + .15 * i, z), (x + .05, -5.4, z), (x, -3.7 - .1 * i, z)], .30, sides=8, tint=(1, .92, .8), taper=.9)
k = len(G["faces"]); barrel((2.7, -7.75, 0))
for f in range(k, len(G["faces"])):                                                    # its hoops are iron here too
    if G["tints"][f] == G["IRON"]: G["mats"][f] = TRIM; G["tints"][f] = IRON; G["uvs"][f] = [(a, .6 + b % .3) for a, b in G["uvs"][f]]

# ---- new wood for the arm, old for the rest: from afar the engine is known by its arm
for f in range(len(G["faces"])):
    if G["mats"][f] == WOOD: G["tints"][f] = tuple(t * k for t, k in zip(G["tints"][f], (1.0, .95, .84) if ARM <= f < OTHER else (.50, .49, .48)))

# ---- mesh, materials, shade: the camp's own ending, on this engine's points
end = src.split("# ---- mesh, materials, shade\n")[1].replace('"stakes", n, ', "").replace("mats[p.index] == CANVAS", "mats[p.index] != WOOD")
G["NAME"] = "trebuchet"
exec(compile(end, "camp ending", "exec"), G)
me = G["me"]; me.materials[TRIM] = G["mat"]("siege_trim", HERE + "siege_trim_base.jpg", HERE + "siege_trim_normal.jpg", .88); me.materials.pop(index=CANVAS)
for p in me.polygons: p.material_index = 0 if G["mats"][p.index] == WOOD else 1
for name in ("camp_canvas", "camp_pennon"):
    m = bpy.data.materials.get(name)
    if m and not m.users: bpy.data.materials.remove(m)
bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4]); bm.to_mesh(me); bm.free()   # no face of more than four sides
