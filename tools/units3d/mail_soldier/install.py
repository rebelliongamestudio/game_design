"""The mail soldier, step 9: him in the game, as the infantry's man and as the axemen's.

  python3 tools/units3d/mail_soldier/install.py HIS_FOLDER TEXTURES RIG_IN.npz GEAR_FOLDER ROOT
HIS_FOLDER is what `export.py` wrote, TEXTURES what `maps.py` wrote. GEAR_FOLDER holds `infantry.glb` and `axemen.glb`, the
two arms' files as they stood with the old man in them: each arm's skeleton, clips, weapon and shield come from there.
Writes under ROOT/assets/3D/units/:
  infantry/infantry.glb, axemen/axemen.glb   his body and that arm's gear, one mesh, on that arm's own clips byte for byte;
                                              the infantry's sword arm is first mended by arm.py
  mail_soldier/mail_soldier_atlas{,_mr,_n}.jpg and the two masks   one atlas for both arms: CELLS
  infantry/infantry_parts.glb                 the WAR ROOM's take-apart kit: KIT, in the pose KIT_POSE
Both files keep the infantry's bind matrices, which his body is bent by; the axemen's gear is carried over to them.
"""
import json
import struct
import sys
from pathlib import Path

import cv2
import numpy as np

from arm import mended
from export import MAPS
from glb import UP, Glb, clip_worlds

SIZE = (3072, 2048)                                 # the atlas; he has its left 2048 at the size he was made for
CELL = (512, 1024)                                  # a piece of gear, the pixels it has in its old atlas
OLD = {"shield": (1536, 0), "arm": (1536, 1024)}    # where the old atlases (2048) have shield and weapon
CELLS = {"shield": (2048, 0), "sword": (2560, 1024), "axe": (2048, 1024)}
ARMS = {"infantry": "sword", "axemen": "axe"}
SOCKETS = {"cc_weapon.l": "shield", "cc_weapon.r": "arm"}
COATED = ("jacket", "skirt", "toggles", "belt", "belt_tail", "buckle")
KIT = {"helmet": ("helmet", "brow_band", "rivets", "nasal"), "mail": ("mantle", "coif", "sleeve_l", "sleeve_r", "hem", *COATED),
       "arms": ("vambrace_l", "vambrace_r"),
       "legs": ("hose_", "greave_", "strap_", "buckle_", "kneestrap_", "knee_", "shoe_")}
# the arms wide, so that no piece flown straight out from the middle (WarExplode) covers another: clip, frame, yaw
KIT_POSE = ("SLASH_2", 32, 0)
ATTRIBUTES = ("POSITION", "NORMAL", "TEXCOORD_0", "TEXCOORD_1", "JOINTS_0", "WEIGHTS_0")
FLOAT, ARRAY, ELEMENT = 5126, 34962, 34963


def mesh(g):
    p = g.j["meshes"][0]["primitives"][0]
    return {k: g.array(p["attributes"][k]) for k in ATTRIBUTES if k in p["attributes"]}, g.array(p["indices"]).reshape(-1, 3)


def binds(g):
    skin = g.j["skins"][0]
    names = [g.j["nodes"][i]["name"] for i in skin["joints"]]
    return names, g.array(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)


def image(g, ending):
    v = next(x for x in g.j["images"] if x["name"].endswith(ending))["bufferView"]
    v = g.j["bufferViews"][v]
    at = v.get("byteOffset", 0)
    return cv2.imdecode(np.frombuffer(g.b[at:at + v["byteLength"]], np.uint8), 1)


