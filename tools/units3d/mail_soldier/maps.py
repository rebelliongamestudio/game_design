"""The mail soldier, step 5: the finished maps from what `bake.py` wrote.

  python3 tools/units3d/mail_soldier/maps.py FOLDER
Writes FOLDER/mail_soldier_base.png, _mr.png (green roughness, blue metal), _n.png (OpenGL), and at the game's size
mail_soldier_mail_mask.png (where the scene's tile of rings lies) and mail_soldier_tunic_mask.png (the cloth a realm
may dye).

The import's own metal and roughness call cloth and leather half metal, and its colour has light and shadow painted in,
another in every UV island. So a texel's metal and roughness come from what its part is made of, the slow changes of
its colour are evened out, and what is left of the import is the colour's fine detail and the relief.
Values of metal are the game's (the infantry's: `GAME_METAL`, `MAIL_LIGHT`).
"""
import sys
from pathlib import Path

import cv2
import numpy as np

STEEL = np.array([0.385, 0.385, 0.380])         # sRGB of bare plate, a plain grey, since the sky already cools it
IRON = np.array([0.275, 0.270, 0.262])           # the buckles
LEATHER = np.array([0.285, 0.180, 0.120])
HOSE = np.array([0.205, 0.205, 0.175])
MAIL = np.array([0.56, 0.552, 0.532])
#        metal, roughness
KIND = {"plate": (0.45, 0.40), "buckle": (0.45, 0.42), "mail": (0.66, 0.44), "cloth": (0.0, 0.88), "hose": (0.0, 0.86),
        "leather": (0.0, 0.60), "skin": (0.0, 0.58), "cord": (0.0, 0.80)}
RELIEF = {"jacket": 1.0, "skirt": 1.0, "face": 1.0, "hand_l": 1.0, "hand_r": 1.0, "helmet": 0.35,
          "buckle": 0.9, "toggles": 0.8, "shoe_l": 1.0, "shoe_r": 1.0,
          "knee_l": 0.35, "knee_r": 0.35, "belt": 0.6, "belt_tail": 0.6}
GAME = 2048


def raster(faces, n):
    """Per texel the part (-1: none) and the place on the man."""
    part = np.full((n, n), -1, np.int16)
    where = np.zeros((n, n, 3), np.float32)
    uv = faces["uv"].astype(np.float64) * n
    uv[..., 1] = n - uv[..., 1]
    for t, p, c in zip(uv, faces["part"], faces["co"]):
        lo = np.maximum(np.floor(t.min(0)).astype(int) - 1, 0)
        hi = np.minimum(np.ceil(t.max(0)).astype(int) + 1, n)
        m = np.array([t[1] - t[0], t[2] - t[0]]).T
        det = np.linalg.det(m)
        if abs(det) < 1e-9 or (hi <= lo).any():
            continue
        y, x = np.mgrid[lo[1]:hi[1], lo[0]:hi[0]]
        q = np.stack([x + 0.5 - t[0, 0], y + 0.5 - t[0, 1]], -1) @ np.linalg.inv(m).T
        w = np.concatenate([1 - q.sum(-1, keepdims=True), q], -1)
        inside = (w > -0.02).all(-1)
        yy, xx = y[inside], x[inside]
        part[yy, xx] = p
        where[yy, xx] = w[inside] @ c
    return part, where


