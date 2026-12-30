"""The halberdier's game file: the spearman's export (`../spearman/game_export.py`) run on the halberdier's source,
with his name and his weapon (README beside this file, "The game file").

Source (git-ignored): assets/3D/model_wip/blender_output/units/halberdier/halberdier_rig_03_falls.blend, the
spearman's last rig stage with the halberd on `Weapon` and the blade's turn keyed (`clips.py`). The body's and the
pavise's pictures lie beside the spearman's source (`_sources()`).
Works on copies; nothing is saved. With the source open: exec() this file with `__file__` set, then install(ROOT); or
  Blender -b -y SOURCE.blend --python tools/units3d/halberdier/game_export.py -- ROOT [OUT.json]
Writes ROOT/assets/3D/units/halberdier/: halberdier.glb (armature `inf_rig`, one skinned mesh `halberdier`),
halberdier_halberdier_atlas{,_mr,_n}.jpg and halberdier_tunic_mask.png.

The clips, their names in the game, the walks' contact lock, the pavise's face and the realm's colour are the
spearman's, as the body and the pavise are. What differs is the atlas: the halberd's head has a map of its own, laid
in two pieces over the body (`_head_tiles()`).
"""
import importlib.util
import json
import sys
from pathlib import Path

import bpy

HERE = Path(__file__).resolve().parent


def _load(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


man = _load("spearman_game_export", HERE.parent / "spearman/game_export.py")
inf = man.inf
inf.UNIT = "halberdier"
inf.GEAR = {"halberd": "Weapon", "pavise": "Shield"}
inf.SOCKET = {"halberd": "cc_weapon.r", "pavise": "cc_weapon.l"}
inf.ARM_LOCK = {**inf.ARM_LOCK, "halberdier": inf.ARM_LOCK["spearman"]}              # the same steps
man.MASKS = {part: name for part, name in man.MASKS.items() if part != "spear"}    # nothing of the halberd is dyed

SCALE = (3, 4)                           # the head's map in the atlas: this share of its own size
SMALL = man.GEAR_TILES[-1]               # the shaft's and the shoe's row, the same picture in both maps
TOP = round((1 - SMALL[1][1]) * inf.ATLAS)           # pixels from the atlas' top to that row's foot


def _head_tiles(me):
    """The head's part of the halberd's map as two tiles, side by side between the small parts' row and the body.
    The map's pieces stand in rows (`gear.py`, `_unwrap()`), too tall together for that room, so the map is cut in
    the gap under its first row."""
    size, foot = man.M["SIZE"], man._CUT_Y
    uv = me.uv_layers.active.data
    spans = sorted((min(1 - uv[i].uv.y for i in p.loop_indices) * size, max(1 - uv[i].uv.y for i in p.loop_indices) * size) for p in me.polygons)
    end = spans[0][1]
    for top, low in spans:
        if top > end + 4:                # a gap that holds a multiple of SCALE's divisor, so the cut falls on a pixel
            break
        end = max(end, low)
    a, b = SCALE
    cut = (int(end) // b + 1) * b
    wide = size * a // b
    tiles = []
    for i, (y, h) in enumerate(((0, cut), (cut, foot - cut))):
        room = inf.ATLAS - man._BODY - TOP
        assert h * a % b == 0 and h * a // b <= room and end < cut < top and wide * 2 <= man._BODY, (y, h, end, cut, top)
        tiles.append((man._rect(0, y, size, h, size), man._rect(i * wide, TOP, wide, h * a // b, inf.ATLAS)))
    return tiles


def _sources():
    """The folder of the body's and the pavise's pictures, read from the pavise's own."""
    image = next(i for i in bpy.data.images if Path(i.filepath).name == "spearman_gear_base.png")
    return Path(bpy.path.abspath(image.filepath)).parent


def install(root):
    folder = _sources()
    man._map = lambda name: bpy.data.images.load(str(folder / name), check_existing=True)
    inf.REGION = {"body": inf.REGION["body"], "pavise": man.GEAR_TILES,
                  "halberd": [SMALL] + _head_tiles(bpy.data.objects[inf.GEAR["halberd"]].data)}
    return man.install(root)


if __name__ == "__main__" and "--" in sys.argv:
    argv = sys.argv[sys.argv.index("--") + 1:]
    text = json.dumps(install(argv[0]), indent=1, default=str)
    if len(argv) > 1:
        Path(argv[1]).write_text(text)
    print("HALBERDIER_EXPORT", text)
