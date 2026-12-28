"""Install build of the axemen: the foot soldiers' export (tools/units3d/infantry_arp/game_export.py) run on
the axemen's work file with their clips (README beside this file, "The game file").

Source (git-ignored): the work file `clips.py` leaves (rig `rig`, body `Infantry_body`, the hand axe `Weapon`
and the round shield `Shield` on cc_weapon.r / .l, 30 frames a second). Its folder holds `textures/` with the
maps of `maps.py` and a copy of the infantry's `textures/body_class.npy`: the export looks for the body's
classes beside the file it is run on.
Headless, nothing saved:
  Blender -b -y SOURCE.blend --python tools/units3d/axemen/game_export.py -- ROOT [OUT.json]
Writes ROOT/assets/3D/units/axemen/: axemen.glb (armature `inf_rig`, one skinned mesh `axemen`),
axemen_axemen_atlas{,_mr,_n}.jpg and axemen_tunic_mask.png, which is the infantry's and is not installed.

What differs from the infantry's export:
- the clips: the infantry's twenty, then the four of the battle design that wait for their hooks
  (`WALL_HIT`, `WALL_CHOP`, `TURTLE`, `KNEEL`); `TURTLE` is a loop;
- the four new clips are set on the ground as the game skins them (`SETTLE`): the source preserves volume
  and the game does not, so a kneeling man exported as he is hovers.
The helpers (`CAP_KNEEL`, the `_raw`, `_retarget` and `_mocap` actions) are never shipped.
"""
import importlib.util
import json
import sys
from pathlib import Path

import bpy
import numpy as np

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "infantry_arp"))
import mail_uv  # noqa: E402  (beside the infantry's export)
spec = importlib.util.spec_from_file_location("infantry_game_export", HERE.parent / "infantry_arp/game_export.py")
inf = importlib.util.module_from_spec(spec)
spec.loader.exec_module(inf)

WAITING = ("WALL_HIT", "WALL_CHOP", "TURTLE", "KNEEL")      # clips no hook on the map plays yet
inf.UNIT = "axemen"
inf.GAME = {**inf.GAME, **{c: c for c in WAITING}}
inf.LOOPS = inf.LOOPS | {"TURTLE"}
inf.SETTLE = set(WAITING)

# The mail is drawn by the scene's material: a repeating tile of rings on the body's second map, over the atlas
# (`mail_maps.py`, `mail_uv.py` beside the infantry's export). Under it the atlas holds only the mail's own light and
# dark, without the source's speckle: its colour smoothed over MAIL_SMOOTH texels, one grey (MAIL_TINT), and brought to MAIL_LIGHT
# (sRGB) as a whole; no relief; one roughness and one share of metal.
MASK = HERE.parents[2] / "assets/3D/units/infantry/infantry_mail_mask.png"
MAIL_SMOOTH, MAIL_LIGHT, MAIL_ROUGH, MAIL_METAL = 12, 0.56, 0.44, 0.66
MAIL_TINT = (1.0, 0.985, 0.95)            # iron: a grey a little to the warm, where the sky's light turns it blue


def _mail_mask(shape):
    """The game atlas's mail mask over the body's place in it, rows bottom-up."""
    im = bpy.data.images.load(str(MASK), check_existing=True)
    im.colorspace_settings.name = "Non-Color"
    w, h = im.size
    px = np.array(im.pixels[:], np.float32).reshape(h, w, 4)[..., :1]
    x, y = (int(round(v * inf.ATLAS)) for v in inf.REGION["body"][:2])
    return px[y:y + shape[0], x:x + shape[1]]


def _plain_mail(kind, px, _mask, _cfg):
    """The infantry's `_calm_mail` for mail whose rings the material draws."""
    m = _mail_mask(px.shape)
    if kind == "albedo":
        grey = px[..., :3].mean(-1, keepdims=True)
        over = lambda a: inf.tunic_mask.box(a, MAIL_SMOOTH)
        soft = over(grey * m) / np.maximum(over(m), 1e-3)
        level = float((soft * m).sum() / m.sum())
        new = np.clip(MAIL_LIGHT + (soft - level) * 1.2, 0.25, 0.85) * np.array(MAIL_TINT, np.float32)
        px[..., :3] += m * (new - px[..., :3])
    elif kind == "n":
        px[..., :3] += m * (np.array((0.5, 0.5, 1.0), np.float32) - px[..., :3])
    else:
        px[..., 1:2] += m * (MAIL_ROUGH - px[..., 1:2])
        px[..., 2:3] += m * (MAIL_METAL / inf.GAME_METAL - px[..., 2:3])       # the export brings all metal down after this
    return px


inf._calm_mail = _plain_mail
inf.POLISH = {**inf.POLISH, "body_lift": {k: v for k, v in inf.POLISH["body_lift"].items() if k != "2"}}


def install(root):
    """The axemen's files under `root`; what the infantry's install() returns."""
    body = bpy.data.objects[inf.BODY]              # laid out on the body as it was modelled, its arms and legs straight
    side = int(inf.REGION["body"][2] * inf.ATLAS)
    laid = mail_uv.lay(body, _mail_mask((side, side))[..., 0], bpy.data.objects["rig"])
    return {**inf.install(root), "mail": laid}


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    result = install(argv[0])
    text = json.dumps(result, indent=1, default=str)
    if len(argv) > 1:
        Path(argv[1]).write_text(text)
    print("AXEMEN_EXPORT", text)
