"""The militiaman's game files: the archer's man with the infantry's sword and shield, in the infantry's own .glb.

  python3 tools/units3d/militia_cloth/game_files.py FIT.npz HOOD.npz MAIL ARCHERS GEAR OUT_FOLDER
FIT.npz is `fit.py`'s, HOOD.npz `hood.py`'s, MAIL the repository's assets/3D/units/mail_soldier, whose steel the hood has, ARCHERS the repository's assets/3D/units/archers, GEAR the folder with the infantry's file from
`infantry_arp/` (body, sword and shield) and its atlases. Skeleton, rest pose, bind matrices and clips are the infantry's
byte for byte, and checked to be so, before `clips.py` mends the sword arm. The atlas is the archers' with the infantry's strip of sword and shield
in place of bow and quiver: both have the body in the same corner and the gear in the same strip. The mask of the
realm's colour is the archers'; the mask of the mail says where the scene's tile of rings lies (`infantry_arp/mail_maps.py`).
"""
import json
import shutil
import sys
from pathlib import Path

import cv2
import numpy as np

import fit
import export                                   # mail_soldier's: `fit` puts its folder on the path
from clips import mended
from glb import UP, Glb

UNIT = "militia"
STRIP, TOP = 0.75, 0.25                         # the gear's strip begins here; above the body lay the arrow
FACE, HELMET = 2, 3                             # the import's parts
JAW = 1.512                                     # below this the face is throat
STEEL = 0.60                                    # how light his helmet is beside the archers'
QUILT = 0.35                                    # how much deeper the quilting's lines are
EMPTY = {"": (0, 0, 0), "_mr": (0, 0, 0), "_n": (255, 128, 128)}


def body(d, hood, joints):
    """His corners, those alike made one, and his triangles."""
    w, f = d["weights"], d["f"]
    turn = np.einsum("ij,jkl->ikl", w, (d["guard_bones"] @ np.linalg.inv(d["rest"]) @ d["carry"])[:, :3, :3])
    n = np.einsum("ihjk,ihk->ihj", np.linalg.inv(turn).transpose(0, 2, 1)[f], d["normal"])
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    face = lambda x: (x * (-1, -1, 1)) @ UP[:3, :3]              # the half turn, then z up to y up
    v = f.ravel()
    order = np.argsort(-w, axis=1)[:, :4]
    share = np.take_along_axis(w, order, 1)
    to = np.array([joints.index(fit.node(b)) for b in d["bones"]])
    uv = d["uv"].reshape(-1, 2) * STRIP
    rings = np.zeros_like(d["uv"])                               # what is no mail holds one point of the rings' map
    rings[d["part"] == fit.HOOD] = hood
    rings = rings.reshape(-1, 2)
    rows = np.c_[face(d["guard"])[v], face(n.reshape(-1, 3)), uv[:, 0], 1 - uv[:, 1], rings[:, 0], 1 - rings[:, 1],
                 share[v]].astype(np.float32)
    bone = np.where(share > 0, to[order], 0)[v].astype(np.uint8)
    _, first, back = np.unique(np.c_[v, np.round(rows[:, 3:10], 4)], axis=0, return_index=True, return_inverse=True)
    rows, bone = rows[first], bone[first]
    return {"POSITION": rows[:, :3], "NORMAL": rows[:, 3:6], "TEXCOORD_0": rows[:, 6:8],
            "TEXCOORD_1": rows[:, 8:10], "JOINTS_0": bone, "WEIGHTS_0": rows[:, 10:14]}, back.ravel()


def gear(g, joints, names):
    """The infantry's sword and shield as they lie in his file."""
    p = g.j["meshes"][0]["primitives"][0]
    of = {n: g.array(p["attributes"][n]) for n in names}
    sockets = [joints.index("cc_weapon" + s) for s in (".l", ".r")]
    own = np.where(np.isin(of["JOINTS_0"], sockets), of["WEIGHTS_0"], 0).sum(1) > 0.5
    f = g.array(p["indices"]).reshape(-1, 3)
    f = f[own[f].all(1)]
    ids, back = np.unique(f, return_inverse=True)
    assert of["TEXCOORD_0"][ids, 0].min() >= STRIP - 1e-6
    return {n: x[ids] for n, x in of.items()}, back.ravel()


def atlas(archers, held, mail, suffix, d):
    img = cv2.imread(str(archers / ("archers_archers_atlas%s.jpg" % suffix)))
    strip = cv2.imread(str(held / ("infantry_infantry_atlas%s.jpg" % suffix)))
    size = img.shape[0]
    if suffix == "":
        img = throat(d, steel(d, quilting(cloth_over_black(d, img), archers)))
    img = under_the_rings(d, img, mail, suffix)
    img[:int(size * TOP)] = EMPTY[suffix]
    img[:, int(size * STRIP):] = strip[:, int(size * STRIP):]
    return cv2.imencode(".jpg", img, [cv2.IMWRITE_JPEG_QUALITY, 95])[1].tobytes()


