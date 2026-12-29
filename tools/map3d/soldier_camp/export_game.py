"""The camps and the two marks as the game loads them (#1896), run inside Blender after build_camp.py has built the
three. Geometry only: the textures lie beside the .glb files and the scenes give the materials. Empties name what the
map puts in: `Man_<clip>_<n>` a small man and what he does (one on a tower lies at its floor's height), `Fire` the hearth."""
import bpy, math
from mathutils import Vector as V

ROOT = globals()["ROOT"]                                   # the checkout, set by whoever runs it
GAME = ROOT + "/assets/3D/buildings/soldier_camp/"
TOOLS = ROOT + "/tools/map3d/soldier_camp/"
# x, y of the ground, the turn in degrees, the clip, the height he stands at
MEN = {
    "large": [(-1.9, -.6, 80, "GARRISON", 0), (1.5, .6, -60, "GARRISON", 0), (-1.0, -4.4, 90, "SLASH", 0), (.75, -4.4, -90, "BLOCK", 0),
              (2.3, -11.2, 0, "STANDBY", 0), (7.0, -6.8, 46, "STANDBY", 3.4)],
    "medium": [(-1.75, -1.3, 80, "GARRISON", 0), (1.5, -.7, -60, "GARRISON", 0), (-1.2, -5.0, 90, "SLASH", 0), (.55, -5.0, -90, "BLOCK", 0)],
    "small": [(-1.1, -.4, 60, "GARRISON", 0), (2.75, -2.6, 90, "SLASH", 0), (4.5, -2.6, -90, "BLOCK", 0)],
}
FIRE = {"large": (0, -1.1), "medium": (0, -1.6), "small": (.3, -1.3)}
MAN = 1.12      # a man of the camp over the game's infantryman


def empty(name, p, turn=0.0, size=1.0, parent=None):
    old = bpy.data.objects.get(name)
    if old: bpy.data.objects.remove(old)
    e = bpy.data.objects.new(name, None); bpy.context.scene.collection.objects.link(e)
    e.location = p; e.rotation_euler = (0, 0, math.radians(turn)); e.scale = (size,) * 3; e.empty_display_size = .5; e.parent = parent
    return e


def out(objs, path):
    for o in bpy.data.objects: o.select_set(o in objs)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_vertex_color="ACTIVE", export_animations=False,
                              export_image_format="NONE", export_tangents=False, export_apply=True)


for size in ("large", "medium", "small"):
    o = bpy.data.objects["camp_" + size]; o.hide_set(False); was = o.location.copy(); o.location = (0, 0, 0)
    if not any(m.type == "TRIANGULATE" for m in o.modifiers): o.modifiers.new("Triangles", "TRIANGULATE")
    for e in [e for e in bpy.data.objects if e.type == "EMPTY" and e.name.split("_")[0] in ("Man", "Fire")]: bpy.data.objects.remove(e)
    kids = [empty("Man_%s_%d" % (clip, i), (x, y, up), turn, MAN, o) for i, (x, y, turn, clip, up) in enumerate(MEN[size])] + [empty("Fire", (*FIRE[size], 0), 0, 1, o)]
    out([o] + kids, GAME + "camp_%s.glb" % size); o.location = was

# ---- the marks: a hammer for a camp that goes up, a pick for one that comes down, each held at the origin and swung in the plane of x and z
helpers = open(TOOLS + "build_camp.py").read().split("# ---- the camp\n")[0]
for name in ("mark_build", "mark_strike"):
    g = {"ROOT": ROOT, "SIZE": "large", "__name__": "mark"}; exec(compile(helpers, "helpers", "exec"), g); pole = g["pole"]; IRON = (.30, .315, .34)
    pole([(0, 0, -.12), (0, 0, 1.62)], .17, .2, sides=6, tint=(1, .9, .78))
    if name == "mark_build":
        pole([(-.50, 0, 1.52), (-.42, 0, 1.52), (.42, 0, 1.52), (.50, 0, 1.52)], .40, .40, sides=8, tint=IRON)
        for s in (-1, 1): pole([(s * .36, 0, 1.52), (s * .56, 0, 1.52)], .50, .50, sides=8, tint=(.42, .44, .47))
    else:
        for s in (-1, 1): pole([(0, 0, 1.56), (s * .36, 0, 1.54), (s * .70, 0, 1.42), (s * 1.0, 0, 1.20)], .30, .24, taper=.25, tint=IRON)
        pole([(-.17, 0, 1.56), (.17, 0, 1.56)], .36, .36, tint=(.42, .44, .47))
    old = bpy.data.objects.get(name)
    if old: m = old.data; bpy.data.objects.remove(old); bpy.data.meshes.remove(m)
    me = bpy.data.meshes.new(name); me.from_pydata(g["verts"], [], g["faces"]); ob = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(ob)
    me.materials.append(bpy.data.materials["camp_wood"]); uv = me.uv_layers.new(name="UVMap"); foot = me.uv_layers.new(name="Foot"); col = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
    for p in me.polygons:
        p.use_smooth = True
        for k, li in enumerate(p.loop_indices):
            uv.data[li].uv = g["uvs"][p.index][k]; foot.data[li].uv = (0, 1); col.data[li].color_srgb = (*g["tints"][p.index], 1)
    me.color_attributes.active_color = col; me.set_sharp_from_angle(angle=math.radians(35)); ob.location = (-16 if name == "mark_build" else -13, 0, 0)
    ob.modifiers.new("Triangles", "TRIANGULATE"); at = ob.location.copy(); ob.location = (0, 0, 0); out([ob], GAME + name + ".glb"); ob.location = at
    me.calc_loop_triangles(); print(name, len(me.loop_triangles), "tris")
