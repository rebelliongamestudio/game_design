"""Install build of the spearman: the foot soldiers' export (tools/units3d/infantry_arp/game_export.py) run on
his source with his names, clips and atlas layout (README beside this file, "The game file").

Source (git-ignored): assets/3D/model_wip/blender_output/units/spearman/spearman_rig_06_skin.blend (rig `rig`,
body `Infantry_body`, the spear `Weapon` and the pavise `Shield` on cc_weapon.r / .l, 30 frames a second).
Headless, nothing saved:
  Blender -b -y SOURCE.blend --python tools/units3d/spearman/game_export.py -- ROOT [OUT.json]
Writes ROOT/assets/3D/units/spearman/: spearman.glb (armature `inf_rig`, one skinned mesh `spearman`),
spearman_spearman_atlas{,_mr,_n}.jpg and spearman_tunic_mask.png.

What differs from the infantry's export:
- the clips: ROAD is the game's MARCH and IDLE its GARRISON; WALK, the advance with the spear levelled, keeps
  its name. Both walks get the contact lock (ROAD with stances of its own, measured on the source);
- the gear's one map is laid into the atlas in pieces, the pavise's two faces at the size they were painted;
- the realm's mask is the body's and the gear's masks laid where their maps are, and the pavise's paint is
  brought to the wool's level, since one tint material has one luminance;
- no thumb fold and no shield tone: his grips are solved in the source, and the pavise is paint, not bare wood.
The captures (`CAP_*`) and the grips (`GRIP_*`) are never shipped.
"""
import importlib.util
import json
import sys
from pathlib import Path

import bpy
import numpy as np

HERE = Path(__file__).resolve().parent


