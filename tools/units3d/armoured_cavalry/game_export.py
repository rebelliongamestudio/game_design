"""The armoured cavalryman as a game figure: assets/3D/units/armoured_cavalry/, by the cavalry's own exporter (../cavalry_arp/game_export.py),
which makes the skeleton, the clips and the locked canter. Here are his parts and their maps alone. Headless, nothing saved:

  Blender -b -y armoured_cavalry_03_gothic_body.blend --python tools/units3d/armoured_cavalry/game_export.py -- ROOT [OUT.json]
"""
import importlib.util
import json
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix

HERE = Path(__file__).resolve().parent
_spec = importlib.util.spec_from_file_location("cavalry_export", HERE.parent / "cavalry_arp/game_export.py")
G = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(G)
G.NAME, G.RIDER, G.SPEAR = "armoured_cavalry", "knight_rig", "Lance"
KNIGHT, SKIRT, KITE, LANCE = "Knight", "Skirt", "Kite", "Lance"
# the cavalry's atlas: the kite in its shield's place, the skirt in the kit's
G.REGION = {"knight": (0.0, 0.0, 0.5, 1.0), "horse": (0.5, 0.25, 0.375, 0.75), "spear": (0.875, 0.75, 0.125, 0.25),
            "shield": (0.5, 0.0, 0.125, 0.25), "skirt": (0.625, 0.0, 0.125, 0.25)}
DYE_LIGHT = 0.041       # the trapper's linear luminance: every dyed cloth and the kite's paint is brought to it, as the map's dye takes one light for a figure
CLOTH_RED = (0.46, 0.13, 0.13)      # the skirt's dye, the trapper's hue


def _lin(c):
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def _srgb(c):
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * np.maximum(c, 0) ** (1 / 2.4) - 0.055)


def _light(rgb):
    return _lin(rgb) @ np.array([0.2126, 0.7152, 0.0722])


def _dye(rgb, mask):
    """rgb with what `mask` (0..1) covers brought to DYE_LIGHT in the mean."""
    k = DYE_LIGHT / float((_light(rgb) * mask).sum() / mask.sum())
    return np.clip(_srgb(_lin(rgb) * (1 + (k - 1) * mask)[..., None]), 0, 1)


def _file(image, w, h):
    return G._pixels(image, w, h)


def _mesh(rig, lance):
    knight, skirt, horse, kite = (G._copy(n, n + "_low") for n in (KNIGHT, SKIRT, G.HORSE, KITE))
    knight.data.uv_layers["atlas"].name = "UVMap"
    knight.data.uv_layers["mail"].name = "Mail"
    knight.data.uv_layers.active = knight.data.uv_layers["UVMap"]
    thick = skirt.modifiers["thick"]
    settings = thick.thickness, thick.offset
    skirt.modifiers.remove(thick)
    G._posed(knight, G.KNIGHT_RENAME, "")
    G._posed(skirt, G.KNIGHT_RENAME, "")
    G._posed(horse, G.HORSE_RENAME, "h_")
    m = skirt.modifiers.new("thick", "SOLIDIFY")
    m.thickness, m.offset = settings
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = skirt
    skirt.select_set(True)
    bpy.ops.object.modifier_apply(modifier="thick")
    for ob, source, socket in ((lance, LANCE, "cc_weapon.r"), (kite, KITE, "cc_shield")):
        ob.parent = None
        ob.data.transform(bpy.data.objects[source].matrix_world)
        ob.matrix_world = Matrix.Identity(4)
        ob.vertex_groups.clear()
        ob.vertex_groups.new(name=socket).add(range(len(ob.data.vertices)), 1.0, "REPLACE")
    parts = ((knight, "knight"), (horse, "horse"), (lance, "spear"), (kite, "shield"), (skirt, "skirt"))
    for ob, part in parts:
        G._region_uv(ob, part)
        ob.data.calc_loop_triangles()
        print("PART", part, len(ob.data.loop_triangles))
    bpy.ops.object.select_all(action="DESELECT")
    for ob, _ in parts:
        ob.select_set(True)
    bpy.context.view_layer.objects.active = knight
    bpy.ops.object.join()
    knight.name = knight.data.name = G.NAME
    unknown = [g.name for g in knight.vertex_groups if g.name not in rig.data.bones]
    assert not unknown, unknown
    mat = bpy.data.materials.new(G.NAME + "_atlas")
    mat.use_backface_culling = True
    knight.data.materials.clear()
    knight.data.materials.append(mat)
    for p in knight.data.polygons:
        p.material_index = 0
    knight.modifiers.clear()
    knight.modifiers.new("Skin", "ARMATURE").object = rig
    knight.parent = rig
    knight.matrix_parent_inverse.identity()
    return knight, mat


def _knight_maps(size):
    d = Path(bpy.path.abspath(next(n.image.filepath for n in bpy.data.objects[KNIGHT].data.materials[0].node_tree.nodes
                                   if n.type == "TEX_IMAGE" and "gothic_soldier_base" in n.image.filepath))).parent
    out = {}
    for k in ("base", "mr", "n", "cloth_mask", "mail_mask"):
        im = bpy.data.images.load(str(d / ("gothic_soldier_%s.png" % k)))
        out[k] = _file(im, size, size)
    return out