def gear(g, onto, weapon, cells=CELLS, size=SIZE):
    """The arm's weapon and shield: {name: (attributes, triangles)}, bound by the matrices `onto`, mapped to `cells` of an atlas of `size`."""
    at, f = mesh(g)
    names, own = binds(g)
    out = {}
    for socket, what in SOCKETS.items():
        k = names.index(socket)
        held = ((at["JOINTS_0"] == k) * at["WEIGHTS_0"]).sum(1) > 0.999
        tri = f[held[f].all(1)]
        ids, back = np.unique(tri, return_inverse=True)
        assert held[f].any(1).sum() == len(tri), "a face half on the gear"
        part = {n: x[ids].copy() for n, x in at.items()}
        carry = np.linalg.inv(onto[k]) @ own[k]
        part["POSITION"] = (part["POSITION"] @ carry[:3, :3].T + carry[:3, 3]).astype(np.float32)
        part["NORMAL"] = (part["NORMAL"] @ carry[:3, :3].T).astype(np.float32)
        name = weapon if what == "arm" else what
        px = part["TEXCOORD_0"] * 2048 - OLD[what] + cells[name]
        part["TEXCOORD_0"] = (px / size).astype(np.float32)
        out[name] = part, back.reshape(-1, 3)
    return out


def joined(pieces):
    out, triangles, n = {k: [] for k in pieces[0][0]}, [], 0
    for at, f in pieces:
        for k in out:
            out[k].append(at[k])
        triangles.append(f + n)
        n += len(at["POSITION"])
    assert n < 65536
    return {k: np.concatenate(x) for k, x in out.items()}, np.concatenate(triangles).astype(np.uint16)


class Buffer:
    """The binary part of a .glb as it is filled."""

    def __init__(self):
        self.blob, self.views, self.accessors = bytearray(), [], []

    def view(self, data, target=None):
        self.blob += b"\0" * (-len(self.blob) % 4)
        self.views.append({"buffer": 0, "byteOffset": len(self.blob), "byteLength": len(data)} | ({"target": target} if target else {}))
        self.blob += data
        return len(self.views) - 1

    def add(self, x, kind, component, target=None, bounds=False):
        a = {"bufferView": self.view(x.tobytes(), target), "componentType": component, "count": len(x), "type": kind}
        if bounds:
            a |= {"min": np.atleast_1d(x.min(0)).tolist(), "max": np.atleast_1d(x.max(0)).tolist()}
        self.accessors.append(a)
        return len(self.accessors) - 1

    def save(self, j, path):
        self.blob += b"\0" * (-len(self.blob) % 4)
        j |= {"bufferViews": self.views, "accessors": self.accessors, "buffers": [{"byteLength": len(self.blob)}]}
        text = json.dumps(j, separators=(",", ":")).encode()
        text += b" " * (-len(text) % 4)
        path.write_bytes(struct.pack("<III", 0x46546C67, 2, 28 + len(text) + len(self.blob)) + struct.pack("<II", len(text), 0x4E4F534A)
                         + text + struct.pack("<II", len(self.blob), 0x004E4942) + bytes(self.blob))


def soldier(g, bind, at, triangles, path, man="mail_soldier"):
    """The arm's own file with this mesh, the bind matrices `bind` (as stored) and the atlas in the folder of `man`."""
    j, out, moved = json.loads(json.dumps(g.j)), Buffer(), {}

    def keep(i):
        if i not in moved:
            a = dict(g.j["accessors"][i])
            v = g.j["bufferViews"][a["bufferView"]]
            assert "byteOffset" not in a and "byteStride" not in v
            o = v.get("byteOffset", 0)
            a["bufferView"] = out.view(g.b[o:o + v["byteLength"]], v.get("target"))
            out.accessors.append(a)
            moved[i] = len(out.accessors) - 1
        return moved[i]

    prim = j["meshes"][0]["primitives"][0]
    kinds = {"JOINTS_0": ("VEC4", 5121), "WEIGHTS_0": ("VEC4", FLOAT), "TEXCOORD_0": ("VEC2", FLOAT), "TEXCOORD_1": ("VEC2", FLOAT)}
    prim["attributes"] = {k: out.add(at[k], *kinds.get(k, ("VEC3", FLOAT)), ARRAY, k == "POSITION") for k in at}
    prim["indices"] = out.add(triangles.ravel(), "SCALAR", 5123, ELEMENT)
    j["skins"][0]["inverseBindMatrices"] = out.add(bind, "MAT4", FLOAT)
    for clip in j["animations"]:
        for s in clip["samplers"]:
            s["input"], s["output"] = keep(s["input"]), keep(s["output"])
    j["materials"][0]["name"] = man + "_atlas_mat"
    for i in j["images"]:
        name = man + "_atlas" + next(k for k in ("_n", "_mr", "") if i["name"].endswith("atlas" + k))
        i.clear()
        i |= {"name": name, "uri": ("" if path.parent.name == man else "../%s/" % man) + name + ".jpg"}
    out.save(j, path)


