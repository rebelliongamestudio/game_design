"""The besiegers' scaling ladders, run inside Blender: three models that wear the camps' wood.

ladders_begun and ladders_ready are signs beside the regiments, in metres of the camp's measure (a man is about 1.75):
a trestle the ladders lean on, three of them with one more in the making on two horses and the poles for the rest, or
all nine. scaling_ladder is one ladder for the town's wall, in the wall's own metres, for a wall is no sign: it lies
along +Y from its foot at the origin, its rungs across X, its hooks turned down, and whoever sets it leans it.
Z up. UV2 ("Foot") as the camp's: each thing is lifted by its own foot."""
import bpy, math
from mathutils import Vector as V, Matrix

ROOT = globals()["ROOT"]                                   # the checkout, set by whoever runs it (README.md)
OUT = ROOT + "/assets/3D/buildings/siege_ladders/"
src = open(ROOT + "/tools/map3d/soldier_camp/build_camp.py").read()
END = src.split("# ---- mesh, materials, shade\n")[1].replace('"stakes", n, ', "")
WALL_LONG, WALL_WIDE, WALL_TILE = 17.4, 4.4, 3.2            # wide and stout: it must be found on a wall seen from afar
BACK = -1.7                                                # the trestle stands this far behind the middle of its ground
CLEAR = 4.0                                                # the wall's ladder is built this high: no ground darkens it
IRON = (.20, .205, .22)


def helpers(seed):
    """The camp's functions, with nothing built yet."""
    g = {"ROOT": ROOT, "SIZE": "small", "__name__": "siege_ladders"}
    exec(compile(src.split("# ---- the watchtower")[0], "camp helpers", "exec"), g)
    exec(compile("# ---- small things" + src.split("# ---- small things")[1].split("def spear")[0], "camp small things", "exec"), g)
    g["rnd"].seed(seed)
    return g


def ladder(g, foot, head, across, wide, r, rungs, hook, tile, tint=None, stout=1.15):
    """Two round rails from `foot` to `head`, `wide` apart along `across`, the rungs through them, an iron hook on each."""
    pole, rnd = g["pole"], g["rnd"]
    foot, head, across = V(foot), V(head), V(across).normalized(); run = head - foot; up = run.normalized(); out = across.cross(up).normalized()
    if out.z < 0: out = -out                               # the way it looks: up from the ground, or away from what it leans on
    tint = tint or rnd.uniform(.86, 1.0)
    for hand in (-1, 1):
        a = foot + across * hand * wide / 2; b = head + across * hand * wide * .44
        pole([a - up * r * 3, a.lerp(b, .5) + out * r * .3, b], r * 2, sides=6, taper=.8, tint=tint, tile=tile, wob=r * .15)
        if hook:
            c = b - up * r
            pole([c, c + up * hook * .7, c + up * hook - out * hook * .35, c + up * hook * .8 - out * hook * .8, c + up * hook * .35 - out * hook * .9], r * .8, sides=5, tint=IRON, tile=tile)
    for i in range(rungs):
        f = (i + .8) / (rungs + .6); w = wide * (1 - .12 * f) / 2 + r * 1.5; p = foot + run * f
        pole([p - across * w, p + across * w], r * stout, sides=5, tint=tint * rnd.uniform(.9, 1.08), tile=tile)


def trestle(g, half, high):
    pole, rnd = g["pole"], g["rnd"]
    for x in (-half, 0, half):
        g["foot_of"].append(V((x, BACK, 0)))
        for y in (-1.15, 1.15): pole([(x, y, -.6), (x, y * .12, high)], .26, tint=.8)
        pole([(x, -.72, high * .42), (x, .72, high * .42)], .18, tint=.78)
        g["foot_of"].pop()
    for y in (-.22, .1): pole([(-half - .6, y, high + .1), (0, y, high + .12), (half + .6, y, high + .08)], .24, tint=.86)
    for a, b in (((-half, -.62), (0, -.35)), ((half, -.62), (0, -.35))):
        pole([(a[0], a[1], high * .46), (b[0], b[1], high * .86)], .15, tint=.76)


