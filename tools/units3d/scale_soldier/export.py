"""The scale soldier, step 7: the game's .glb.

  python3 tools/units3d/scale_soldier/export.py RIG_IN.npz RIG_OUT.npz HEAVY_INFANTRY.glb TEXTURES OUT_FOLDER
It is the heavy infantry's own file with another body in it: skeleton, rest pose, bind matrices and clips are taken
over byte for byte, and checked to be so. Then the bones of his skirt are put beside them (`skirt.py`). The body has no
sword and no shield. `clips.py` corrects the clips that do not suit him, and `drape.py` lets the skirt hang in them. Written with the tools of `../mail_soldier/export.py`.
"""
import sys
from pathlib import Path

import numpy as np

sys.path[:0] = [str(Path(__file__).resolve().parents[1] / d) for d in ("militia_cloth", "mail_soldier")]
import export as mail  # noqa: E402
import clips  # noqa: E402
import skirt  # noqa: E402
from glb import Glb, clip_worlds  # noqa: E402
from scipy.spatial.transform import Rotation as Rot  # noqa: E402

mail.UNIT = UNIT = "scale_soldier"
MAPS = {"_n": "scale_soldier_n.png", "": "scale_soldier_base.png", "_mr": "scale_soldier_mr.png"}    # the file's order


def with_skirt(g, d, r):
    """The skirt's bones beside the others, standing still under the pelvis: `drape.py` moves them."""
    hips = [str(n) for n in r["bones"]].index(skirt.ABOVE)
    rest, names = clip_worlds(g, None)
    root = rest[0][names.index(skirt.ABOVE)]
    s, nodes, at = g.j["skins"][0], g.j["nodes"], names.index(skirt.ABOVE)
    bind = g.array(s["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
    stored = root @ bind[at]                                    # from the file's points to the place they stand in
    carry = d["G"][hips] @ np.linalg.inv(d["M0"][hips]) @ r["carry"][hips]
    new = []
    for name, p in zip(skirt.NAMES, skirt.places(d["mv"][r["weights"][:, len(d["keep"]):].any(1)])):
        stand = carry.copy()
        stand[:3, 3] = carry[:3, :3] @ p + carry[:3, 3]
        new.append(np.linalg.inv(stand) @ stored)
        own = np.linalg.inv(root) @ stand
        nodes.append({"name": name, "translation": own[:3, 3].tolist(), "rotation": Rot.from_matrix(own[:3, :3]).as_quat().tolist()})
        nodes[s["joints"][at]].setdefault("children", []).append(len(nodes) - 1)
        s["joints"].append(len(nodes) - 1)
    g.b = bytearray(g.b)
    s["inverseBindMatrices"] = skirt.added(g, np.concatenate([bind, new]).transpose(0, 2, 1).reshape(-1, 16), "MAT4")
    g.b = bytes(g.b)


def main(src, rigged, heavy, textures, out):
    out, textures = Path(out), Path(textures)
    out.mkdir(parents=True, exist_ok=True)
    d, r, g = dict(np.load(src)), np.load(rigged), Glb(heavy)
    d["mail"] = np.zeros_like(d["atlas"])                       # he wears no tile of rings
    joints = [g.j["nodes"][i]["name"] for i in g.j["skins"][0]["joints"]] + skirt.NAMES
    hips = [str(n) for n in r["bones"]].index(skirt.ABOVE)
    full = {k: np.concatenate([d[k], np.repeat(d[k][[hips]], len(skirt.NAMES), 0)]) for k in ("M0", "G")}
    attributes, triangles = mail.corners({**d, **full}, r, joints)
    del attributes["TEXCOORD_1"]
    images = {}
    for suffix, name in MAPS.items():
        images[suffix] = mail.jpeg(textures / name)[1]
    mail.write(g, attributes, triangles, images, out / (UNIT + ".glb"))
    name = UNIT + "_tunic_mask.png"
    (out / name).write_bytes((textures / name).read_bytes())
    count, tracks = mail.same_motion(out / (UNIT + ".glb"), heavy)
    made = Glb(out / (UNIT + ".glb"))
    with_skirt(made, d, r)
    clips.save(made, out / (UNIT + ".glb"))
    print("%d triangles, %d corners; %d clips and their %d tracks are the heavy infantry's, bit for bit"
          % (len(triangles) // 3, len(attributes["POSITION"]), count, tracks))


if __name__ == "__main__":
    main(*sys.argv[1:6])