def same_motion(new, old):
    a, b = Glb(new), old
    assert a.j["nodes"] == b.j["nodes"] and a.j["skins"][0]["joints"] == b.j["skins"][0]["joints"]
    assert [x["name"] for x in a.j["animations"]] == [x["name"] for x in b.j["animations"]]
    for x, y in zip(a.j["animations"], b.j["animations"]):
        assert x["channels"] == y["channels"]
        for s, t in zip(x["samplers"], y["samplers"]):
            assert s.get("interpolation") == t.get("interpolation")
            assert all(np.array_equal(a.array(s[k]), b.array(t[k])) for k in ("input", "output")), x["name"]
    return len(a.j["animations"])


def atlases(textures, arms, his, out):
    w, h = SIZE
    for suffix, name in MAPS.items():
        # past the gear's cells nothing is drawn; a map's plain value there keeps its small copies clean
        sheet = np.full((h, w, 3), (255, 128, 128) if suffix == "_n" else (30, 30, 30), np.uint8)
        sheet[:, :h] = cv2.resize(cv2.imread(str(textures / name)), (h, h), interpolation=cv2.INTER_AREA)
        for arm, weapon in ARMS.items():
            old = image(arms[arm], "atlas" + suffix)
            for what, piece in (("shield", "shield"), ("arm", weapon)):
                if piece == "shield" and arm != "infantry":
                    continue                        # the same shield
                (x, y), (u, v), (cw, ch) = OLD[what], CELLS[piece], CELL
                sheet[v:v + ch, u:u + cw] = old[y:y + ch, x:x + cw]
        cv2.imwrite(str(out / ("mail_soldier_atlas%s.jpg" % suffix)), sheet, [cv2.IMWRITE_JPEG_QUALITY, 92])
    for mask in ("mail", "tunic"):
        name = "mail_soldier_%s_mask.png" % mask
        wide = np.zeros((h, w), np.uint8)
        wide[:, :h] = cv2.imread(str(his / name), 0)
        cv2.imwrite(str(out / name), wide)
    return cloth_luminance(out / "mail_soldier_atlas.jpg", wide)        # `wide` is the tunic's


def cloth_luminance(atlas, mask):
    """The `tunic_luminance` of a realm tint: how bright the cloth under the mask is, linear."""
    base = cv2.imread(str(atlas))[..., ::-1] / 255.0
    linear = np.where(base <= 0.04045, base / 12.92, ((base + 0.055) / 1.055) ** 2.4) @ (0.2126, 0.7152, 0.0722)
    return float(linear[mask > 127].mean())


