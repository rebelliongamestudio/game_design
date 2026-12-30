"""The WAR ROOM's take-apart cavalryman, `cavalry_parts.glb`: the installed man cut into the pieces his kit names.

  /Applications/Blender.app/Contents/MacOS/Blender -b -y SOURCE.blend \\
    --python tools/units3d/cavalry_arp/parts_export.py -- ROOT

One static object for each row of `data/screens/war_room/war_equipment.csv`, named by its `part`, posed as the game's rest
mesh but with the visor down, on the game's own atlas at half size; the face behind the visor is left out, or it would
hang in the air as the helmet flies off. The mesh is game_export.py's, so the two never differ."""
import importlib.util
import math
import sys
import tempfile
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix

HERE = Path(__file__).resolve().parent
PARTS = ("cuirass", "helmet", "horse", "lance", "shield")
OF = {"horse_low": "horse", "shield_low": "shield"}     # which part a copied source object is; the lance has its own maker
HEAD = ("helmet", "visor")                              # the man's own pieces that lift off with his helmet
ATLAS = (2048, 1024)
CUT = "kit_part"
NOWHERE = -1


def _game():
    spec = importlib.util.spec_from_file_location("cavalry_game_export", HERE / "game_export.py")
    ge = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(ge)
    return ge


def _mark(ob, of):
    """Every face of `ob` says which part it is; `of` is that, or a list, one a face."""
    at = ob.data.attributes.new(CUT, "INT", "FACE")
    n = len(ob.data.polygons)
    at.data.foreach_set("value", of if isinstance(of, list) else [PARTS.index(of)] * n)
    return ob


def _visor_down(ge):
    """The rest clip's visor as the guard has it (in memory: the source is not saved)."""
    def curves(name):
        act = bpy.data.actions[name]
        return {(c.data_path, c.array_index): c for layer in act.layers for strip in layer.strips
                for bag in strip.channelbags for c in bag.fcurves if '"cc_visor"' in c.data_path}
    guard = curves("DEFEND")
    for key, curve in curves(ge.REST[0]).items():
        for k in curve.keyframe_points:
            k.co.y = k.handle_left.y = k.handle_right.y = guard[key].evaluate(1)
        curve.update()


def install(root):
    ge = _game()
    bpy.context.window.scene = bpy.data.scenes[ge.SCENE]
    order, par, src = ge._bones()
    _visor_down(ge)
    ge.use(ge.REST[0]); ge._frame(ge.REST[1])
    spear = _mark(ge._decimate_spear(ge._dk(), {}), "lance")
    ge.use(ge.REST[0]); ge._frame(ge.REST[1]); bpy.context.view_layer.update()
    rig = ge._skeleton(order, par, ge._pose(order, src), src)
    copy = ge._copy

    def marked(name, new):
        ob = copy(name, new)
        if new != "knight_low":
            return _mark(ob, OF.get(new, "cuirass"))
        piece = [0] * len(ob.data.polygons)
        ob.data.attributes["part"].data.foreach_get("value", piece)
        return _mark(ob, [NOWHERE if MAN[i] == "head" else PARTS.index("helmet" if MAN[i] in HEAD else "cuirass") for i in piece])
    ge._copy = marked
    body, mat = ge._mesh(rig, spear)
    with tempfile.TemporaryDirectory() as tmp:
        ge._atlases(mat, Path(tmp))
        for node in mat.node_tree.nodes:
            if node.type == "TEX_IMAGE" and node.image is not None and tuple(node.image.size) != ATLAS:
                node.image.scale(*ATLAS)
        body.parent = None
        body.modifiers.clear()
        body.vertex_groups.clear()
        body.data.transform(Matrix.Rotation(math.pi, 4, "Z"))   # Blender -Y -> glTF +Z; the game's figures face -Z
        out = _cut(body)
        for o in bpy.context.selected_objects:
            o.select_set(False)
        for o in out:
            o.select_set(True)
        bpy.context.view_layer.objects.active = out[0]
        bpy.ops.export_scene.gltf(filepath=str(Path(root) / "assets/3D/units/cavalry/cavalry_parts.glb"), export_format="GLB",
                                  use_selection=True, use_active_scene=True, export_yup=True, export_animations=False,
                                  export_skins=False, export_attributes=False, export_image_format="JPEG", export_jpeg_quality=88)
    return {o.name: len(o.data.polygons) for o in out}


def _cut(body):
    """`body` as one object a part."""
    out = []
    for i, part in enumerate(PARTS):
        ob = body.copy()
        ob.data = body.data.copy()
        old = bpy.data.objects.get(part)
        if old is not None:
            old.name = part + "_source"
        ob.name = part
        ob.data.name = "cavalry_part_" + part
        bpy.context.scene.collection.objects.link(ob)
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        layer = bm.faces.layers.int[CUT]
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f[layer] != i], context="FACES")
        bm.to_mesh(ob.data)
        bm.free()
        assert len(ob.data.polygons) > 0, part
        out.append(ob)
    return out


# the values of the face attribute `part` on the source's Knight_body, in order (the work folder's r3_rig.py)
MAN = ("helmet", "visor", "head", "cape", "coat", "belt", "fauld", "arm_r", "arm_l", "paul_r", "paul_l", "vamb_r", "vamb_l",
       "hand_r", "hand_l", "leg_r", "leg_l", "greave_r", "greave_l", "knee_r", "knee_l", "shoe_r", "shoe_l", "skirt_fr",
       "skirt_l", "skirt_bl", "skirt_br", "skirt_rb", "skirt_rf", "hem")

if __name__ == "__main__":
    print("CAVALRY_PARTS", install(sys.argv[sys.argv.index("--") + 1]))
