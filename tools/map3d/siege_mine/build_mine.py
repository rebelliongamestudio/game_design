"""The mouth of the besiegers' mine, run inside Blender: one model in metres of the camp's measure (a man is about 1.75).

A timbered way into a bank of turf, a boarded shed with raw hides over it, the earth they have carried out in a heap
beside it, the props that wait to go in, baskets, spades and a handcart. Z up; the mouth looks down -Y, away from the
town, and the way runs in along +Y towards it. UV2 ("Foot") as the camp's: the shed is lifted by its middle and stays
in one piece, the bank and the heap lie on the land point by point. Two materials: the camps' wood and mine_earth,
which is the bank's earth and, tinted, its turf, the hides and the wicker."""
import math
from mathutils import Vector as V, noise

ROOT = globals()["ROOT"]                                   # the checkout, set by whoever runs it (README.md)
lad = {"ROOT": ROOT, "__name__": "siege_mine"}             # what the ladders are built with, and none of the ladders
exec(compile(open(ROOT + "/tools/map3d/siege_ladders/build_ladders.py").read().split("NINE = ")[0], "ladder helpers", "exec"), lad)
lad["OUT"] = ROOT + "/assets/3D/buildings/siege_mine/"
lad["END"] = lad["END"].replace("camp_pennon", "mine_earth").replace("mats[p.index] == CANVAS", "mats[p.index] != WOOD")  # earth is shaded smooth
g = lad["helpers"](36)
exec(compile("def handcart" + lad["src"].split("def handcart")[1].split("def fire")[0], "camp handcart", "exec"), g)
pole, rnd, at, add, cloth, lathe = (g[k] for k in ("pole", "rnd", "at", "add", "cloth", "lathe"))
WOOD, EARTH = 0, 2
EARTH_TILE = 4.0
SOIL, FRESH, TURF = (.78, .74, .70), (.66, .63, .58), (.66, .82, .52)
RIM = (1.0, .97, .90)                                      # a hide's raw edge, its hair scraped off
HIDES = ((.74, .71, .66), (.55, .50, .47))
WICKER, IRON = (1.0, 1.0, .82), (.52, .54, .58)
HALF, DEEP = 1.75, 3.0                                     # the way in: half its width, and how far back it is seen
FRONT, HIGH = -.9, 2.95                                    # the front posts and the lintel's height
BANK = 2.25


def ease(t): t = max(0.0, min(1.0, t)); return t * t * (3 - 2 * t)
def rough(x, y, k=.9): return noise.noise(V((x * k, y * k, 3.7)))
def earth(vs, fs, tint): add(vs, fs, [[((vs[i][0] + vs[i][1] * .3) / EARTH_TILE, (vs[i][1] + vs[i][2]) / EARTH_TILE) for i in f] for f in fs], EARTH, tint, closed=False)


def sheet(grid, tint):
    """A skin of earth over grid[row][col]; `tint` of a cell by its middle."""
    m = len(grid[0])
    for i in range(len(grid) - 1):
        for j in range(m - 1):
            q = [V(grid[i][j]), V(grid[i][j + 1]), V(grid[i + 1][j + 1]), V(grid[i + 1][j])]
            c = sum(q, V()) / 4
            t = tint(c)
            if t: skin.append((q, t))


skin = []


def lay_skin():
    """The cells gathered by sheet(), as one skin: points that fall together are one, so that it is shaded smooth."""
    seen, vs = {}, []
    for q, _ in skin:
        for p in q:
            k = tuple(round(c, 3) for c in p)
            if k not in seen: seen[k] = len(vs); vs.append(p)
    b = len(g["verts"]); g["verts"].extend(vs); g["feet"].extend([None] * len(vs))
    for q, t in skin:
        q = [p for i, p in enumerate(q) if (p - q[i - 1]).length > .002]
        g["faces"].append([b + seen[tuple(round(c, 3) for c in p)] for p in q]); g["mats"].append(EARTH); g["tints"].append(t)
        g["uvs"].append([((p.x + p.y * .35) / EARTH_TILE, (p.y + p.z) / EARTH_TILE) for p in q])
    skin.clear()


# ---- the bank: a rise of turf cut open in front, its earth bare in the cut
def crest(x, y):
    side = ease(1 - (abs(x) - 2.6) / 3.0); back = ease(1 - (y - 2.4) / 3.2)
    return (BANK + .22 * rough(x, y)) * side * back - .12


XS = [-5.7, -5.1, -4.5, -3.9, -3.3, -2.7, -2.2, -HALF, -.9, 0, .9, HALF, 2.2, 2.7, 3.3, 3.9, 4.5, 5.1, 5.7]
YS = [0.0, .5, 1.1, 1.8, 2.4, DEEP, 3.6, 4.3, 5.0, 5.7]
edge = lambda x: .22 * rough(x, 9, 1.3)                    # the cut runs unevenly
top = [[V((x, y + (edge(x) if j == 0 else 0), crest(x, y))) for x in XS] for j, y in enumerate(YS)]


def turf(c):
    if abs(c.x) < HALF and c.y < DEEP: return None         # the way in
    return TURF


