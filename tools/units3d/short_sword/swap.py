"""The star-shaped guard of the short sword out of a soldier's file, the straight one in.

  python3 tools/units3d/short_sword/swap.py --sword UNIT.glb SWORD.npz      the sword alone, for `guard.py`
  python3 tools/units3d/short_sword/swap.py GUARD_FOLDER IN.glb OUT.glb     IN.glb as `infantry_arp/game_export.py` writes it
GUARD_FOLDER is `guard.bake`'s. Only the star's triangles go, the bar's come at the end of the mesh, and the places the
star's two faces had in the atlas get the bar's surface. Everything else, clips and bind matrices with it, stays bit for
bit. The atlases go into OUT.glb and beside it, as Godot names them: <OUT>_<their name>.jpg.
"""
import json
import struct
import sys
from pathlib import Path

import cv2
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "mail_soldier"))
from glb import Glb  # noqa: E402

SOCKET = "cc_weapon.r"
OUT, LOW, HIGH = 0.0285, 0.0624, 0.0842          # the star: further from the axis than grip and blade are, or between them
CELL_AT, CELL, ATLAS = (1536, 1024), (512, 1024), 2048        # the weapon's cell in the arms' atlas
STAR = ((100, 512, 212, 768), (100, 768, 212, 1012))          # its two faces there: left, top, right, bottom


def parts(g):
    q = g.j["meshes"][0]["primitives"][0]
    at = {k: g.array(i) for k, i in q["attributes"].items()}
    f = g.array(q["indices"]).reshape(-1, 3)
    skin = g.j["skins"][0]
    k = [g.j["nodes"][i]["name"] for i in skin["joints"]].index(SOCKET)
    bind = g.array(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)[k].astype(float)
    held = ((at["JOINTS_0"] == k) * at["WEIGHTS_0"]).sum(1) > 0.99
    return at, f, k, bind, held[f].all(1)


def star(at, f, bind, sword):
    """Which triangles are the star's."""
    p = at["POSITION"] @ bind[:3, :3].T + bind[:3, 3]
    far = np.hypot(p[:, 0], p[:, 2]) > OUT
    y = p[f].mean(1)[:, 1]
    return sword & (far[f].any(1) | ((y > LOW) & (y < HIGH)))


def sword_of(path, out):
    g = Glb(path)
    at, f, _, bind, sword = parts(g)
    gone = star(at, f, bind, sword)
    uv = at["TEXCOORD_0"] * (1, -1) + (0, 1)
    np.savez(out, p=(at["POSITION"] @ bind[:3, :3].T + bind[:3, 3])[f[sword]], n=(at["NORMAL"] @ bind[:3, :3].T)[f[sword]],
             uv=uv[f[sword]], rest=np.flatnonzero(~gone[sword]), star=np.flatnonzero(gone[sword]))
    print("sword", sword.sum(), "triangles, the star", gone.sum())


def corners(guard, bind, k, have):
    """The bar's corners as the file has its own, those alike made one, and its triangles."""
    back = np.linalg.inv(bind)
    uv = (guard["uv"] + CELL_AT) / ATLAS
    rows = np.c_[guard["p"] @ back[:3, :3].T + back[:3, 3], guard["n"] @ back[:3, :3].T, uv].astype(np.float32)
    rows, f = np.unique(rows, axis=0, return_inverse=True)
    n = rows[:, 3:6] / np.linalg.norm(rows[:, 3:6], axis=1, keepdims=True)
    new = {"POSITION": rows[:, :3], "NORMAL": n, "TEXCOORD_0": rows[:, 6:]}
    for name, x in have.items():
        if name not in new:
            new[name] = np.zeros((len(rows), x.shape[1]), x.dtype)
    new["JOINTS_0"][:, 0], new["WEIGHTS_0"][:, 0] = k, 1
    return {name: new[name].astype(x.dtype) for name, x in have.items()}, f.reshape(-1, 3)


def painted(atlas, folder, name):
    x, y = CELL_AT
    cell = atlas[y:y + CELL[1], x:x + CELL[0]]
    fine = cv2.imread(str(Path(folder) / ("guard_%s.png" % name)))
    bar = cv2.resize(fine, CELL, interpolation=cv2.INTER_AREA)
    lit = cv2.imread(str(Path(folder) / "guard_base.png"), 0) > 0           # the bake with its margin
    on = cv2.resize(lit.astype(np.float32), CELL, interpolation=cv2.INTER_AREA) > 0.99
    for a, b, c, d in STAR:
        cell[b:d, a:c][on[b:d, a:c]] = bar[b:d, a:c][on[b:d, a:c]]


def swapped(folder, source, out):
    g = Glb(source)
    at, f, k, bind, sword = parts(g)
    gone = star(at, f, bind, sword)
    new, tri = corners(np.load(Path(folder) / "guard.npz"), bind, k, at)
    f = f[~gone]
    used, back = np.unique(f, return_inverse=True)
    f = np.concatenate([back.reshape(-1, 3), tri + len(used)])
    assert f.max() < 65536
    at = {name: np.concatenate([x[used], new[name]]) for name, x in at.items()}
    q = g.j["meshes"][0]["primitives"][0]
    data = {q["attributes"][name]: x for name, x in at.items()} | {q["indices"]: f.ravel()}
    views = {}
    for i, x in data.items():
        a = g.j["accessors"][i]
        x = x.astype(g.array(i).dtype)
        assert "byteOffset" not in a
        views[a["bufferView"]] = x.tobytes()
        a["count"] = len(x)
        if "min" in a:
            a["min"], a["max"] = np.atleast_1d(x.min(0)).tolist(), np.atleast_1d(x.max(0)).tolist()
    for im in g.j["images"]:
        name = next(n for n in ("mr", "n", "base") if n == "base" or im["name"].endswith("atlas_" + n))
        v = g.j["bufferViews"][im["bufferView"]]
        o = v.get("byteOffset", 0)
        atlas = cv2.imdecode(np.frombuffer(g.b[o:o + v["byteLength"]], np.uint8), 1)
        painted(atlas, folder, name)
        views[im["bufferView"]] = cv2.imencode(".jpg", atlas, [cv2.IMWRITE_JPEG_QUALITY, 92])[1].tobytes()
        Path(out).with_name("%s_%s.jpg" % (Path(out).stem, im["name"])).write_bytes(views[im["bufferView"]])
    blob = bytearray()
    for i, v in enumerate(g.j["bufferViews"]):
        o = v.get("byteOffset", 0)
        x = views.get(i, g.b[o:o + v["byteLength"]])
        blob += b"\0" * (-len(blob) % 4)
        v["byteOffset"], v["byteLength"] = len(blob), len(x)
        blob += x
    blob += b"\0" * (-len(blob) % 4)
    g.j["buffers"][0]["byteLength"] = len(blob)
    text = json.dumps(g.j, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    Path(out).write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(blob)) + struct.pack("<II", len(text), 0x4E4F534A)
                          + text + struct.pack("<II", len(blob), 0x004E4942) + bytes(blob))
    print("%s: the star's %d triangles out, the bar's %d in" % (Path(out).name, gone.sum(), len(tri)))


if __name__ == "__main__":
    if sys.argv[1] == "--sword":
        sword_of(*sys.argv[2:4])
    else:
        swapped(*sys.argv[1:4])
