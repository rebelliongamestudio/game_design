"""The scale soldier, step 7: the game's .glb.

  python3 tools/units3d/scale_soldier/export.py RIG_IN.npz RIG_OUT.npz HEAVY_INFANTRY.glb TEXTURES OUT_FOLDER
It is the heavy infantry's own file with another body in it: skeleton, rest pose, bind matrices and clips are taken
over byte for byte, and checked to be so. The body has no sword and no shield. `clips.py` then corrects the clips that
do not suit him. Written with the tools of `../mail_soldier/export.py`.
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "mail_soldier"))
import export as mail  # noqa: E402
from glb import Glb  # noqa: E402

mail.UNIT = UNIT = "scale_soldier"
MAPS = {"_n": "scale_soldier_n.png", "": "scale_soldier_base.png", "_mr": "scale_soldier_mr.png"}    # the file's order


def main(src, rigged, heavy, textures, out):
    out, textures = Path(out), Path(textures)
    out.mkdir(parents=True, exist_ok=True)
    d, r, g = dict(np.load(src)), np.load(rigged), Glb(heavy)
    d["mail"] = np.zeros_like(d["atlas"])                       # he wears no tile of rings
    joints = [g.j["nodes"][i]["name"] for i in g.j["skins"][0]["joints"]]
    attributes, triangles = mail.corners(d, r, joints)
    del attributes["TEXCOORD_1"]
    images = {}
    for suffix, name in MAPS.items():
        images[suffix] = mail.jpeg(textures / name)[1]
    mail.write(g, attributes, triangles, images, out / (UNIT + ".glb"))
    name = UNIT + "_tunic_mask.png"
    (out / name).write_bytes((textures / name).read_bytes())
    clips, tracks = mail.same_motion(out / (UNIT + ".glb"), heavy)
    print("%d triangles, %d corners; %d clips and their %d tracks are the heavy infantry's, bit for bit"
          % (len(triangles) // 3, len(attributes["POSITION"]), clips, tracks))


if __name__ == "__main__":
    main(*sys.argv[1:6])