sheet(top, turf)
for side in (-1, 1):                                       # the cut: down from the turf's edge, a little out at the foot
    xs = [x for x in XS if x * side >= HALF - .01]; rows = []
    for t in (0, .12, .5, .8, 1):
        rows.append([V((x, edge(x) + (.06 if t == .12 else 0) - .42 * t ** 1.5 - .16 * abs(rough(x, t * 3, 1.7)) * (t > .2), crest(x, 0) * (1 - t) - .35 * t)) for x in xs])
    sheet(rows[1::-1], lambda c: TURF); sheet(rows[:0:-1], lambda c: SOIL)      # the turf hangs over a little
lay_skin()

# ---- the way in: frames that grow dark, boards between them, black at the end
g["foot_of"].append(V((0, 1.2, 0)))
dark = lambda y: max(.03, .62 * (1 - (y - FRONT) / (DEEP - FRONT)) ** 1.6)
earth([V((x, y, .05)) for y in (FRONT - .5, .3, 1.5, DEEP) for x in (-HALF, HALF)], [(0, 1, 3, 2)], SOIL)
earth([V((x, y, .05)) for y in (.3, 1.5, DEEP) for x in (-HALF, HALF)], [(0, 1, 3, 2)], (.30, .28, .26))
earth([V((x, y, .05)) for y in (1.5, DEEP) for x in (-HALF, HALF)], [(0, 1, 3, 2)], (.06, .06, .06))
earth([V((-HALF, DEEP - .34, -.1)), V((HALF, DEEP - .34, -.1)), V((HALF, DEEP - .34, HIGH + .3)), V((-HALF, DEEP - .34, HIGH + .3))], [(0, 1, 2, 3)], (.02, .02, .02))
for y in (FRONT, .55, 1.9):
    t = 1.0 if y == FRONT else dark(y); w = .42 if y == FRONT else .3
    for s in (-1, 1): pole([(s * (HALF - .02), y, -.6), (s * (HALF - .1), y, HIGH)], w, tint=t * rnd.uniform(.92, 1.0))
    pole([(-HALF - .35, y, HIGH + w * .4), (HALF + .35, y, HIGH + w * .4)], w * 1.05, tint=t)
pole([(-HALF + .1, FRONT - .02, .08), (HALF - .1, FRONT - .02, .08)], .26, .18, tint=.95)       # the sill
for s in (-1, 1): pole([(s * (HALF - .1), FRONT, HIGH - .75), (s * (HALF - .85), FRONT, HIGH)], .2, tint=.85)
n = 9
for i in range(n):                                         # the boards of its sides, seen within and without
    y = FRONT + .3 + i * (DEEP - FRONT - .4) / n; w = (DEEP - FRONT) / n
    for s in (-1, 1):
        for x, t in ((HALF + .02, dark(y)), (HALF + .13, rnd.uniform(.72, .95))):
            pole([(s * x, y, -.4), (s * x, y + rnd.uniform(-.02, .02), HIGH + .1)], .09, w * .97, up=V((0, 1, 0)), tint=t, caps=(False, False))

for i in range(9):                                         # and of its back, over the turf
    pole([(-HALF + (i + .5) * 2 * HALF / 9, DEEP + .05, .8), (-HALF + (i + .5) * 2 * HALF / 9, DEEP + .05, HIGH + .18)], .37, .08, up=V((0, 1, 0)), tint=rnd.uniform(.66, .84), caps=(False, False))

# ---- the roof: its ridge across the way, low in front and behind, boards that run down it, hides nailed on
RIDGE, EAVES = V((0, 1.05, 4.35)), (V((0, FRONT - .55, 3.12)), V((0, DEEP + .35, 2.95)))
WIDE = 2.65
for k, eave in enumerate(EAVES):
    x = -WIDE
    while x < WIDE - .05:
        w = min(rnd.uniform(.3, .44), WIDE - x); long = rnd.uniform(-.14, .1)
        lo = eave + (eave - RIDGE).normalized() * long; z = rnd.uniform(-.015, .02)
        pole([(x + w / 2, lo.y, lo.z + z), (x + w / 2 + rnd.uniform(-.02, .02), RIDGE.y + (.06 if k == 0 else -.06), RIDGE.z + z)], w - .025, .09, tint=rnd.uniform(.78, 1.04))
        x += w
pole([(-WIDE - .1, RIDGE.y, RIDGE.z + .07), (WIDE + .1, RIDGE.y, RIDGE.z + .06)], .2, .14, tint=.9)
for s in (-1, 1):                                          # the gables: boards up to the roof
    for i in range(8):
        y = FRONT + .1 + (i + .5) * (DEEP - FRONT) / 8
        a, b = (EAVES[0], RIDGE) if y < RIDGE.y else (EAVES[1], RIDGE); f = (y - a.y) / (b.y - a.y)
        pole([(s * (HALF + .16), y, HIGH - .2), (s * (HALF + .16), y, a.z + (b.z - a.z) * f - .06)], .08, .46, up=V((0, 1, 0)), tint=rnd.uniform(.66, .84), caps=(False, False))
    for eave in EAVES: pole([eave + V((s * (WIDE - .12), 0, -.12)), RIDGE + V((s * (WIDE - .12), 0, -.12))], .16, .2, tint=.8)


