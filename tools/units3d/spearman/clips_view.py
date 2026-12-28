"""Pictures of the spearman's clips, to judge them by: single frames, strips of frames and the frames of a film.

In the open Blender, on the clips' source (`README.md` beside this file): `exec()` this file, then
`strip(folder, name, clip, frames, views)` writes one PNG, a row of frames a view, and `film(folder, name, clip)`
writes every frame as `<name>_NNN.png`, its views side by side, for `ffmpeg` to join; `reel(folder, name, cuts)` does
the same for several clips one after another, the camera still. Workbench, an orthographic
camera `clip_cam` that follows the pelvis, the body's own colour map, a ground plane `clip_ground` with a 0.5 m
checker so that a sliding foot shows. Nothing is saved in the file but that camera and that plane.

Workbench lights every surface alike, so it shows motion and no material. Set `REAL` to judge materials: EEVEE,
the materials' own maps, the scene's own world and lights.
"""
import math
import os

import bpy
import numpy as np
from mathutils import Vector

VIEWS = {"front": (0, -1, 0.12), "side": (-1, 0, 0.12), "left": (1, 0, 0.12), "back": (0, 1, 0.12), "top": (0, -0.01, 1),
         "q": (-0.65, -1, 0.35), "ql": (0.65, -1, 0.35), "play": (-0.35, -1, 0.9)}
REAL = False        # pictures with the materials' own maps under the scene's light, and not Workbench
REAL_SAMPLES = 16


def use(clip):
    rig, act = bpy.data.objects["rig"], bpy.data.actions[clip]
    rig.animation_data_create()
    rig.animation_data.action = act
    rig.animation_data.action_slot = act.slots[0]
    return act


def _camera():
    sc = bpy.context.scene
    cam = bpy.data.objects.get("clip_cam")
    if cam is None:
        cam = bpy.data.objects.new("clip_cam", bpy.data.cameras.new("clip_cam"))
        sc.collection.objects.link(cam)
    cam.data.type, cam.data.clip_end = "ORTHO", 200
    sc.camera = cam
    return cam


