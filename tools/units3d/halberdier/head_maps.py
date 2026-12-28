"""The halberd's maps, baked in Blender from its fine head: `halberd_{base,normal,orm}.png`.

`gear.py` runs this (`bake()`), with the atlas rectangles `M` and the gear's scene `SCENE` handed in. The fine head
`halberd_high` wears forged iron (`forge()`): dark scale, pitted and hammered, ground bright on the blade's
bevel. Cycles draws it onto the low head `halberd`, a pass a map: the tangent normals (OpenGL, as the
spearman's), the colour, the roughness, the metal and how much of the sky each point sees. Where the baked
normals turn outward over a few pixels there is an edge, a rivet's head or a collar: iron is rubbed bright there
(`_rubbed()`), and stays dark in a hollow.

The map is the size and the layout of the spearman's gear map below its panels: the shaft's, the leather's, the
iron's and the oak's row is copied from that map, so `pole()` lays the halberd's shaft and shoe where it lays the
spear's. The head's pieces fill the part over that row, where the spearman's map holds the pavise.
"""
from pathlib import Path

import bpy
import numpy as np

REACH = (0.004, 0.012)                   # metres: how far out of the low head a ray starts, how far it looks
MARGIN = 8                               # pixels each piece is spread past its own edge
SUPER = 2                                # the bake's pixels to one of the map's, each way: a rounded edge is 1.3 pixels wide
DARK, WORN, RUST = (0.060, 0.057, 0.055), (0.38, 0.41, 0.44), (0.105, 0.062, 0.040)
RUB = (0.04, 0.22, (0.635, 0.655, 0.675), 0.30)   # an edge rubbed bright: from which spread, over how much; its colour as the map holds it, its roughness
EMPTY = {"base": (0.25, 0.25, 0.25), "normal": (0.5, 0.5, 1.0), "rough": (0.6,) * 3, "metal": (1.0,) * 3, "ao": (1.0,) * 3}


def forge():
    """Forged iron, for the fine head. Its colour, roughness and metal each leave through a node of that name,
    so that the bake can read one at a time."""
    mat = bpy.data.materials.get("halberd_forge") or bpy.data.materials.new("halberd_forge")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    new, link = nt.nodes.new, nt.links.new

    def noise(scale, detail, rough=0.55):
        n = new("ShaderNodeTexNoise")
        n.inputs["Scale"].default_value, n.inputs["Detail"].default_value, n.inputs["Roughness"].default_value = scale, detail, rough
        link(coord.outputs["Object"], n.inputs["Vector"])
        return fac(n)

    def fac(node):
        return node.outputs.get("Fac") or node.outputs.get("Factor")

    def ramp(value, low, high):
        r = new("ShaderNodeMapRange")
        r.inputs["From Min"].default_value, r.inputs["From Max"].default_value = low, high
        link(value, r.inputs["Value"])
        return r.outputs["Result"]

    def maths(op, a, b):
        n = new("ShaderNodeMath")
        n.operation = op
        for socket, v in zip(n.inputs, (a, b)):
            if isinstance(v, (int, float)):
                socket.default_value = v
            else:
                link(v, socket)
        return n.outputs[0]

    def mix(share, a, b, name=None):
        n = new("ShaderNodeMix")
        n.data_type = "RGBA"
        if name:
            n.name = name
        link(share, n.inputs[0])
        for socket, v in zip((n.inputs[6], n.inputs[7]), (a, b)):       # of a colour mix: its factor, A and B
            if isinstance(v, tuple):
                socket.default_value = (*v, 1.0)
            else:
                link(v, socket)
        return n.outputs[2]

    coord = new("ShaderNodeTexCoord")
    ground = new("ShaderNodeAttribute")
    ground.attribute_name = "ground"
    pits = ramp(noise(520.0, 5.0, 0.7), 0.60, 0.74)                 # deep specks of the forge's scale
    dents = noise(70.0, 2.0)                                        # the hammer's flats
    mottle = ramp(noise(34.0, 4.0), 0.30, 0.72)
    rust = maths("MULTIPLY", ramp(noise(21.0, 5.0, 0.65), 0.58, 0.70), maths("SUBTRACT", 1.0, fac(ground)))
    bright = maths("MULTIPLY", fac(ground), ramp(noise(260.0, 2.0), -0.9, 0.7))
    scale = mix(mottle, DARK, tuple(c * 2.1 for c in DARK))
    colour = mix(bright, mix(rust, scale, RUST), WORN, "COLOUR")
    rough = mix(bright, mix(rust, mix(mottle, (0.52,) * 3, (0.66,) * 3), (0.85,) * 3), (0.30,) * 3, "ROUGH")
    metal = mix(rust, (1.0,) * 3, (0.35,) * 3, "METAL")
    height = maths("SUBTRACT", maths("MULTIPLY", dents, 0.35), maths("MULTIPLY", pits, maths("SUBTRACT", 1.0, maths("MULTIPLY", fac(ground), 0.8))))
    bump = new("ShaderNodeBump")
    bump.inputs["Strength"].default_value, bump.inputs["Distance"].default_value = 0.6, 0.0007
    link(height, bump.inputs["Height"])
    bsdf = new("ShaderNodeBsdfPrincipled")
    bsdf.name = "IRON"
    link(colour, bsdf.inputs["Base Color"])
    link(rough, bsdf.inputs["Roughness"])
    link(metal, bsdf.inputs["Metallic"])
    link(bump.outputs["Normal"], bsdf.inputs["Normal"])
    out = new("ShaderNodeOutputMaterial")
    out.name = "OUT"
    link(bsdf.outputs[0], out.inputs["Surface"])
    return mat


