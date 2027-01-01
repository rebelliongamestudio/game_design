"""The short sword's crossguard: a plain straight iron bar across the blade. Runs in Blender.

  import guard; guard.build(SWORD.npz); guard.bake(FOLDER)
SWORD.npz is what `swap.py --sword` writes: the sword in its socket's frame, in metres, the blade along +y, its edges to
+z and -z. The bar stands in that frame. `bake` writes FOLDER/guard.npz (corners, normals, map places) and
FOLDER/guard_{base,mr,n}.png, which `swap.py` puts into every soldier's file.
"""
import bpy
import numpy as np

NAME = "short_sword"
Y0, Y1 = 0.0622, 0.0848                         # what the bar covers at the blade: the grip's end and the blade's root
MIDDLE = (Y0 + Y1) / 2
# from the blade outwards: along z, how deep (x), how high (y). The middle, no longer than the blade is wide, is as deep as
# it takes to close the grip; from there the bar runs out straight.
# The ends are no free choice: at rest a corner of one is the farthest the infantryman and the militiaman reach to the
# side, and the formation places the men by that reach. It is the star's, so the men stand where they stood.
STATIONS = ((0.0, 0.0450, Y1 - Y0), (0.011, 0.0435, Y1 - Y0), (0.018, 0.0350, 0.0222), (0.0245, 0.0265, 0.0206),
            (0.030, 0.0245, 0.0196), (0.0825, 0.0221, 0.0184), (0.0850, 0.020705, 0.0176))
EDGE = 0.0028                                   # the chamfer
# the two places the star's faces had in the weapon's cell of the atlas (512 x 1024 pixels): left, top; and pixels a metre
CELL, PLACES, SCALE = (512, 1024), ((108, 517), (108, 767)), 1250
FINER = 4                                       # the maps are baked this much finer than the cell
IRON = (0.128, 0.120, 0.106)                    # linear; the star's own, as its rust-free parts read
ROUGH, METAL = 0.39, 0.31


def ring(z, deep, high):
    x, y, e = deep / 2, high / 2, EDGE if abs(z) < 0.084 else EDGE * 0.6
    return np.array([(x, -y + e, z), (x, y - e, z), (x - e, y, z), (-x + e, y, z), (-x, y - e, z), (-x, -y + e, z),
                     (-x + e, -y, z), (x - e, -y, z)]) + (0, MIDDLE, 0)


def bar():
    """Corners, normals and places in the cell, a row a corner, three rows a triangle."""
    rows = [(-z, d, h) for z, d, h in STATIONS[:0:-1]] + list(STATIONS)
    rings = [ring(*r) for r in rows]
    top = rows[-1][0]
    out = []

    def put(corners, normals, places):
        for t in ((0, 1, 2), (0, 2, 3)):
            out.extend((corners[i], normals[i], places[i]) for i in t)

    size = np.array(rows)
    lean = np.diff(size[:, 1:], axis=0) / np.diff(size[:, :1], axis=0) / 2
    lean = np.concatenate([lean[:1], (lean[1:] + lean[:-1]) / 2, lean[-1:]])
    lean[[0, -1]] = lean[[1, -2]] = 0                       # the arms are flat to their ends

    def facing(side, row):
        axis, sign = (1, 0, 1, 0)[side // 2], (1, 1, -1, -1)[side // 2]
        v = np.array((0.0, 0.0, -lean[row][0 if axis else 1]))
        v[0 if axis else 1] = sign
        return v / np.linalg.norm(v)

    for k, ((r0, r1), (a, b)) in enumerate(zip(zip(rows, rows[1:]), zip(rings, rings[1:]))):
        for side in range(8):
            i, j = side, (side + 1) % 8
            # a chamfer carries the normals of the faces it joins, so the edge reads round
            s_i, s_j = (side, side) if side % 2 == 0 else (side - 1, (side + 1) % 8)
            half = 0 if side in (7, 0, 1, 2) else 1         # front with the blade's side, back with the grip's
            sign = 1 if half == 0 else -1
            place = []
            for p, z in ((a[i], r0[0]), (b[i], r1[0]), (b[j], r1[0]), (a[j], r0[0])):
                if side in (2, 6):
                    u = 0.0285 + 0.0235 + p[0] * sign       # the broad face, beside
                else:
                    u = 0.0135 + (p[1] - MIDDLE) * sign * (1 if side in (0, 4) else 1.18)
                left, upper = PLACES[half]
                place.append((left + u * SCALE, upper + 2 + (z + top) * SCALE))
            put([a[i], b[i], b[j], a[j]], [facing(s_i, k), facing(s_i, k + 1), facing(s_j, k + 1), facing(s_j, k)], place)
    for half, (r, k) in enumerate(((rings[0], -1), (rings[-1], 1))):
        left, upper = PLACES[half]
        at = [(left + 16 + p[0] * SCALE, upper + 2 + 2 * top * SCALE + 14 + (p[1] - MIDDLE) * SCALE) for p in r]
        # a hammered end: its normals lean outwards, so it reads a little round and takes light from the side
        swell = [np.array((p[0], p[1] - MIDDLE, 0.0)) for p in r]
        swell = [0.6 * v / np.linalg.norm(v) + (0, 0, k) for v in swell]
        swell = [v / np.linalg.norm(v) for v in swell]
        for i in range(1, 7):
            for c in ((0, i, i + 1) if k > 0 else (0, i + 1, i)):
                out.append((r[c], swell[c], at[c]))
    p, n, uv = (np.array(x, float) for x in zip(*out))
    t = p.reshape(-1, 3, 3)
    turned = (np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]) * n.reshape(-1, 3, 3).mean(1)).sum(1) < 0
    order = np.arange(len(p)).reshape(-1, 3)
    order[turned] = order[turned][:, ::-1]
    order = order.ravel()
    return p[order], n[order], uv[order]


