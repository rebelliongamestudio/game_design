"""The infantry's clips as the men in a forearm plate play them: the sword arm mended.

  python3 tools/units3d/mail_soldier/arm.py INFANTRY.glb OUT.glb
The mending is the militia's (`../militia_cloth/clips.py`): the wrist in the six strikes, the arm of `DEFEND` and of the
falls and rises that start or end in it. Then the arms of CLEAR are turned at the shoulder, the scale soldier's way
(`../scale_soldier/clips.py`, `cleared`). `install.py` calls `mended` for the infantry in the game; the lamellar and the
leather soldier are built on the file this writes.
"""
import importlib.util
import sys
from pathlib import Path

from glb import Glb

# its module is called `clips` as the militia's is, which it loads itself
spec = importlib.util.spec_from_file_location("scale_clips", Path(__file__).resolve().parents[1] / "scale_soldier/clips.py")
scale = importlib.util.module_from_spec(spec)
spec.loader.exec_module(scale)

# as the cut comes round low, the forearm keeps off the right knee: degrees, and the frames over which it comes and goes
CLEAR = {("SLASH_3", "right"): ((0, -8, 0), (10, 19), (24, 33))}


def mended(g):
    scale.clips.mended(g)
    g.b = bytearray(g.b)
    scale.cleared(g, CLEAR)
    g.b = bytes(g.b)


if __name__ == "__main__":
    file = Glb(sys.argv[1])
    mended(file)
    scale.clips.save(file, sys.argv[2])