def _passes(low, high, size, samples):
    """Each pass of the fine head on the low one's texels, as rows from the bottom, four values a pixel. It is
    baked SUPER times finer and brought down, so that a slanted edge has no steps."""
    scene = bpy.data.scenes[SCENE]
    bpy.context.window.scene = scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = samples
    mat = high.data.materials[0]
    nt, surface = mat.node_tree, mat.node_tree.nodes["OUT"].inputs["Surface"]
    glow = nt.nodes.new("ShaderNodeEmission")
    target = low.data.materials[0]
    target.use_nodes = True
    node = target.node_tree.nodes.new("ShaderNodeTexImage")
    target.node_tree.nodes.active = node
    hidden = high.hide_render, high.hide_get()
    high.hide_render = False
    high.hide_set(False)
    for ob in scene.objects:
        ob.select_set(ob in (low, high))
    bpy.context.view_layer.objects.active = low
    out = {}
    try:
        for kind, source in (("normal", None), ("ao", None), ("base", "COLOUR"), ("rough", "ROUGH"), ("metal", "METAL")):
            img = bpy.data.images.new("halberd_bake_" + kind, size * SUPER, size * SUPER, alpha=True, is_data=kind != "base")
            img.generated_color = (0, 0, 0, 0)                      # a pixel no ray reached keeps no alpha
            node.image = img
            if source:
                nt.links.new(nt.nodes[source].outputs[2], glow.inputs["Color"])
                nt.links.new(glow.outputs[0], surface)
            else:
                nt.links.new(nt.nodes["IRON"].outputs[0], surface)
            bpy.ops.object.bake(type="EMIT" if source else kind.upper() if kind == "ao" else "NORMAL", use_selected_to_active=True,
                                cage_extrusion=REACH[0], max_ray_distance=REACH[1], margin=MARGIN * SUPER, normal_space="TANGENT", use_clear=False)
            px = np.empty((size * SUPER) ** 2 * 4, np.float32)
            img.pixels.foreach_get(px)
            px = px.reshape(size, SUPER, size, SUPER, 4)
            reached = px[..., 3:4].sum((1, 3))
            out[kind] = np.dstack([(px[..., :3] * px[..., 3:4]).sum((1, 3)) / np.maximum(reached, 1e-6), np.minimum(reached, 1.0)])
            bpy.data.images.remove(img)
    finally:
        nt.links.new(nt.nodes["IRON"].outputs[0], surface)
        nt.nodes.remove(glow)
        target.node_tree.nodes.remove(node)
        high.hide_render = hidden[0]
        high.hide_set(hidden[1])
    return out


