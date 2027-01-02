"""The mail soldier, step 8: the game's .glb.

  python3 tools/units3d/mail_soldier/export.py RIG_IN.npz RIG_OUT.npz INFANTRY.glb TEXTURES OUT_FOLDER [UNIT MASK...]
It is the infantry's own file with another body in it: skeleton, rest pose, bind matrices and the clips are taken over
byte for byte, and checked to be so. The body has no sword and no shield. Beside it go the maps at the game's size.
UNIT and the masks he has (of `mail`, `tunic`) name another man made the same way.
"""
import json
import struct
import sys
from pathlib import Path

import cv2
import numpy as np

from glb import UP, Glb
from rig import four

UNIT = "mail_soldier"
SIZE = 2048
MAPS = {"_n": "mail_soldier_n.png", "": "mail_soldier_base.png", "_mr": "mail_soldier_mr.png"}      # the infantry's order
MASKS = ("mail", "tunic")


def corners(d, r, joints):
    """His corners, those alike made one: positions, normals, two maps, joints, weights and the triangles."""
    w = four(r["weights"])
    carry = np.linalg.inv(d["M0"]) @ r["carry"]
    turn = np.einsum("ij,jkl->ikl", w, (d["G"] @ carry)[:, :3, :3])
    turn = np.linalg.inv(turn).transpose(0, 2, 1)
    f = d["mf"]
    n = np.einsum("ihjk,ihk->ihj", turn[f], d["normal"])
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    face = lambda x: (x * (-1, -1, 1)) @ UP[:3, :3]              # the half turn, then z up to y up
    order = np.argsort(-w, axis=1)[:, :4]
    to = np.array([joints.index({"head.x": "head"}.get(str(b), str(b))) for b in r["bones"]])
    share = np.take_along_axis(w, order, 1)
    v = f.ravel()
    flip = lambda uv: np.c_[uv[:, 0], 1 - uv[:, 1]]
    rows = np.c_[face(r["guard"])[v], face(n.reshape(-1, 3)), flip(d["atlas"].reshape(-1, 2)), flip(d["mail"].reshape(-1, 2)),
                 share[v]].astype(np.float32)
    bone = np.where(share > 0, to[order], 0)[v].astype(np.uint8)
    key = np.c_[v, np.round(rows[:, 3:10], 4)]
    _, first, back = np.unique(key, axis=0, return_index=True, return_inverse=True)
    rows, bone = rows[first], bone[first]
    return {"POSITION": rows[:, :3], "NORMAL": rows[:, 3:6], "TEXCOORD_0": rows[:, 6:8], "TEXCOORD_1": rows[:, 8:10],
            "JOINTS_0": bone, "WEIGHTS_0": rows[:, 10:14]}, back.ravel().astype(np.uint16)


def jpeg(path):
    img = cv2.resize(cv2.imread(str(path)), (SIZE, SIZE), interpolation=cv2.INTER_AREA)
    return img, cv2.imencode(".jpg", img, [cv2.IMWRITE_JPEG_QUALITY, 92])[1].tobytes()


def write(g, attributes, triangles, images, path):
    j = json.loads(json.dumps(g.j))
    new = {}                                                    # buffer view -> its new bytes
    prim = j["meshes"][0]["primitives"][0]
    for name in attributes.keys() - prim["attributes"].keys():   # a second map the file did not have
        assert name == "TEXCOORD_1"
        like = dict(j["accessors"][prim["attributes"]["TEXCOORD_0"]])
        view = {k: v for k, v in j["bufferViews"][like["bufferView"]].items() if k not in ("byteOffset", "byteLength")}
        j["bufferViews"].append(view | {"byteOffset": 0, "byteLength": 0})
        j["accessors"].append(like | {"bufferView": len(j["bufferViews"]) - 1})
        prim["attributes"][name] = len(j["accessors"]) - 1
    for name, x in [*attributes.items(), ("indices", triangles)]:
        a = j["accessors"][prim["indices"] if name == "indices" else prim["attributes"][name]]
        a["count"] = len(x)
        if name == "POSITION":
            a["min"], a["max"] = x.min(0).tolist(), x.max(0).tolist()
        new[a["bufferView"]] = x.tobytes()
    for image, (suffix, data) in zip(j["images"], images.items()):
        image["name"] = UNIT + "_atlas" + suffix
        new[image["bufferView"]] = data
    j["meshes"][0]["name"] = UNIT
    j["materials"][0]["name"] = UNIT + "_atlas_mat"
    node = next(x for x in j["nodes"] if "mesh" in x)
    node["name"] = UNIT
    blob = bytearray()
    for i, view in enumerate(j["bufferViews"]):
        at = view.get("byteOffset", 0)
        data = new.get(i, g.b[at:at + view["byteLength"]])
        blob += b"\0" * (-len(blob) % 4)
        view["byteOffset"], view["byteLength"] = len(blob), len(data)
        blob += data
    blob += b"\0" * (-len(blob) % 4)
    j["buffers"][0]["byteLength"] = len(blob)
    text = json.dumps(j, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    path.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(blob)) + struct.pack("<II", len(text), 0x4E4F534A)
                     + text + struct.pack("<II", len(blob), 0x004E4942) + bytes(blob))


def same_motion(ours, theirs):
    """Every clip, the skeleton and the bind matrices are the infantry's, to the last bit."""
    a, b = Glb(ours), Glb(theirs)
    skin = [g.j["skins"][0] for g in (a, b)]
    assert skin[0]["joints"] == skin[1]["joints"]
    assert np.array_equal(a.array(skin[0]["inverseBindMatrices"]), b.array(skin[1]["inverseBindMatrices"]))
    bones = [[x for x in g.j["nodes"] if "mesh" not in x] for g in (a, b)]
    assert bones[0] == bones[1]
    assert [x["name"] for x in a.j["animations"]] == [x["name"] for x in b.j["animations"]]
    tracks = 0
    for x, y in zip(a.j["animations"], b.j["animations"]):
        assert x["channels"] == y["channels"]
        for s, t in zip(x["samplers"], y["samplers"]):
            assert s.get("interpolation") == t.get("interpolation")
            assert all(np.array_equal(a.array(s[k]), b.array(t[k])) for k in ("input", "output")), x["name"]
            tracks += 1
    return len(a.j["animations"]), tracks


def main(src, rigged, infantry, textures, out, unit=UNIT, masks=MASKS):
    globals()["UNIT"] = unit                                    # `write` names mesh, maps and material by it
    out, textures = Path(out), Path(textures)
    out.mkdir(parents=True, exist_ok=True)
    d, r, g = np.load(src), np.load(rigged), Glb(infantry)
    joints = [g.j["nodes"][i]["name"] for i in g.j["skins"][0]["joints"]]
    attributes, triangles = corners(d, r, joints)
    images = {}
    for suffix, name in MAPS.items():
        img, images[suffix] = jpeg(textures / name.replace("mail_soldier", unit))
    write(g, attributes, triangles, images, out / (UNIT + ".glb"))
    for mask in masks:
        name = "%s_%s_mask.png" % (UNIT, mask)
        (out / name).write_bytes((textures / name).read_bytes())
    clips, tracks = same_motion(out / (UNIT + ".glb"), infantry)
    print("%d triangles, %d corners; %d clips and their %d tracks are the infantry's, bit for bit"
          % (len(triangles) // 3, len(attributes["POSITION"]), clips, tracks))


if __name__ == "__main__":
    main(*sys.argv[1:6], *([sys.argv[6], sys.argv[7:]] if len(sys.argv) > 6 else []))
