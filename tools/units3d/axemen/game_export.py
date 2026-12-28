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

HERE = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("infantry_game_export", HERE.parent / "infantry_arp/game_export.py")
inf = importlib.util.module_from_spec(spec)
spec.loader.exec_module(inf)

WAITING = ("WALL_HIT", "WALL_CHOP", "TURTLE", "KNEEL")      # clips no hook on the map plays yet
inf.UNIT = "axemen"
inf.GAME = {**inf.GAME, **{c: c for c in WAITING}}
inf.LOOPS = inf.LOOPS | {"TURTLE"}
inf.SETTLE = set(WAITING)


def install(root):
    """The axemen's files under `root`; what the infantry's install() returns."""
    return inf.install(root)


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    result = install(argv[0])
    text = json.dumps(result, indent=1, default=str)
    if len(argv) > 1:
        Path(argv[1]).write_text(text)
    print("AXEMEN_EXPORT", text)