def _load(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


inf = _load("infantry_game_export", HERE.parent / "infantry_arp/game_export.py")
M = _load("spearman_gear", HERE / "gear.py").M      # the gear map's rectangles (gear_maps.py)

FPS = 30
inf.UNIT = "spearman"
inf.BODY_CLASSES = False
# What the game plays now, in the infantry's order; then the clips of the battle design that wait for their
# hooks (README, "The game file").
PLAYED = {"ROAD": "MARCH", "IDLE": "GARRISON", "STANDBY": "STANDBY", "DEFEND": "DEFEND", "ATTACK": "ATTACK",
          "ATTACK_2": "ATTACK_2", "BLOCK": "BLOCK", "BLOCK_2": "BLOCK_2", "HIT": "HIT", "HIT_2": "HIT_2",
          "DEATH": "DEATH", "DEATH_2": "DEATH_2", "CHEER": "CHEER"}
WAITING = ("WALK", "WALL_HIT", "TURTLE", "CROUCH_IN", "BRACE", "BRACE_L", "BRACE_R", "CROUCH_OUT", "KNEEL")
inf.GAME = {**PLAYED, **{c: c for c in WAITING}}
inf.LOOPS = {"ROAD", "IDLE", "STANDBY", "DEFEND", "WALK", "TURTLE", "BRACE", "BRACE_L", "BRACE_R"}
inf.IN_PLACE = set()                     # the thrusts drive the pelvis over standing feet and come back
inf.GEAR = {"spear": "Weapon", "pavise": "Shield"}
inf.SOCKET = {"spear": "cc_weapon.r", "pavise": "cc_weapon.l"}
inf.POLISH = {**inf.POLISH, "thumb_tip": None}
inf._blade_leg_gap = lambda src, poses: None     # no blade at the knee: the spear is carried upright
# The source skins with preserved volume, the game blends linearly: every clip but the two walks (their
# contact lock sets the soles) and the two falls (the dropped gear lies on the ground) is set on the ground
# by the game's skin.
inf.SETTLE = set(inf.GAME) - {"ROAD", "WALK", "DEATH", "DEATH_2"}
# ROAD is the general upright walk, 35 intervals. Measured on the source (the lowest point of each foot and
# how fast its deepest points travel back): the left sole comes down on key 11 and leaves on key 29, where the
# right comes down, and the right leaves on key 11. A foot that leaves is still on its toe for that key, drawn
# forward over the ground, so it is swing from there: one sole is planted on every key and none on two.
# WALK is the pack's walk, the infantry's MARCH, so it keeps that clip's stances but for two keys read on this
# body: the right sole already travels back with the ground on key 29, 8 mm over it, so its stance starts
# there; the left sole is down on key 6 and still drawn forward, so that key is its approach.
inf.ARM_LOCK = {**inf.ARM_LOCK, "spearman": {"WALK": {
    "approach_frames": 1, "skin_ground": True, "stance": {".l": inf.LOCK["WALK"]["stance"][".l"], ".r": (0.875, 0.35)}}}}
inf.LOCK = {**inf.LOCK, "ROAD": {**inf.LOCK["WALK"], "skin_ground": True, "stance": {".l": (11 / 35, 29 / 35), ".r": (29 / 35, 11 / 35)}}}


def _rect(x, y, w, h, size):
    """A rectangle in pixels, rows top-down, as (u, v, du, dv) with v up."""
    return (x / size, 1 - (y + h) / size, w / size, h / size)


# The atlas: the body in the lower-left 3/4, as every foot soldier's. The gear's map is 1024 with both faces of
# the pavise side by side, each 444 x 944; shrunk whole into the right-hand strip a face would lose half its
# texels, and the pavise's face is the largest plain surface of the figure and carries the realm's colour. So
# the map is cut between its rectangles and laid out in pieces: the two faces one above the other in the
# strip, texel for texel; the spearhead beside them at half size; the row of small rectangles (shaft, leather,
# iron, oak) over the body. Each piece keeps the gutter round its rectangle.
_S = M["SIZE"]
_CUT_X = (M["FRONT"][0] + M["PANEL_W"] + M["BACK"][0]) // 2
_CUT_Y = (M["FRONT"][1] + M["PANEL_H"] + M["SHAFT"][1]) // 2
_HEAD_X = 2 * _CUT_X                      # the back face's piece is as wide as the front's
_BODY = int(0.75 * inf.ATLAS)
GEAR_TILES = [
    (_rect(0, 0, _CUT_X, _CUT_Y, _S), _rect(_BODY, 0, _CUT_X, _CUT_Y, inf.ATLAS)),                 # the front
    (_rect(_CUT_X, 0, _CUT_X, _CUT_Y, _S), _rect(_BODY, _CUT_Y, _CUT_X, _CUT_Y, inf.ATLAS)),       # the back
    (_rect(_HEAD_X, 0, _S - _HEAD_X, _CUT_Y, _S),
     _rect(_BODY + _CUT_X, 0, (_S - _HEAD_X) // 2, _CUT_Y // 2, inf.ATLAS)),                      # the spearhead
    (_rect(0, _CUT_Y, _S, _S - _CUT_Y, _S), _rect(0, 0, _S, _S - _CUT_Y, inf.ATLAS)),              # the small ones
]
assert M["BACK"][0] + M["PANEL_W"] <= _HEAD_X <= M["HEAD"][0] and _BODY + _CUT_X + (_S - _HEAD_X) // 2 <= inf.ATLAS
inf.REGION = {"body": (0.0, 0.0, 0.75, 0.75), "spear": GEAR_TILES, "pavise": GEAR_TILES}
# The realm's masks, beside the source maps (man_maps.py, gear_maps.py): white where the realm's colour goes.
MASKS = {"body": "body_tint.png", "spear": "spearman_gear_tint.png", "pavise": "spearman_gear_tint.png"}
LEVEL = {}                               # the paint's share of its own luminance, set by install()


def _map(name):
    """A picture beside the source, as Blender holds it (rows bottom-up, 0..1)."""
    return bpy.data.images.load(str(Path(bpy.data.filepath).parent / name), check_existing=True)


def _atlas_of(pictures):
    """One channel of the atlas with each part's picture laid where the part's map is."""
    atlas = np.zeros((inf.ATLAS, inf.ATLAS, 4), np.float32)
    for part, name in pictures.items():
        inf._paste(atlas, _map(name), part)
    return atlas


def _paint_level(px, mask, k):
    """The texels of `px` (sRGB, 0..1) under `mask` drawn `k` times as light, in linear light."""
    lin = inf.tunic_mask.linear(px[..., :3])
    px[..., :3] = inf.tunic_mask.srgb(lin * (1 + mask[..., None] * (k - 1)))


_paste = inf._paste


def _levelled_paste(atlas, img, part):
    """The shared paste; the gear's colour map then gets the pavise's paint at the wool's level."""
    rects = _paste(atlas, img, part)
    if LEVEL and part in inf.GEAR and Path(img.filepath).stem.endswith("_base"):
        for x, y, w, h in rects:
            _paint_level(atlas[y:y + h, x:x + w], LEVEL["mask"][y:y + h, x:x + w], LEVEL["k"])
    return rects


inf._paste = _levelled_paste


def install(root):
    scn = bpy.context.scene
    assert scn.render.fps == FPS and scn.render.fps_base == 1.0, "the clips are made at 30 frames a second"
    lum = inf.tunic_mask.mean_luminance
    mask = _atlas_of(MASKS)[..., 0]
    colour = _atlas_of({"body": "body_base.png", "spear": "spearman_gear_base.png"})[..., :3]
    body = np.zeros_like(mask, bool)
    body[:_BODY, :_BODY] = True              # rows bottom-up: the body's 3/4 is the first rows
    wool, paint = lum(colour, mask * body), lum(colour, mask * ~body)
    LEVEL.update(mask=mask * ~body, k=wool / paint)
    info = inf.install(root)
    out = Path(root) / "assets/3D/units" / inf.UNIT
    (out / (inf.UNIT + "_tunic_mask.png")).write_bytes(inf.tunic_mask.png_gray(mask))
    written = bpy.data.images.load(info["files"]["albedo"], check_existing=False)
    px = inf._pixels(written, inf.ATLAS, inf.ATLAS)[..., :3]
    info["tunic_mask"] = {"coverage": round(float((mask > 0.5).mean()), 4), "wool_luminance": round(wool, 4),
                          "paint_luminance": round(paint, 4), "paint_level": round(wool / paint, 4),
                          "tunic_luminance": round(lum(px, mask), 3),
                          "coat": round(lum(px, mask * body), 4), "pavise": round(lum(px, mask * ~body), 4)}
    return info


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    result = install(argv[0])
    text = json.dumps(result, indent=1, default=str)
    if len(argv) > 1:
        Path(argv[1]).write_text(text)
    print("SPEARMAN_EXPORT", text)