def poles(g, p, n, long, a):
    """Trimmed poles in a heap, their butts together."""
    rnd = g["rnd"]; row, k, z = n, 0, .13
    with g["at"](p, a):
        while row > 0 and k < n * 3:
            for i in range(row):
                x = (i - (row - 1) / 2) * .29 + rnd.uniform(-.03, .03); L = long * rnd.uniform(.86, 1.04)
                g["pole"]([(x, -L / 2 + rnd.uniform(-.2, .2), z), (x * 1.05, L / 2, z + rnd.uniform(-.02, .04))], .27, sides=6, taper=.72, tint=rnd.uniform(.88, 1.12)); k += 1
            row -= 1; z += .24
        for y in (-long * .3, long * .3): g["pole"]([(-n * .16, y, .02), (n * .16, y, .02)], .16, tint=.7)


def rack(g, places, begun):
    half, high = 4.0, 3.0; rnd = g["rnd"]
    trestle(g, half, high)
    for x in places:                                       # each its foot out before the trestle, its head over the beam
        y = -2.7 + rnd.uniform(-.18, .18); L = rnd.uniform(5.7, 6.2); lean = math.atan2(high + .28, -y - .3)
        ladder(g, (x, y, .02), (x + rnd.uniform(-.1, .1), y + L * math.cos(lean), L * math.sin(lean)), (1, rnd.uniform(-.05, .05), 0), .62, .085, 11, .42, 1.3)
    if begun:
        for y in (3.0, 6.1):                               # one lies in the making on two horses
            for x in (-1.0, 1.0): g["pole"]([(x * 1.25 - .6, y - .4, -.4), (x - .6, y, .92)], .16, tint=.8); g["pole"]([(x * 1.25 - .6, y + .4, -.4), (x - .6, y, .92)], .16, tint=.8)
            g["pole"]([(-2.0, y, .95), (.8, y, .95)], .2, tint=.84)
        ladder(g, (-.6, 1.7, 1.14), (-.6, 7.3, 1.14), (1, 0, 0), .66, .09, 6, 0, 1.3, tint=1.0)
        poles(g, (3.3, 4.6, 0), 5, 5.4, .16)
    else:
        poles(g, (3.4, 3.4, 0), 2, 4.6, .3)
        ladder(g, (-3.6, 1.9, .1), (1.6, 2.7, .1), (-.15, 1, 0), .62, .085, 11, .42, 1.3)
    for i in range(16):                                    # chips of the work, flat on the ground
        x, y, a = rnd.uniform(-3, 3.4), rnd.uniform(1.6, 6), rnd.uniform(0, 3)
        g["pole"]([(x, y, .03), (x + .3 * math.cos(a), y + .3 * math.sin(a), .04)], .13, .05, tint=1.15)


def write(g, name, down=0.0):
    g["NAME"] = name; exec(compile(END, "camp ending", "exec"), g)
    me = g["me"]; used = {p.material_index for p in me.polygons}
    for i in (2, 1):
        if i not in used: me.materials.pop(index=i)
    ob = g["ob"]; me.transform(Matrix.Translation((0, 0, -down)))
    for o in bpy.data.objects: o.select_set(o.name == ob.name)
    bpy.context.view_layer.objects.active = ob
    tri = ob.modifiers.new("Triangles", "TRIANGULATE")
    bpy.ops.export_scene.gltf(filepath=OUT + name + ".glb", export_format="GLB", use_selection=True, export_vertex_color="ACTIVE",
                              export_animations=False, export_image_format="NONE", export_tangents=False, export_apply=True)
    ob.modifiers.remove(tri)


NINE = [-3.75 + i * .94 for i in range(9)]
g = helpers(31)
with g["at"]((0, BACK, 0)): rack(g, NINE[1:4], True)
write(g, "ladders_begun")
g = helpers(32)
with g["at"]((0, BACK, 0)): rack(g, NINE, False)
write(g, "ladders_ready")
g = helpers(33); g["foot_of"].append(V((0, 0, 0)))
ladder(g, (0, 0, CLEAR), (0, WALL_LONG, CLEAR), (1, 0, 0), WALL_WIDE, .4, 11, 2.0, WALL_TILE, tint=1.0, stout=1.6); g["foot_of"].pop(); write(g, "scaling_ladder", CLEAR)