def stood(g, bind, at, clip, frame, yaw):
    """`at` bent as `clip` has it at `frame`, turned by `yaw` degrees about the upright."""
    world = clip_worlds(g, next(c for c in g.j["animations"] if c["name"] == clip))[0][frame] @ bind
    m = (world[at["JOINTS_0"]] * at["WEIGHTS_0"][..., None, None]).sum(1)
    c, s = np.cos(np.radians(yaw)), np.sin(np.radians(yaw))
    m = np.array(((c, 0, s), (0, 1, 0), (-s, 0, c))) @ UP[:3, :3].T @ m[:, :3]      # y up again, as a .glb is
    n = np.einsum("ijk,ik->ij", m[:, :, :3], at["NORMAL"])
    return at | {"POSITION": (np.einsum("ijk,ik->ij", m[:, :, :3], at["POSITION"]) + m[:, :, 3]).astype(np.float32),
                 "NORMAL": (n / np.linalg.norm(n, axis=1, keepdims=True)).astype(np.float32)}


def pieces_of(body, part, names, held):
    """The kit's pieces by the name war_equipment.csv gives them: {name: (attributes, triangles)}."""
    at, f = body
    pieces = {}
    for name, starts in KIT.items():
        own = [i for i, n in enumerate(names) if n in starts or n.startswith(tuple(s for s in starts if s.endswith("_")))]
        tri = f[np.isin(part, own)]
        ids, back = np.unique(tri, return_inverse=True)
        pieces[name] = {k: at[k][ids] for k in ATTRIBUTES}, back.reshape(-1, 3)
    return dict(sorted((pieces | held).items()))


def kit(pieces, path):
    out, nodes, meshes = Buffer(), [], []
    for name, (a, tri) in pieces.items():
        attributes = {k: out.add(a[k], "VEC2" if k == "TEXCOORD_0" else "VEC3", FLOAT, ARRAY, k == "POSITION")
                      for k in ("POSITION", "NORMAL", "TEXCOORD_0")}
        meshes.append({"name": name, "primitives": [{"attributes": attributes,
                                                     "indices": out.add(tri.astype(np.uint16).ravel(), "SCALAR", 5123, ELEMENT)}]})
        nodes.append({"name": name, "mesh": len(meshes) - 1})
    out.save({"asset": {"version": "2.0", "generator": "tools/units3d/mail_soldier/install.py"}, "scene": 0,
              "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes}, path)
    return {name: len(tri) for name, (_, tri) in pieces.items()}


def main(his, textures, rig_in, gear_folder, root):
    his, units = Path(his), Path(root) / "assets/3D/units"
    arms = {arm: Glb(Path(gear_folder) / (arm + ".glb")) for arm in ARMS}
    mended(arms["infantry"])                        # the axemen's own folder mends their axe arm
    man = Glb(his / "mail_soldier.glb")
    names, bind = binds(man)
    assert names == binds(arms["infantry"])[0] == binds(arms["axemen"])[0]
    stored = man.array(man.j["skins"][0]["inverseBindMatrices"])
    at, f = mesh(man)
    at["TEXCOORD_0"] = (at["TEXCOORD_0"] * (SIZE[1] / SIZE[0], 1)).astype(np.float32)
    shared = units / "mail_soldier"
    shared.mkdir(exist_ok=True)
    print("tunic_luminance %.4f" % atlases(Path(textures), arms, his, shared))
    for arm, weapon in ARMS.items():
        held = gear(arms[arm], bind, weapon)
        mine, triangles = joined([(at, f), *held.values()])
        path = units / arm / (arm + ".glb")
        soldier(arms[arm], stored, mine, triangles, path)
        clips = same_motion(path, arms[arm])
        p = mine["POSITION"]
        print("%s: %d triangles, %d corners, %d clips as its source has them, rest height %.4f" % (arm, len(triangles), len(p), clips, np.ptp(p[:, 1])))
        if arm == "infantry":
            d = np.load(rig_in)
            assert len(d["part"]) == len(f)
            pieces = pieces_of((at, f), d["part"], [str(x) for x in d["parts"]], held)
            pieces = {k: (stood(arms[arm], bind, a, *KIT_POSE), t) for k, (a, t) in pieces.items()}
            print("kit:", kit(pieces, units / arm / (arm + "_parts.glb")))


if __name__ == "__main__":
    main(*sys.argv[1:6])