def spread(values, known):
    """Every texel without a value takes the nearest one's."""
    _, label = cv2.distanceTransformWithLabels((~known).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
    index = np.zeros(label.max() + 1, np.int64)
    flat = np.flatnonzero(known)
    index[label.ravel()[flat]] = flat
    return values.reshape(-1, values.shape[-1])[index[label]].reshape(values.shape)


def soft(img, known, sigma):
    """A blur that sees only the part's own texels."""
    k = known.astype(np.float32)
    w = cv2.GaussianBlur(k, (0, 0), sigma) + 1e-4
    out = cv2.GaussianBlur(img * (k[..., None] if img.ndim == 3 else k), (0, 0), sigma)
    return out / (w[..., None] if img.ndim == 3 else w)


def noise(where, metres, seed):
    """Smooth noise in space, -1 to 1: it runs on over the edges of the UV islands."""
    rng = np.random.default_rng(seed)
    grid = rng.uniform(-1, 1, (64, 64, 64)).astype(np.float32)
    q = where / metres + 100.0
    i = np.floor(q).astype(int)
    f = q - i
    f = f * f * (3 - 2 * f)
    out = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = ((f[..., 0] if dx else 1 - f[..., 0]) * (f[..., 1] if dy else 1 - f[..., 1])
                     * (f[..., 2] if dz else 1 - f[..., 2]))
                out = out + w * grid[(i[..., 0] + dx) % 64, (i[..., 1] + dy) % 64, (i[..., 2] + dz) % 64]
    return out


def main(folder):
    folder = Path(folder)
    faces = np.load(folder / "faces.npz")
    names, kinds = [str(x) for x in faces["names"]], [str(x) for x in faces["kinds"]]
    raw = cv2.imread(str(folder / "raw_base.png"), cv2.IMREAD_UNCHANGED)
    n = raw.shape[0]
    part, where = raster(faces, n)
    base = raw[..., 2::-1].astype(np.float32) / 255
    got = raw[..., 3] > 127
    nor = cv2.imread(str(folder / "raw_normal.png"), cv2.IMREAD_UNCHANGED)
    n_got = nor[..., 3] > 127
    nor = nor[..., 2::-1].astype(np.float32) / 127.5 - 1
    ao = cv2.imread(str(folder / "raw_ao.png"), cv2.IMREAD_UNCHANGED)
    # an island's edge texel is half empty and would draw a dark line along the seam
    core = cv2.erode((ao[..., 3] > 250).astype(np.uint8), np.ones((3, 3), np.uint8)) > 0
    ao = spread(ao[..., :1].astype(np.float32) / 255, core)[..., 0]
    ao = cv2.resize(ao, (n, n), interpolation=cv2.INTER_LINEAR)
    got, n_got = (cv2.erode(x.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0 for x in (got, n_got))
    out = np.zeros((n, n, 3), np.float32)
    mr = np.zeros((n, n, 3), np.float32)
    rel = np.zeros((n, n, 3), np.float32)
    rel[..., 2] = 1
    broad, fine = noise(where, 0.05, 1), noise(where, 0.006, 2)
    lum = base @ np.array([0.299, 0.587, 0.114], np.float32)
    for k, (name, kind) in enumerate(zip(names, kinds)):
        me = part == k
        if not me.any():
            continue
        ys, xs = np.flatnonzero(me.any(1)), np.flatnonzero(me.any(0))
        box = np.s_[max(ys[0] - 60, 0):ys[-1] + 60, max(xs[0] - 60, 0):xs[-1] + 60]
        m, ok, b, l = me[box], (me & got)[box], base[box], lum[box]
        z = where[box][..., 2]
        if kind == "cloth":                                      # through a pinhole the bake saw the grey lining
            lining = ok & ~((b[..., 0] > 1.22 * b[..., 1]) & (l > 0.12))
            ok &= cv2.dilate(lining.astype(np.uint8), np.ones((13, 13), np.uint8)) == 0
        bn, fn = broad[box], fine[box]
        metal, rough = KIND[kind]
        met, rgh = np.full(m.shape, metal, np.float32), rough + 0.05 * bn + 0.03 * fn
        if ok.sum() > 50 and not name.startswith(("greave", "vambrace", "hose")) and kind != "mail":
            b = spread(b, ok)
            l = b @ np.array([0.299, 0.587, 0.114], np.float32)
            mean = np.median(b[m], 0)
            slow = soft(b, m, n / 60)
            detail = np.clip((l + 0.03) / (soft(l, m, n / 170) + 0.03), 0.6, 1.5)[..., None]
        if kind in ("plate", "buckle"):
            c = (STEEL if kind == "plate" else IRON) * (1 + 0.07 * bn + 0.035 * fn)[..., None]
            if ok.sum() > 50 and not name.startswith(("greave", "vambrace")):
                c = c * detail ** 0.55
        elif kind == "mail":
            c = np.broadcast_to(MAIL, b.shape) * (1 + 0.04 * bn)[..., None]
        elif kind == "hose":
            c = HOSE * (1 + 0.10 * bn + 0.16 * fn)[..., None]
        elif kind in ("cloth", "cord"):
            even = mean * (slow / np.maximum(mean, 0.01)) ** 0.35
            if name == "skirt":
                even, detail = mean * (soft(slow, m, n / 40) / np.maximum(mean, 0.01)) ** 0.35, 1 + 0.05 * fn[..., None]
            c = even * detail ** 0.8 * (1 + 0.04 * bn)[..., None]
        elif kind == "skin":
            c = b
            if name.startswith("hand"):                          # the import's thumbs are red at the tip
                red = b[..., 0] / np.maximum(b[..., 1:].mean(-1), 0.02)
                calm = np.median(red[m & ok])
                c = b.copy()
                c[..., 1:] *= np.clip(cv2.GaussianBlur(red.astype(np.float32), (0, 0), 4) / (1.08 * calm), 1, 1.8)[..., None]
            if name == "face":                                   # the import painted the bar's steel on the nose
                tone = np.median(b[ok & (b[..., 0] > 1.25 * b[..., 2])], 0)
                cold = np.clip((b[..., 2] / np.maximum(b[..., 0], 0.02) - 0.74) / 0.12, 0, 1) * (np.abs(where[box][..., 0]) < 0.03)
                cold = cv2.GaussianBlur((cold * (z > 1.60)).astype(np.float32), (0, 0), 5)[..., None]
                glow = np.maximum(l, 0.75 * (tone @ [0.299, 0.587, 0.114]))
                c = b * (1 - cold) + cold * tone * (glow / (tone @ [0.299, 0.587, 0.114]))[..., None]
        elif name.startswith(("strap", "kneestrap")) or ok.sum() <= 50:
            c = LEATHER * (1 + 0.14 * bn + 0.10 * fn)[..., None]
        else:
            even = mean * (slow / np.maximum(mean, 0.01)) ** 0.4
            c = even * detail
            if name in ("belt", "belt_tail", "buckle"):
                c = LEATHER * (1 + 0.10 * bn)[..., None] * detail
            if name == "buckle":                                 # its frame and loop are steel
                steel = b.max(-1) - b.min(-1) < 0.10 * b.max(-1) + 0.02
                steel = cv2.GaussianBlur(steel.astype(np.float32), (0, 0), 3) > 0.55
                c = np.where(steel[..., None], IRON * detail, c)
                met, rgh = np.where(steel, 0.45, met), np.where(steel, 0.42, rgh)
        if name.startswith(("skirt", "greave")):                 # a speck where the lining touches is no shadow
            q = 61 if name == "skirt" else 15
            near = spread(ao[box][..., None], m)[..., 0]
            near = cv2.morphologyEx(near, cv2.MORPH_CLOSE, np.ones((q, q), np.uint8))
            ao[box][m] = (soft(near, m, n / 90) if name == "skirt" else near)[m]
        out[box][m] = np.clip(c, 0, 1)[m]
        mr[box][m] = np.stack([np.zeros_like(met), np.clip(rgh, 0, 1), met], -1)[m]
        if name in RELIEF:
            r = spread(nor[box], (me & n_got)[box] & (ok if kind == "cloth" else True) & (nor[box][..., 2] > 0.3)) * np.array([RELIEF[name], RELIEF[name], 1])
            if name == "skirt":                                  # the import's skirt ends under the belt
                r = soft(r.astype(np.float32), m, n / 110)      # its folds, without the steps of its surface
                r[..., :2] *= np.clip((1.005 - z) / 0.03, 0, 1)[..., None]
            rel[box][m] = (r / np.maximum(np.linalg.norm(r, axis=-1, keepdims=True), 1e-6))[m]
    full = part >= 0
    shade = np.clip(0.42 + 0.58 * np.clip(ao / 0.9, 0, 1) ** 0.8, 0, 1)
    skin = np.isin(part, [i for i, k in enumerate(kinds) if k == "skin"])
    out *= np.where(skin, np.maximum(shade, 0.72), shade)[..., None]
    out, mr, rel = (spread(x, full) for x in (out, mr, rel))
    save = lambda name, img: cv2.imwrite(str(folder / name), np.clip(np.rint(img[..., ::-1] * 255), 0, 255).astype(np.uint8))
    save("mail_soldier_base.png", out)
    save("mail_soldier_mr.png", mr)
    save("mail_soldier_n.png", rel * 0.5 + 0.5)
    grown = spread(part[..., None].astype(np.int32), full)[..., 0]
    for name, kind in (("mail", "mail"), ("tunic", "cloth")):
        own = np.isin(grown, [i for i, k in enumerate(kinds) if k == kind]).astype(np.float32)
        own = cv2.resize(own, (GAME, GAME), interpolation=cv2.INTER_AREA)
        cv2.imwrite(str(folder / ("mail_soldier_%s_mask.png" % name)), np.rint(own * 255).astype(np.uint8))


if __name__ == "__main__":
    main(sys.argv[1])
