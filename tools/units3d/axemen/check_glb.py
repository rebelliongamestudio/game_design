"""Round trip of the axemen's written file: the spearman's check (tools/units3d/spearman/check_glb.py) with the
axemen's clips.

  Blender -b --factory-startup --python tools/units3d/axemen/check_glb.py -- GLB [EXPORT.json]

Prints one JSON line after AXEMEN_GLB; `problems` is empty for a file that may be installed. The check of a
painted face before the shield hand is the spearman's own: the round shield has no long triangle before the
fist, so it is not run.
"""
import importlib.util
import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("spearman_check_glb", HERE.parent / "spearman/check_glb.py")
chk = importlib.util.module_from_spec(spec)
spec.loader.exec_module(chk)

chk.LOOPS = ("MARCH", "GARRISON", "STANDBY", "DEFEND", "TURTLE")
chk.WALKS = ("MARCH",)
chk.TRIS = (9000, 20000)
# The strikes and the hits are captures that lunge or hop, and the walk's lock sets the foot's rigid points,
# not its skin: their lowest skin leaves the ground by what the installed file's did (3.8 to 49.2 mm).
chk.LEAPS = ("MARCH", "ATTACK", "ATTACK_2", "ATTACK_VAR1", "SLASH", "SLASH_2", "SLASH_3", "HIT", "HIT_2", "HIT_3")
chk._behind_face = lambda co, tris, grip, back, near: (0, 0.0)


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:]
    print("AXEMEN_GLB", json.dumps(chk.check(argv[0], argv[1] if len(argv) > 1 else None)))
