"""The scale soldier, step 4: the finished maps from what `bake.py` wrote.

  python3 tools/units3d/scale_soldier/maps.py FOLDER
Writes FOLDER/scale_soldier_base.png, _mr.png (green roughness, blue metal), _n.png (OpenGL) and, at the game's size,
scale_soldier_tunic_mask.png (the cloth a realm may dye).

The import's metal and roughness call cloth half metal, its plate has patches of another tone, and the scales' pattern
runs on over the cloth beside them. So what a texel is made of comes from its part and, where a part is made of several
things (the coat's leather binding and the tunic under it, the helmet's lining, the bracer's straps), from its colour;
slow changes of tone are evened out; the fine detail and the relief are the import's.
"""
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import cv2
import numpy as np
from scipy.spatial import cKDTree

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "mail_soldier"))
from maps import noise, raster, soft, spread  # noqa: E402

GAME = 2048
PIT = (0.012, 0.086), (1.177, 1.2015), 0.0255  # from and to (towards his back, up) and how far below the good rows lie
#            colour (sRGB), metal, roughness, how much of the import's fine detail, of its slow changes, relief
STUFF = {"scale": ((0.290, 0.290, 0.282), 0.55, 0.42, 1.0, 0.25, 1.0), "plate": ((0.360, 0.360, 0.355), 0.45, 0.40, 0.45, 0.0, 0.35),
         "cloth": ((0.420, 0.180, 0.180), 0.0, 0.88, 0.7, 0.25, 0.9), "leather": ((0.330, 0.185, 0.115), 0.0, 0.60, 0.8, 0.3, 0.9),
         "sole": ((0.120, 0.085, 0.062), 0.0, 0.92, 0.0, 0.0, 0.3), "hose": ((0.165, 0.165, 0.155), 0.0, 0.86, 0.0, 0.0, 0.0), "linen": ((0.52, 0.47, 0.38), 0.0, 0.85, 0.8, 0.3, 0.9),
         "skin": (None, 0.0, 0.58, 1.0, 1.0, 1.0), "hair": (None, 0.0, 0.72, 1.0, 1.0, 1.0)}
MADE_OF = {"scale": ("scale", "leather", "cloth"), "plate": ("plate",), "cloth": ("cloth",), "leather": ("leather",),
           "hose": ("hose",), "bracer": ("plate", "leather", "cloth"), "skin": ("skin",), "hair": ("hair",)}
ALSO = {"helmet": ("plate", "leather"), "collar": ("cloth", "linen"), "buckle": ("leather", "plate"), "sleeve_l": ("scale", "leather"),
        "sleeve_r": ("scale", "leather"), "skirt": ("scale", "leather"),
        "shoe_l": ("plate", "sole"), "shoe_r": ("plate", "sole")}


def sorts(rgb, among, own, px):
    """Which of the things a part is made of each texel is, by its colour over a few texels."""
    r, g, b = (soft(rgb[..., i], own, px) for i in range(3))
    grey = (np.maximum(np.maximum(r, g), b) - np.minimum(np.minimum(r, g), b)) / np.maximum(np.maximum(r, g), b).clip(0.02)
    brown = (r - b) / r.clip(0.02) * ((g - b) / (r - b).clip(0.01) > 0.22)
    red = (r - g) / r.clip(0.02) * ((g - b) / (r - b).clip(0.01) <= 0.22)
    score = {"scale": 0.40 - grey, "plate": 0.40 - grey, "leather": brown - 0.40, "cloth": red - 0.40,
             "linen": 0.42 - grey}
    if "cloth" in among and "leather" not in among:
        score["cloth"] = np.maximum(red, brown) - 0.42
    return np.argmax(np.stack([score[n] for n in among]), 0)


def armpits_mended(maps, at, where):
    """The import has a stray bar and blurred scales under each armhole: that spot takes the two rows below it."""
    (y0, y1), (z0, z1), down = PIT
    for s in (1, -1):
        side = at & (where[..., 0] * s > 0.10) & (where[..., 1] > y0 - 0.02) & (where[..., 1] < y1 + 0.02)
        z = where[..., 2]
        bad = side & (where[..., 1] > y0) & (where[..., 1] < y1) & (z > z0) & (z < z1)
        good = np.argwhere(side & (z > z0 - down - 0.01) & (z < z0))
        far, near = cKDTree(where[tuple(good.T)]).query(where[bad] - np.array([0, 0, down], np.float32))
        took = tuple(good[near].T)
        for m in maps:
            m[bad] = m[took]


