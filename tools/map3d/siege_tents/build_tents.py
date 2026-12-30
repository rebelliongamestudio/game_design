"""The tents behind the regiments before a besieged town, run inside Blender: three models, each one tent and what lies
beside it. They are the camps' own tents, built by the same functions (../soldier_camp/build_camp.py), and wear the
camps' materials. Metres of the camp's measure (a man is about 1.75), Z up, the open end down -Y, the middle of its
ground at the origin. UV2 ("Foot") as the camp's: each point is lifted by the land under it."""
import bpy
from mathutils import Matrix

ROOT = globals()["ROOT"]                                   # the checkout, set by whoever runs it (README.md)
ROUND = .74                                                # the round tent's size to a camp's: it stands a head over the ridge tents, no more
OUT = ROOT + "/assets/3D/buildings/siege_tents/"
src = open(ROOT + "/tools/map3d/soldier_camp/build_camp.py").read()
END = src.split("# ---- mesh, materials, shade\n")[1].replace('"stakes", n, ', "")


def helpers(seed):
    """The camp's functions, with nothing built yet."""
    g = {"ROOT": ROOT, "SIZE": "small", "__name__": "siege_tents"}
    exec(compile(src.split("# ---- the watchtower")[0], "camp helpers", "exec"), g)
    exec(compile("def ridge_tent" + src.split("def ridge_tent")[1].split("def rack")[0], "camp tents", "exec"), g)
    g["rnd"].seed(seed)
    return g


def long_tent(g):
    with g["at"]((0, -2.0, 0)): g["ridge_tent"](4.0, 1.5)
    g["barrel"]((1.75, -2.35, 0)); g["barrel"]((2.35, -1.75, 0))


def short_tent(g):
    with g["at"]((0, -1.35, 0)): g["ridge_tent"](2.8, 1.35, 2.2)
    g["sack"]((-1.75, -1.75, 0), 1.2); g["sack"]((-1.5, -2.35, 0), 1.1)


def round_tent(g):
    g["frame"].append(Matrix.Scale(ROUND, 4)); g["pavilion"](1.95, 4.3, .75); g["frame"].pop()


for seed, name, make in ((11, "tent_long", long_tent), (12, "tent_short", short_tent), (13, "tent_round", round_tent)):
    g = helpers(seed); make(g); g["NAME"] = name
    exec(compile(END, "camp ending", "exec"), g)
    me = g["me"]; used = {p.material_index for p in me.polygons}
    if g["PENNON"] not in used: me.materials.pop(index=g["PENNON"])
    ob = g["ob"]
    for o in bpy.data.objects: o.select_set(o.name == ob.name)
    bpy.context.view_layer.objects.active = ob
    tri = ob.modifiers.new("Triangles", "TRIANGULATE")
    bpy.ops.export_scene.gltf(filepath=OUT + name + ".glb", export_format="GLB", use_selection=True, export_vertex_color="ACTIVE",
                              export_animations=False, export_image_format="NONE", export_tangents=False, export_apply=True)
    ob.modifiers.remove(tri)