def ground(show=True):
    """A 12 m plane just under the soles, checked every half metre."""
    ob = bpy.data.objects.get("clip_ground")
    if ob is None:
        me = bpy.data.meshes.new("clip_ground")
        n = 24
        verts = [(-6 + 0.5 * i, -6 + 0.5 * j, -0.002) for j in range(n + 1) for i in range(n + 1)]
        faces = [(j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i)
                 for j in range(n) for i in range(n)]
        me.from_pydata(verts, [], faces)
        for k, g in enumerate((0.24, 0.33)):       # Workbench draws a material without a texture in its viewport colour
            mat = bpy.data.materials.new("clip_ground_%d" % k)
            mat.diffuse_color = (g, g * 0.97, g * 0.9, 1)
            for node in mat.node_tree.nodes if mat.node_tree else ():      # and EEVEE in its shader's
                if node.type == "BSDF_PRINCIPLED":
                    node.inputs["Base Color"].default_value = mat.diffuse_color
            me.materials.append(mat)
        for k, p in enumerate(me.polygons):
            p.material_index = (k // n + k % n) % 2
        ob = bpy.data.objects.new("clip_ground", me)
        bpy.context.scene.collection.objects.link(ob)
        ob.hide_select = True
    ob.hide_render = ob.hide_viewport = not show
    return ob


def shot(path, view="front", centre=(0, 0, 1.0), scale=3.0, size=(480, 640), solid=False):
    """One picture of the pose shown. `scale`: metres across the picture's wider side."""
    sc = bpy.context.scene
    cam = _camera()
    v = Vector(VIEWS.get(view, view)).normalized()
    c = Vector(centre)
    cam.location = c + v * 30
    cam.rotation_euler = (c - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.ortho_scale = scale
    if REAL:
        sc.render.engine = "BLENDER_EEVEE"
        sc.eevee.taa_render_samples = REAL_SAMPLES
    else:
        sc.render.engine = "BLENDER_WORKBENCH"
        sh = sc.display.shading
        sh.light, sh.color_type = "STUDIO", ("MATERIAL" if solid else "TEXTURE")
        sh.show_cavity, sh.show_shadows, sh.show_xray = True, False, False
    sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = size[0], size[1], 100
    sc.render.film_transparent = False
    sc.render.image_settings.file_format = "PNG"
    hidden = [o for o in bpy.data.objects if (o.name.startswith("cs_") or o.type in ("EMPTY", "ARMATURE")) and not o.hide_render]
    for o in hidden:
        o.hide_render = True
    os.makedirs(os.path.dirname(path), exist_ok=True)
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    for o in hidden:
        o.hide_render = False
    return path


def _join(rows, out, labels):
    """Rows of equal pictures into one PNG, a label at each row's left."""
    tiles = [[bpy.data.images.load(p, check_existing=False) for p in row] for row in rows]
    w, h = tiles[0][0].size
    cols = max(len(r) for r in tiles)
    sheet = np.full((h * len(tiles), w * cols, 4), (0.16, 0.16, 0.16, 1), np.float32)
    for j, row in enumerate(tiles):
        for i, img in enumerate(row):
            px = np.empty(w * h * 4, np.float32)
            img.pixels.foreach_get(px)
            y0 = (len(tiles) - 1 - j) * h
            sheet[y0:y0 + h, i * w:(i + 1) * w] = px.reshape(h, w, 4)
            bpy.data.images.remove(img)
    img = bpy.data.images.new("clip_sheet", w * cols, h * len(tiles))
    img.pixels.foreach_set(sheet.ravel())
    img.filepath_raw, img.file_format = out, "PNG"
    img.save()
    bpy.data.images.remove(img)
    return out


def strip(folder, name, clip, frames=8, views=("front", "side"), scale=3.0, size=(360, 520), height=1.0, tmp=None, follow=True):
    """`frames`: how many, spread over the clip, or the frame numbers themselves. Writes `<folder>/<name>.png`."""
    rig, sc = bpy.data.objects["rig"], bpy.context.scene
    act = use(clip)
    f0, f1 = map(int, act.frame_range)
    if isinstance(frames, int):
        frames = [round(f0 + (f1 - f0) * i / max(1, frames - 1)) for i in range(frames)]
    tmp = tmp or bpy.app.tempdir
    ground()
    rows = []
    for v in views:
        row = []
        for f in frames:
            sc.frame_set(f)
            at = rig.matrix_world @ rig.pose.bones["root.x"].head if follow else Vector((0, 0, 0))
            row.append(shot(os.path.join(tmp, "%s_%s_%03d.png" % (clip, v if isinstance(v, str) else "v", f)), v,
                            (at.x, at.y, height), scale, size))
        rows.append(row)
    return _join(rows, os.path.join(folder, name + ".png"), views), frames


def film(folder, name, clip, views=("front", "side", "q"), scale=3.2, size=(360, 480), height=1.25, follow=True):
    """Every frame of the clip but a loop's repeated last one, as `<folder>/<name>_NNN.png`; returns how many."""
    rig, sc = bpy.data.objects["rig"], bpy.context.scene
    act = use(clip)
    f0, f1 = map(int, act.frame_range)
    ground()
    for f in range(f0, f1):
        sc.frame_set(f)
        at = rig.matrix_world @ rig.pose.bones["root.x"].head if follow else Vector((0, 0, 0))
        row = [shot(os.path.join(folder, "_%s_%d.png" % (name, i)), v, (at.x, at.y, height), scale, size) for i, v in enumerate(views)]
        _join([row], os.path.join(folder, "%s_%03d.png" % (name, f - f0)), views)
        for p in row:
            os.remove(p)
    return f1 - f0


def reel(folder, name, cuts, views=("front", "side", "q"), scale=3.2, size=(360, 480), height=1.0):
    """Clips one after another as they would follow in the game, the camera still: `cuts` are (clip, first frame,
    last frame). Writes `<folder>/<name>_NNN.png`; returns how many."""
    sc, n = bpy.context.scene, 0
    ground()
    for clip, first, last in cuts:
        use(clip)
        for f in range(first, last + 1):
            sc.frame_set(f)
            row = [shot(os.path.join(folder, "_%s_%d.png" % (name, i)), v, (0, 0, height), scale, size) for i, v in enumerate(views)]
            _join([row], os.path.join(folder, "%s_%03d.png" % (name, n)), views)
            for p in row:
                os.remove(p)
            n += 1
    return n