def drawn(d, faces, size):
    """The texels of these triangles."""
    px = np.stack([d["uv"][..., 0] * STRIP, 1 - d["uv"][..., 1] * STRIP], -1) * size
    out = np.zeros((size, size), np.uint8)
    for t in px[faces]:
        cv2.fillConvexPoly(out, np.round(t).astype(np.int32), 255)
    return out


def cloth_over_black(d, img):
    """The import has the sleeves' heads and the coat's armholes black, for they lay under the hood and in the sleeves;
    here the arm brings them out, so they take the cloth's own colour."""
    size = img.shape[0]
    at = d["v"][d["f"]].mean(1)
    sleeve, reach = np.isin(d["part"], fit.SLEEVES), np.abs(at[:, 0])
    armhole = (d["part"] == fit.COAT) & (reach > 0.150) & (np.abs(at[:, 1] - 0.045) < 0.095) & (np.abs(at[:, 2] - 1.355) < 0.125)
    hidden = cv2.dilate(drawn(d, sleeve & (reach < 0.42) | armhole, size), np.ones((5, 5), np.uint8)) > 0
    lab = cv2.cvtColor(img, cv2.COLOR_BGR2LAB).astype(np.float32)
    cloth = np.median(lab[drawn(d, sleeve & (reach > 0.42), size) > 0], axis=0)
    dark = np.clip((cloth[0] * 0.86 - lab[..., 0]) / (cloth[0] * 0.25), 0, 1) * hidden
    dark = cv2.GaussianBlur(dark.astype(np.float32), (0, 0), 1.5)[..., None] * hidden[..., None]
    lab = lab * (1 - dark) + (cloth * (0.86, 1, 1)) * dark
    # the shoulder in the armhole and its rim, and the strap's painted shadow on the hip, are pieces of the coat's back
    out = np.hypot((at[:, 1] - fit.ARMHOLE[0]) / fit.ARMHOLE[2], (at[:, 2] - fit.ARMHOLE[1]) / fit.ARMHOLE[3])
    ball = drawn(d, (d["part"] == fit.COAT) & (reach > 0.150) & (out < 1.25), size) > 0
    hip = drawn(d, (d["part"] == fit.COAT) & (at[:, 0] > 0.05) & (at[:, 2] > 0.86) & (at[:, 2] < 1.04), size) > 0
    hip &= lab[..., 0] < cloth[0] * 0.55
    new = cv2.dilate((ball | hip).astype(np.uint8), np.ones((7, 7), np.uint8)).astype(np.float32)
    new = cv2.GaussianBlur(new, (0, 0), 1.5)[..., None]
    lab = lab * (1 - new) + pieced(d, lab) * (0.9, 1, 1) * new
    return cv2.cvtColor(np.clip(lab, 0, 255).astype(np.uint8), cv2.COLOR_LAB2BGR)


def pieced(d, img):
    """The largest clean square of the coat's back, laid side by side over the whole atlas."""
    at = d["v"][d["f"]].mean(1)
    back = drawn(d, (d["part"] == fit.COAT) & (at[:, 1] > 0.08) & (at[:, 2] > 1.13) & (at[:, 2] < 1.32), img.shape[0])
    room = cv2.distanceTransform(cv2.copyMakeBorder(back, 1, 1, 1, 1, cv2.BORDER_CONSTANT), cv2.DIST_C, 3)[1:-1, 1:-1]
    y, x = np.unravel_index(room.argmax(), room.shape)
    r = int(room[y, x]) - 2
    tile = img[y - r:y + r, x - r:x + r]
    tile = np.concatenate([tile, tile[:, ::-1]], 1)              # mirrored, so that no seam shows
    tile = np.concatenate([tile, tile[::-1]], 0)
    n = img.shape[0] // len(tile) + 1
    return np.tile(tile, (n, n, 1))[:img.shape[0], :img.shape[0]]


def mail_mask(d, size):
    """Where the hood lies on the atlas, a little over its edges."""
    own = cv2.dilate(drawn(d, d["part"] == fit.HOOD, size), np.ones((5, 5), np.uint8))
    return np.where(drawn(d, d["part"] != fit.HOOD, size) > 0, 0, own)


def under_the_rings(d, img, mail, suffix):
    """The hood plain and even under the tile, which brings colour and relief of every ring: the mail soldier's steel."""
    own = mail_mask(d, img.shape[0]) > 0
    if suffix == "_n":
        img[own] = EMPTY[suffix]
        return img
    his = cv2.imread(str(mail / ("mail_soldier_atlas%s.jpg" % suffix)))
    img[own] = np.median(his[cv2.imread(str(mail / "mail_soldier_mail_mask.png"), 0) > 250], axis=0)
    return img