def hide(eave, x, down, wide, long, tint, turn=0.0):
    """A raw hide on the roof's slope by `eave`: its middle `x` across and `down` from the ridge, ragged and pale at its edge; what
    reaches past the eaves hangs down."""
    run = (eave - RIDGE); run.x = 0; L = run.length; run.normalize(); over = V((1, 0, 0)); nrm = over.cross(run).normalized()
    if nrm.z < 0: nrm = -nrm
    N, M = 14, 4; rim = [1 + .16 * math.sin(3 * math.tau * i / N + turn) + rnd.uniform(-.1, .1) for i in range(N)]
    grid, uv = [], []
    for k in range(M, -1, -1):
        row, ur = [], []
        for i in range(N + 1):
            a = math.tau * i / N; r = rim[i % N] * (k / M if k < M - 1 else (.86, 1)[k - M + 1])
            sq = 1 / max(abs(math.cos(a)), abs(math.sin(a))) ** .55          # squarer than round
            px, py = x + math.cos(a) * r * sq * wide / 2, down + math.sin(a) * r * sq * long / 2
            py = max(.02, py); hang = max(0, py - L - .1); py -= hang
            row.append(RIDGE + over * px + run * py - V((0, 0, hang)) + nrm * (.19 + .05 * abs(rough(px, py, 2.4)) - (.05 if k == M else 0)))
            ur.append((px / 2.2, py / 2.2))
        grid.append(row); uv.append(ur)
    if run.y < 0: grid, uv = [r[::-1] for r in grid], [r[::-1] for r in uv]            # its outer side up on either slope
    cloth(grid[:2], uv[:2], RIM, .5, EARTH); cloth(grid[1:], uv[1:], tint, .5, EARTH)


hide(EAVES[0], -.75, 1.1, 3.1, 2.0, HIDES[0], .4); hide(EAVES[0], 1.75, 2.35, 1.35, 1.6, HIDES[1], 2.0)   # one large, one small that hangs over the eaves
hide(EAVES[1], .2, 1.15, 2.6, 1.8, HIDES[0], 1.1)
g["foot_of"].pop()


# ---- what they have carried out, and what goes in
def heap(x, y, r, high, tint, seed):
    N, M = 18, 6; rows = []
    for k in range(M + 1):
        f = k / M; row = []
        for i in range(N + 1):
            a = math.tau * (i % N) / N; q = r * f * (1 + .16 * noise.noise(V((math.cos(a) * 1.3, math.sin(a) * 1.3, seed))))
            px, py = x + q * math.cos(a), y + q * math.sin(a) * .86
            row.append(V((px, py, high * (1 - f) ** 1.15 * (1 + .1 * rough(px, py, 2.6)) + .16 * rough(px, py, 1.9) * (0 < k < M) - (.15 if k == M else 0))))
        rows.append(row)
    sheet(list(reversed(rows)), lambda c: tint); lay_skin()


def basket(x, y, s=1.0, full=True):
    with at((x, y, 0), rnd.random() * 6):
        lathe([((.37 + .19 * i / 9 + .035 * (i % 2)) * s, .86 * s * i / 9) for i in range(10)], 10, EARTH, WICKER, EARTH_TILE)   # its weave, course on course
        lathe([(.48 * s, .87 * s), (.3 * s, (1.04 if full else .88) * s), (.05 * s, (1.12 if full else .885) * s)], 9, EARTH, FRESH if full else (.12, .1, .08), EARTH_TILE)


def spade(x, y, lean, long=2.3):
    foot = V((x, y, .1)); up = V((lean, .62, 2.0)).normalized(); side = V((1, 0, 0)); out = side.cross(up)
    pole([foot + up * .5, foot + up * long], .1, sides=5, tint=1.0)
    pole([foot + up * long - side * .2, foot + up * long + side * .2], .1, sides=5, tint=.9)
    pole([foot - up * .1, foot + up * .3, foot + up * .62], .42, .06, up=out, tint=IRON)


heap(4.1, -2.3, 2.6, 2.25, FRESH, 1.0); heap(2.7, -4.1, 1.15, .8, FRESH, 5.0)
for x, lean in ((-2.45, .05), (-3.05, -.12), (-3.75, .14)): spade(x, -1.02 + rnd.uniform(-.06, .06), lean)
basket(-2.75, -2.1, 1.05); basket(-1.65, -3.6, 1.0, False); basket(1.95, -2.05, .95)
lad["poles"](g, (-4.35, -3.0, 0), 5, 3.4, .5)
with at((.35, -4.2, 0), 2.2): g["handcart"]()
with at((.35, -4.2, 0), 2.2): earth([V((x, y, .82 + (.42 if abs(x) < .1 else 0) * (1 if abs(y) < .8 else .4))) for y in (-1, -.5, .5, 1) for x in (-.62, 0, .62)],
                                     [(i * 3 + j, i * 3 + j + 1, i * 3 + j + 4, i * 3 + j + 3) for i in range(3) for j in range(2)], FRESH)
lad["write"](g, "mine_mouth")
