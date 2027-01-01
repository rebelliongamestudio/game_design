"""The archer's mail collar drawn ring by ring, as the militiaman's is: he is the same man in the same hood.

  python3 tools/units3d/archer_parts/rings.py FIT.npz HOOD.npz MAIL ARCHERS
FIT.npz, HOOD.npz and MAIL are those of `../militia_cloth/game_files.py`, ARCHERS the repository's assets/3D/units/archers as
`game_export.py` and the pivots' bake leave it. Gives the hood's corners its map in metres as a second map, paints the hood
plain under the rings in the three atlases, and writes `archers_mail_mask.png`. Every other corner, every triangle, the
skeleton and the clips stay as they are, which is checked. The tile of rings is the scene's (`infantry_arp/mail_maps.py`).
"""
import io
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, JpegImagePlugin

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "militia_cloth"))
import fit  # noqa: E402
import game_files as militia  # noqa: E402
import export  # noqa: E402                     mail_soldier's: `fit` puts its folder on the path
from glb import Glb  # noqa: E402

UNIT = "archers"


def second_map(g, d, hood):
    """The file's corners with the rings' map, and its triangles: a corner on a cut of that map becomes two."""
    p = g.j["meshes"][0]["primitives"][0]
    at = {n: g.array(i) for n, i in p["attributes"].items()}
    assert "TEXCOORD_1" not in at, "the collar has its rings already"
    f = g.array(p["indices"]).reshape(-1, 3).astype(np.int64)
    flip = lambda uv: np.stack([uv[..., 0], 1 - uv[..., 1]], -1)
    spot = lambda uv: np.round(uv.astype(np.float64) * 1e5).astype(np.int64)
    his = flip(d["uv"][d["part"] == fit.HOOD] * militia.STRIP).astype(np.float32)
    where = {tuple(sorted(map(tuple, t))): i for i, t in enumerate(spot(at["TEXCOORD_0"][f]).tolist())}
    rings, had = np.zeros((len(at["POSITION"]), 2), np.float32), np.zeros(len(at["POSITION"]), bool)
    copies, at_of = [], {}
    for face, metres in zip(spot(his).tolist(), flip(hood).astype(np.float32)):
        t = where[tuple(sorted(map(tuple, face)))]
        here = spot(at["TEXCOORD_0"][f[t]]).tolist()
        for uv, m in zip(face, metres):
            k = here.index(uv)
            v, key = f[t, k], (f[t, k], *np.round(m, 4).tolist())
            if key not in at_of:
                if had[v]:
                    at_of[key] = len(rings) + len(copies)
                    copies.append((v, m))
                else:
                    at_of[key], rings[v], had[v] = v, m, True
            f[t, k] = at_of[key]
    of = [v for v, _ in copies]
    at = {n: np.concatenate([x, x[of]]) for n, x in at.items()}
    at["TEXCOORD_1"] = np.concatenate([rings, np.array([m for _, m in copies], np.float32).reshape(-1, 2)])
    assert len(rings) + len(copies) < 65536
    return at, f.ravel().astype(np.uint16)


def painted(path, d, mail, suffix):
    """The atlas with the hood plain, pressed as it was before, so that the rest of it comes out the same."""
    before = Image.open(path)
    img = militia.under_the_rings(d, cv2.imread(str(path)), mail, suffix)
    out = io.BytesIO()
    Image.fromarray(img[..., ::-1]).save(out, "JPEG", qtables=before.quantization, subsampling=JpegImagePlugin.get_sampling(before))
    return out.getvalue()


def main(fitted, hood, mail, archers):
    d, mail, archers = np.load(fitted), Path(mail), Path(archers)
    file = archers / (UNIT + ".glb")
    g = Glb(file)
    corners, triangles = second_map(g, d, np.load(hood)["uv"])
    was = {n: g.array(i) for n, i in g.j["meshes"][0]["primitives"][0]["attributes"].items()}
    old = g.array(g.j["meshes"][0]["primitives"][0]["indices"])
    assert all(np.array_equal(x[old], corners[n][triangles]) for n, x in was.items())
    atlas = lambda s: archers / ("%s_%s_atlas%s.jpg" % (UNIT, UNIT, s))
    images = {i["name"].removeprefix(UNIT + "_atlas"): None for i in g.j["images"]}
    for s in images:
        images[s] = painted(atlas(s), d, mail, s)
    export.UNIT = UNIT
    new = archers / (UNIT + ".new")
    export.write(g, corners, triangles, images, new)
    clips, tracks = export.same_motion(new, file)
    new.replace(file)
    for s, data in images.items():
        atlas(s).write_bytes(data)
    mask = militia.mail_mask(d, len(cv2.imread(str(atlas("")), 0)))
    cv2.imwrite(str(archers / (UNIT + "_mail_mask.png")), mask)
    print("%d triangles, %d corners (%d before); %d clips and their %d tracks as they were"
          % (len(triangles) // 3, len(corners["POSITION"]), len(was["POSITION"]), clips, tracks))


if __name__ == "__main__":
    main(*sys.argv[1:5])