def quilting(img, archers):
    """The quilting's lines deeper, so that they are still seen from the map's height."""
    mask = cv2.imread(str(archers / "archers_tunic_mask.png"), 0)[..., None] / 255.0
    lab = cv2.cvtColor(img, cv2.COLOR_BGR2LAB).astype(np.float32)
    light = lab[..., :1]
    even = lambda x: cv2.GaussianBlur(x.astype(np.float32), (0, 0), 14)[..., None]
    around = even(light * mask) / np.maximum(even(mask), 1e-3)     # beside a piece of cloth the atlas is black
    lab[..., :1] = light + np.minimum(light - around, 0) * QUILT * mask
    return cv2.cvtColor(np.clip(lab, 0, 255).astype(np.uint8), cv2.COLOR_LAB2BGR)


def steel(d, img):
    """The helmet a grey in the mail's family (the map's sun warms it): the archers' is so light that it reads as chalk."""
    own = cv2.GaussianBlur(cv2.dilate(drawn(d, d["part"] == HELMET, img.shape[0]), np.ones((3, 3), np.uint8)), (0, 0), 1)
    own = own[..., None] / 255.0
    lab = cv2.cvtColor(img, cv2.COLOR_BGR2LAB).astype(np.float32)
    mean = np.median(lab[own[..., 0] > 0.5], axis=0)
    new = (lab - mean) * (1.35, 1, 1) + (mean[0] * STEEL, 128, 128.5)
    lab = lab * (1 - own) + new * own
    return cv2.cvtColor(np.clip(lab, 0, 255).astype(np.uint8), cv2.COLOR_LAB2BGR)


def throat(d, img):
    """Skin under the jaw: the import has it as dark as the beard, and a head thrown back showed a brown board."""
    size, at = img.shape[0], d["v"][d["f"]].mean(1)
    face = d["part"] == FACE
    own = drawn(d, face & (at[:, 2] < JAW), size)
    soft = cv2.GaussianBlur(own, (0, 0), 3)[..., None] / 255.0
    lab = cv2.cvtColor(img, cv2.COLOR_BGR2LAB).astype(np.float32)
    skin = np.median(lab[drawn(d, face & (at[:, 2] > 1.58) & (at[:, 2] < 1.64) & (at[:, 1] < -0.04), size) > 0], axis=0)
    dark = np.clip((skin[0] * 0.85 - lab[..., :1]) / (skin[0] * 0.2), 0, 1) * soft
    lab = lab * (1 - dark) + (skin * (0.85, 1, 1)) * dark
    return cv2.cvtColor(np.clip(lab, 0, 255).astype(np.uint8), cv2.COLOR_LAB2BGR)


def new_keys(g, before, sampler):
    view = g.j["bufferViews"][g.j["accessors"][sampler["output"]]["bufferView"]]
    at = slice(view["byteOffset"], view["byteOffset"] + view["byteLength"])
    return g.b[at] != before[at]


def main(fitted, hood, mail, archers, held, out):
    mail, archers, held, out = Path(mail), Path(archers), Path(held), Path(out)
    out.mkdir(parents=True, exist_ok=True)
    d, infantry = np.load(fitted), held / "infantry.glb"
    g = Glb(infantry)
    joints = [g.j["nodes"][i]["name"] for i in g.j["skins"][0]["joints"]]
    man, his = body(d, np.load(hood)["uv"], joints)
    arms, theirs = gear(g, joints, man)
    corners = {n: np.concatenate([x, arms[n].astype(x.dtype)]) for n, x in man.items()}
    triangles = np.concatenate([his, theirs + len(man["POSITION"])])
    assert len(corners["POSITION"]) < 65536
    export.UNIT = UNIT
    images = {s: atlas(archers, held, mail, s, d) for s in ("_n", "", "_mr")}     # the order of the infantry's file
    assert [i["name"].removeprefix("infantry_atlas") for i in g.j["images"]] == list(images)
    for s, data in images.items():
        (out / ("%s_%s_atlas%s.jpg" % (UNIT, UNIT, s))).write_bytes(data)
    file = out / (UNIT + ".glb")
    export.write(g, corners, triangles.astype(np.uint16), images, file)
    clips, tracks = export.same_motion(file, infantry)
    before = g.b
    mended(g)
    changed = [c["name"] for c in g.j["animations"] if any(new_keys(g, before, s) for s in c["samplers"])]
    export.write(g, corners, triangles.astype(np.uint16), images, file)
    shutil.copyfile(archers / "archers_tunic_mask.png", out / (UNIT + "_tunic_mask.png"))
    size = cv2.imdecode(np.frombuffer(images[""], np.uint8), 0).shape[0]
    cv2.imwrite(str(out / (UNIT + "_mail_mask.png")), mail_mask(d, size))
    print(json.dumps({"triangles": len(triangles) // 3, "of them sword and shield": len(theirs) // 3,
                      "corners": len(corners["POSITION"]), "clips": clips, "tracks": tracks, "sword arm mended in": changed}))


if __name__ == "__main__":
    main(*sys.argv[1:7])