def _rubbed(normal, got):
    """How far the baked normals spread apart at each pixel, softened: over 0 a ridge, under 0 a hollow. A piece's
    own border is left out, since the map knows nothing of what lies past it."""
    n = normal[..., :2] * 2 - 1
    inside = got[..., 0].copy()
    for step in (1, 2):
        for axis in (0, 1):
            inside &= np.roll(got[..., 0], step, axis) & np.roll(got[..., 0], -step, axis)
    spread = np.zeros(n.shape[:2], np.float32)
    spread[:, 1:-1] += n[:, 2:, 0] - n[:, :-2, 0]
    spread[1:-1] += n[2:, :, 1] - n[:-2, :, 1]
    spread *= inside
    for _ in range(2):
        spread = sum(np.roll(np.roll(spread, a, 0), b, 1) for a in (-1, 0, 1) for b in (-1, 0, 1)) / 9
    return spread


def _save(path, rows, colour):
    size = rows.shape[0]
    img = bpy.data.images.new("halberd_write", size, size, alpha=False, is_data=not colour)
    img.pixels.foreach_set(np.dstack([rows[..., :3], np.ones(rows.shape[:2], np.float32)]).ravel().astype(np.float32))
    img.filepath_raw, img.file_format = str(path), "PNG"
    img.save()
    bpy.data.images.remove(img)


def write(maps, spearman_maps, size, samples):
    """Bake the head and write the three maps. Returns, a pass, the share of the head's part of the map it filled."""
    scene = bpy.data.scenes[SCENE]
    low, high = scene.objects["halberd"], scene.objects["halberd_high"]
    high.data.materials[0] = forge()
    passes = _passes(low, high, size, samples)
    foot = size - M["SHAFT"][1] * size // M["SIZE"] + MARGIN * size // M["SIZE"]       # rows from the bottom that are the spearman's
    filled, flat = {}, {}
    for kind, px in passes.items():
        got = px[..., 3:4] > 0.5
        filled[kind] = round(float(got[foot:].mean()), 3)
        flat[kind] = np.where(got, px[..., :3], np.array(EMPTY[kind], np.float32))
    spread = _rubbed(flat["normal"], passes["normal"][..., 3:4] > 0.5)
    grain = np.random.default_rng(7).random(spread.shape, np.float32)
    grain = sum(np.roll(np.roll(grain, a, 0), b, 1) for a in (-2, 0, 2) for b in (-2, 0, 2)) / 9
    rubbed = (np.clip((spread - RUB[0]) / RUB[1], 0, 1) * np.clip(grain * 1.8 - 0.3, 0.35, 1))[..., None]
    hollow = np.clip((-spread - RUB[0]) / RUB[1], 0, 1)[..., None]
    shade = (0.55 + 0.45 * flat["ao"][..., :1]) * (1 - 0.4 * hollow)   # a hollow is darker than the open plate
    base = flat["base"] * shade * (1 - rubbed) + np.array(RUB[2], np.float32) * rubbed
    rough = flat["rough"][..., :1] * (1 - rubbed) + RUB[3] * rubbed
    made = {"base": base, "normal": flat["normal"], "orm": np.dstack([flat["ao"][..., 0], rough[..., 0], flat["metal"][..., 0]])}
    maps.mkdir(parents=True, exist_ok=True)
    for kind, rows in made.items():
        old = bpy.data.images.load(str(spearman_maps / f"spearman_gear_{kind}.png"))
        old.colorspace_settings.name = "sRGB" if kind == "base" else "Non-Color"
        if tuple(old.size) != (size, size):
            old.scale(size, size)
        theirs = np.empty(size * size * 4, np.float32)
        old.pixels.foreach_get(theirs)
        bpy.data.images.remove(old)
        rows = rows.astype(np.float32)
        rows[:foot] = theirs.reshape(size, size, 4)[:foot, :, :3]
        _save(maps / f"halberd_{kind}.png", rows, kind == "base")
        loaded = bpy.data.images.get(f"halberd_{kind}.png")
        if loaded:
            loaded.reload()
    return filled