def main(folder):
    folder = Path(folder)
    faces = np.load(folder / "faces.npz")
    names, kinds = [str(x) for x in faces["names"]], [str(x) for x in faces["kinds"]]
    read = lambda n: cv2.imread(str(folder / n), cv2.IMREAD_UNCHANGED)
    raw, nor, ao = read("raw_base.png"), read("raw_normal.png"), read("raw_ao.png")
    n = raw.shape[0]
    part, where = raster(faces, n)
    px = n / 4096
    armpits_mended((raw, nor), part == names.index("torso"), where)
    base, got = raw[..., 2::-1].astype(np.float32) / 255, raw[..., 3] > 127
    relief, r_got = nor[..., 2::-1].astype(np.float32) / 127.5 - 1, nor[..., 3] > 127
    core = cv2.erode((ao[..., 3] > 250).astype(np.uint8), np.ones((3, 3), np.uint8)) > 0
    core = cv2.resize(core.astype(np.uint8), (n, n), interpolation=cv2.INTER_NEAREST) > 0
    ao = cv2.resize(ao[..., 0].astype(np.float32) / 255, (n, n), interpolation=cv2.INTER_LINEAR)
    got, r_got = (cv2.erode(x.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0 for x in (got, r_got))
    out, mr, rel = (np.zeros((n, n, 3), np.float32) for _ in range(3))
    rel[..., 2] = 1
    broad, fine = np.zeros((2, n, n), np.float32)
    used = part >= 0
    with ThreadPoolExecutor(2) as pool:
        broad[used], fine[used] = pool.map(lambda q: noise(where[used], *q), ((0.05, 1), (0.006, 2)))
    dyed = np.zeros((n, n), bool)
    weigh = np.array([0.299, 0.587, 0.114], np.float32)

    def one(k):                                                  # a part writes its own texels only
        name, kind = names[k], kinds[k]
        own = part == k
        if not own.any():
            return
        ys, xs = np.flatnonzero(own.any(1)), np.flatnonzero(own.any(0))
        box = np.s_[max(ys[0] - 60, 0):ys[-1] + 60, max(xs[0] - 60, 0):xs[-1] + 60]
        m, ok, b, bn, fn = own[box], (own & got)[box], base[box], broad[box], fine[box]
        height = where[box][..., 2]
        lit = m & core[box]                                      # a face too thin for the bake takes its own part's shadow
        if lit.any():
            near = spread(ao[box][..., None], lit)[..., 0]
            if kind in ("plate", "bracer"):                      # a speck where two plates touch is no shadow
                near = cv2.morphologyEx(near, cv2.MORPH_CLOSE, np.ones((45, 45), np.uint8))
            ao[box][m] = np.maximum(near, 0.62 if name.startswith("boot_") else 0)[m]
        bare = ok.sum() <= 50
        # what the bake did not reach has the part's plain colour and no relief
        plain = cv2.distanceTransform((~ok).astype(np.uint8), cv2.DIST_L2, 5) > 10 * px if not bare else np.zeros(m.shape, bool)
        if not bare:
            b = spread(b, ok)
        among = ALSO.get(name, MADE_OF[kind])
        shoe = name.startswith("shoe_")                          # its sole is the lowest 9 mm, or it flashes when he lies
        which = (height < 0.009) * 1 if shoe else sorts(b, among, m, 5 * px) if len(among) > 1 and not bare else np.zeros(m.shape, int)
        which = cv2.medianBlur(which.astype(np.uint8), 9)
        if name == "collar":                                     # linen only at the neck's edge
            which[(which == 1) & (height < 1.38)] = 0
        light = b @ weigh
        r = spread(relief[box], (own & r_got)[box] & (relief[box][..., 2] > 0.2)) if (own & r_got).any() else rel[box].copy()
        for i, stuff in enumerate(among):
            here = m & (which == i)
            if not here.any():
                continue
            colour, metal, rough, detail, slow, deep = STUFF[stuff]
            boot = name.startswith("boot_")                       # the import's inner straps are pressed into it
            detail = 0.0 if boot else detail
            if colour is None:
                c = b.copy()
                if stuff == "hair":
                    c = c * 0.9
            else:
                c = np.broadcast_to(np.array(colour, np.float32), b.shape) * (1 + 0.05 * bn + 0.025 * fn)[..., None]
                if not bare and detail:
                    low = soft(light, here, 28 * px)
                    d = np.clip((light + 0.02) / (low + 0.02), 0.35, 1.8)
                    if stuff == "cloth" and name in ("hem", "undersleeve_l", "undersleeve_r"):
                        d = soft(d, here, 5 * px)                # the scales' pattern, printed on the cloth
                    mean = np.median(light[here])
                    d = np.where(plain, 1, d)
                    c = c * (d ** detail * np.clip(low / max(mean, 0.01), 0.6, 1.5) ** slow)[..., None]
            if stuff == "hose":
                c = c * (1 + 0.16 * fn)[..., None]
            out[box][here] = np.clip(c, 0, 1)[here]
            mr[box][here] = np.stack([np.zeros_like(bn), np.clip(rough + 0.05 * bn + 0.03 * fn, 0, 1), np.full_like(bn, metal)], -1)[here]
            deep = 0.0 if boot else deep
            q = r * np.array([deep, deep, 1], np.float32)
            q = np.where(plain[..., None], np.array([0, 0, 1], np.float32), q)
            if stuff == "cloth" and name == "hem":
                q = soft(q, here, 4 * px)
            rel[box][here] = (q / np.maximum(np.linalg.norm(q, axis=-1, keepdims=True), 1e-6))[here]
            if stuff == "cloth":
                dyed[box][here] = True

    with ThreadPoolExecutor(5) as pool:
        list(pool.map(one, range(len(names))))
    full = part >= 0
    shade = np.clip(0.40 + 0.60 * np.clip(ao / 0.9, 0, 1) ** 0.8, 0, 1)
    bright = np.isin(part, [i for i, k in enumerate(kinds) if k in ("skin", "hair")])
    out *= np.where(bright, np.maximum(shade, 0.74), shade)[..., None]
    out, mr, rel = (spread(x, full) for x in (out, mr, rel))
    save = lambda name, img: cv2.imwrite(str(folder / name), np.clip(np.rint(img[..., ::-1] * 255), 0, 255).astype(np.uint8))
    save("scale_soldier_base.png", out)
    save("scale_soldier_mr.png", mr)
    save("scale_soldier_n.png", rel * 0.5 + 0.5)
    mask = cv2.resize(spread(dyed[..., None].astype(np.float32), full)[..., 0], (GAME, GAME), interpolation=cv2.INTER_AREA)
    cv2.imwrite(str(folder / "scale_soldier_tunic_mask.png"), np.rint(mask * 255).astype(np.uint8))


if __name__ == "__main__":
    main(sys.argv[1])