def mesh_object(name, p, n, uv, into):
    me = bpy.data.meshes.new(name)
    me.from_pydata(p.tolist(), [], np.arange(len(p)).reshape(-1, 3).tolist())
    me.uv_layers.new(name="UVMap").data.foreach_set("uv", uv.ravel())
    me.shade_smooth()
    me.normals_split_custom_set(n.tolist())
    ob = bpy.data.objects.new(name, me)
    into.objects.link(ob)
    return ob


def build(sword, at=(9.0, 0, 1.0)):
    """The sword without its guard, and the bar on it, in a collection of their own."""
    old = bpy.data.collections.get(NAME)
    if old:
        for ob in list(old.objects):
            bpy.data.objects.remove(ob)
    col = old or bpy.data.collections.new(NAME)
    if not old:
        bpy.context.scene.collection.children.link(col)
    p, n, uv = bar()
    guard = mesh_object("short_sword_guard", p, n, np.c_[uv[:, 0] / CELL[0], 1 - uv[:, 1] / CELL[1]], col)
    d = np.load(sword)
    rest = mesh_object("short_sword_rest", *(d[k][d["rest"]].reshape(-1, w) for k, w in (("p", 3), ("n", 3), ("uv", 2))), col)
    for ob in (guard, rest):
        ob.location = at
    print("guard", len(p) // 3, "triangles; the rest", len(d["rest"]))
    return guard, rest


def iron(guard):
    """Forged iron, a little pitted, bare on its edges and dark where it meets the blade."""
    mat = bpy.data.materials.get("short_sword_iron") or bpy.data.materials.new("short_sword_iron")
    guard.data.materials.clear()
    guard.data.materials.append(mat)
    mat.use_nodes = True
    t = mat.node_tree
    t.nodes.clear()

    def node(kind, **inputs):
        x = t.nodes.new(kind)
        for k, v in inputs.items():
            x.inputs[int(k[1:]) if k[1:].isdigit() else k].default_value = v
        return x

    def math(op, a, b):
        x = t.nodes.new("ShaderNodeMath")
        x.operation = op
        for i, v in enumerate((a, b)):
            if isinstance(v, (int, float)):
                x.inputs[i].default_value = v
            else:
                t.links.new(v, x.inputs[i])
        return x.outputs[0]

    place = t.nodes.new("ShaderNodeTexCoord").outputs["Object"]
    noises = []
    for scale, detail in ((60, 4), (420, 3), (1100, 2)):
        x = node("ShaderNodeTexNoise", Scale=scale, Detail=detail)
        t.links.new(place, x.inputs["Vector"])
        noises.append(x.outputs[0])
    round_ = node("ShaderNodeBevel", Radius=0.0022)
    geometry = t.nodes.new("ShaderNodeNewGeometry")
    dot = t.nodes.new("ShaderNodeVectorMath")
    dot.operation = "DOT_PRODUCT"
    t.links.new(round_.outputs[0], dot.inputs[0])
    t.links.new(geometry.outputs["True Normal"], dot.inputs[1])
    bare = math("MINIMUM", math("MULTIPLY", math("SUBTRACT", 1.0, dot.outputs["Value"]), 5.0), 1.0)
    ao = node("ShaderNodeAmbientOcclusion", Distance=0.03)
    shade = math("ADD", 0.35, math("MULTIPLY", ao.outputs["AO"], 0.65))
    pits = math("MINIMUM", math("MAXIMUM", math("MULTIPLY", math("SUBTRACT", noises[1], 0.56), 9.0), 0.0), 1.0)
    worn = math("ADD", math("MULTIPLY", noises[0], 0.5), math("MULTIPLY", noises[1], 0.5))
    tone = math("MULTIPLY", shade, math("SUBTRACT", math("ADD", math("ADD", -0.25, math("MULTIPLY", worn, 2.5)), math("MULTIPLY", bare, 1.3)), math("MULTIPLY", pits, 0.4)))
    colour = t.nodes.new("ShaderNodeVectorMath")
    colour.operation = "SCALE"
    colour.inputs[0].default_value = IRON
    t.links.new(tone, colour.inputs["Scale"])
    rough = math("ADD", ROUGH - 0.06, math("MULTIPLY", math("SUBTRACT", worn, math("MULTIPLY", bare, 0.4)), 0.14))
    mr = t.nodes.new("ShaderNodeCombineXYZ")
    mr.inputs[0].default_value, mr.inputs[2].default_value = 1.0, METAL
    t.links.new(rough, mr.inputs[1])
    bump = node("ShaderNodeBump", Strength=0.8, Distance=0.0009)
    t.links.new(math("SUBTRACT", math("MULTIPLY", noises[2], 0.5), pits), bump.inputs["Height"])
    surface = t.nodes.new("ShaderNodeBsdfPrincipled")
    t.links.new(bump.outputs[0], surface.inputs["Normal"])
    glow, end, image = (t.nodes.new(k) for k in ("ShaderNodeEmission", "ShaderNodeOutputMaterial", "ShaderNodeTexImage"))
    t.nodes.active = image
    return t, {"base": colour.outputs[0], "mr": mr.outputs[0], "n": surface.outputs[0]}, glow, end, image


def bake(folder):
    scene, guard = bpy.context.scene, bpy.data.objects["short_sword_guard"]
    t, from_, glow, end, image = iron(guard)
    was = scene.render.engine, scene.cycles.samples, scene.render.bake.margin, scene.render.bake.use_selected_to_active
    chosen = list(bpy.context.selected_objects), bpy.context.view_layer.objects.active
    for ob in bpy.context.selected_objects:
        ob.select_set(False)
    guard.select_set(True)
    bpy.context.view_layer.objects.active = guard
    scene.render.engine, scene.cycles.samples = "CYCLES", 64
    scene.render.bake.margin, scene.render.bake.use_selected_to_active = 3 * FINER, False
    try:
        for name, out in from_.items():
            im = bpy.data.images.new("guard_" + name, CELL[0] * FINER, CELL[1] * FINER, alpha=True)
            im.colorspace_settings.name = "sRGB" if name == "base" else "Non-Color"
            im.generated_color = (0, 0, 0, 0)
            image.image = im
            if name != "n":
                t.links.new(out, glow.inputs["Color"])
            t.links.new(out if name == "n" else glow.outputs[0], end.inputs["Surface"])
            bpy.ops.object.bake(type="NORMAL" if name == "n" else "EMIT", use_clear=True)
            im.filepath_raw, im.file_format = "%s/guard_%s.png" % (folder, name), "PNG"
            im.save()
            bpy.data.images.remove(im)
    finally:
        scene.render.engine, scene.cycles.samples, scene.render.bake.margin, scene.render.bake.use_selected_to_active = was
        guard.select_set(False)
        for ob in chosen[0]:
            ob.select_set(True)
        bpy.context.view_layer.objects.active = chosen[1]
    p, n, uv = bar()
    np.savez("%s/guard.npz" % folder, p=p, n=n, uv=uv)
