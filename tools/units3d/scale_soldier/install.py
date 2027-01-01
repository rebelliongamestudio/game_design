"""The scale soldier in the game: his body with the heavy infantry's sword and shield, on his own clips.

  python3 tools/units3d/scale_soldier/install.py GAME TEXTURES HEAVY_INFANTRY.glb ROOT
GAME is the folder with the scale_soldier.glb that `drape.py` wrote last, TEXTURES what `maps.py` wrote, HEAVY_INFANTRY.glb
the file his skeleton came from: sword and shield are taken from it. Writes ROOT/assets/3D/units/scale_infantry/:
  scale_infantry.glb                          one mesh; skeleton and clips are GAME's, byte for byte, and checked to be so
  scale_infantry_atlas{,_mr,_n}.jpg, scale_infantry_tunic_mask.png     he has the left 2048, shield and sword the strip beside it
and prints what `army_art.csv`, `units3d.json` and the realm tint take from him. Written with `../mail_soldier/install.py`.
"""
import sys
from pathlib import Path

import cv2
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "mail_soldier"))
import install as mail  # noqa: E402
from glb import Glb  # noqa: E402

UNIT = "scale_infantry"
SIZE = (2560, 2048)
LIT = 35                                        # of 255: darker cloth is never seen
CELLS = {"shield": (2048, 0), "sword": (2048, 1024)}
MAPS = {"": "scale_soldier_base.png", "_mr": "scale_soldier_mr.png", "_n": "scale_soldier_n.png"}


def atlases(textures, heavy, out):
    w, h = SIZE
    cw, ch = mail.CELL
    for suffix, name in MAPS.items():
        sheet = np.zeros((h, w, 3), np.uint8)
        sheet[:, :h] = cv2.resize(cv2.imread(str(textures / name)), (h, h), interpolation=cv2.INTER_AREA)
        old = mail.image(heavy, "atlas" + suffix)
        for what, piece in (("shield", "shield"), ("arm", "sword")):
            (x, y), (u, v) = mail.OLD[what], CELLS[piece]
            sheet[v:v + ch, u:u + cw] = old[y:y + ch, x:x + cw]
        cv2.imwrite(str(out / (UNIT + "_atlas%s.jpg" % suffix)), sheet, [cv2.IMWRITE_JPEG_QUALITY, 92])
    mask = np.zeros((h, w), np.uint8)
    own = cv2.imread(str(textures / "scale_soldier_tunic_mask.png"), 0)
    mask[:, :h] = cv2.resize(own, (h, h), interpolation=cv2.INTER_AREA)
    cv2.imwrite(str(out / (UNIT + "_tunic_mask.png")), mask)
    # half the mask is cloth that lies dark under the scales: the dye goes by what is seen
    atlas = out / (UNIT + "_atlas.jpg")
    return mail.cloth_luminance(atlas, np.where(cv2.imread(str(atlas), 0) > LIT, mask, 0))


def main(game, textures, heavy, root):
    source, heavy = Path(game) / "scale_soldier.glb", Glb(heavy)
    man, out = Glb(source), Path(root) / "assets/3D/units" / UNIT
    out.mkdir(exist_ok=True)
    print("tunic_luminance %.4f" % atlases(Path(textures), heavy, out))
    names, bind = mail.binds(man)
    theirs = mail.binds(heavy)[0]
    assert names[:len(theirs)] == theirs                        # the skirt's bones come after the heavy infantry's
    at, f = mail.mesh(man)
    at["TEXCOORD_0"] = (at["TEXCOORD_0"] * (SIZE[1] / SIZE[0], 1)).astype(np.float32)
    mine, triangles = mail.joined([(at, f), *mail.gear(heavy, bind, "sword", CELLS, SIZE).values()])
    for node in man.j["nodes"]:
        if "mesh" in node:
            node["name"] = man.j["meshes"][0]["name"] = UNIT
    path = out / (UNIT + ".glb")
    mail.soldier(man, man.array(man.j["skins"][0]["inverseBindMatrices"]), mine, triangles, path, UNIT)
    made, old = Glb(path), Glb(source)
    assert [n.get("name") for n in made.j["nodes"] if "mesh" not in n] == [n.get("name") for n in old.j["nodes"] if "mesh" not in n]
    print("%d triangles, %d corners, %d joints, rest height %.4f" % (len(triangles), len(mine["POSITION"]), len(names), np.ptp(mine["POSITION"][:, 1])))
    for a, b in zip(made.j["animations"], old.j["animations"], strict=True):
        assert a["name"] == b["name"] and a["channels"] == b["channels"]
        for s, t in zip(a["samplers"], b["samplers"], strict=True):
            assert all(np.array_equal(made.array(s[k]), old.array(t[k])) for k in ("input", "output")), a["name"]
    print("%d clips as they were" % len(made.j["animations"]))


if __name__ == "__main__":
    main(*sys.argv[1:5])