def _atlases(mat, out_dir):
    W, H = G.ATLAS
    knight = _knight_maps(int(G.REGION["knight"][2] * W))
    horse, kite, skirt = (G._maps(n) for n in (G.HORSE, KITE, SKIRT))
    atlas = {k: np.zeros((H, W, 4), np.float32) for k in ("albedo", "mr", "n", "mail")}
    for a in atlas.values():
        a[..., 3] = 1
    atlas["n"][..., :3] = (0.5, 0.5, 1.0)

    def box(part):
        u0, v0, du, dv = G.REGION[part]
        x, y, w, h = (int(round(q)) for q in (u0 * W, v0 * H, du * W, dv * H))
        return slice(y, y + h), slice(x, x + w), w, h
    for part, maps in (("horse", horse), ("shield", kite), ("skirt", skirt)):
        ys, xs, w, h = box(part)
        for kind in ("albedo", "mr", "n"):
            if maps[kind] is not None:
                atlas[kind][ys, xs] = _file(maps[kind], w, h)
            elif kind == "mr":
                atlas[kind][ys, xs, :3] = (0.0, maps["const_rough"], maps["const_metal"])
    ys, xs, w, h = box("spear")
    for kind in ("albedo", "mr", "n"):
        atlas[kind][ys, xs] = G.BAKED["spear"][kind]
    atlas["mr"][..., 2] *= G.GAME_METAL
    ys, xs, w, h = box("knight")             # his maps are a game figure's already, metal and all
    atlas["albedo"][ys, xs, :3] = _dye(knight["base"][..., :3], knight["cloth_mask"][..., 0])
    atlas["mr"][ys, xs] = knight["mr"]
    atlas["n"][ys, xs] = knight["n"]
    atlas["mail"][ys, xs] = knight["mail_mask"]
    ys, xs, w, h = box("skirt")
    wool = atlas["albedo"][ys, xs, :3]
    gold = np.clip((wool[..., 1] / np.maximum(wool[..., 0], 1e-3) - 0.5) / 0.15, 0, 1)[..., None]      # its braid keeps its colour
    grain = (wool.mean(-1) / wool.mean(-1)[gold[..., 0] < 0.1].mean())[..., None]
    wool[:] = wool * gold + _dye(np.clip(np.array(CLOTH_RED) * grain, 0, 1), np.ones(grain.shape[:2])) * (1 - gold)
    ys, xs, w, h = box("shield")
    face = atlas["albedo"][ys, xs, :3]
    paint = np.clip((face[..., 0] - face[..., 1]) / np.maximum(face[..., 0], 0.02) * 5 - 2, 0, 1)
    red = (face[..., 0] - face[..., 1]) / np.maximum(face[..., 0], 0.02)     # where the paint is worn thin the wood shows, not pink:
    worn = (np.clip((red - 0.2) / 0.1, 0, 1) * np.clip(1 - paint * 2, 0, 1))[..., None]      # the realm's dye lies on whole paint only
    face[:] = face * (1 - worn) + face[..., :1] * np.array([0.92, 0.76, 0.58], np.float32) * worn
    face[:] = _dye(face, paint)
    print("DYE paint", float(paint.mean()), "cloth", float(knight["cloth_mask"][..., 0].mean()))
    files, paths = {}, {}
    for kind, a in atlas.items():
        suffix = {"albedo": "_atlas", "mr": "_atlas_mr", "n": "_atlas_n", "mail": "_mail_mask"}[kind]
        im = bpy.data.images.new(G.NAME + suffix, W, H, alpha=False)
        if kind != "albedo":
            im.colorspace_settings.name = "Non-Color"
        im.pixels.foreach_set(a.ravel())
        if kind == "mail":
            im.filepath_raw = str(Path(out_dir) / (G.NAME + suffix + ".png"))
            im.file_format = "PNG"
            im.save()
            continue
        im.file_format = "JPEG"
        path = str(Path(out_dir) / ("%s_%s%s.jpg" % (G.NAME, G.NAME, suffix)))
        im.filepath_raw = path
        im.save(filepath=path, quality=92)
        im.pack()
        im.filepath_raw = G.NAME + suffix + ".jpg"
        files[kind], paths[kind] = im, path
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")

    def tex(kind):
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = files[kind]
        return t.outputs["Color"]
    nt.links.new(tex("albedo"), bsdf.inputs["Base Color"])
    sep, nm = nt.nodes.new("ShaderNodeSeparateColor"), nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(tex("mr"), sep.inputs["Color"])
    nt.links.new(sep.outputs["Green"], bsdf.inputs["Roughness"])
    nt.links.new(sep.outputs["Blue"], bsdf.inputs["Metallic"])
    nt.links.new(tex("n"), nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    return paths


G._mesh, G._atlases, G._crest = _mesh, _atlases, lambda rig, mat: None

if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:]
    text = json.dumps(G.install(argv[0]), indent=1, default=str)
    if len(argv) > 1:
        Path(argv[1]).write_text(text)
    print("ARMOURED_EXPORT", text[:400])
