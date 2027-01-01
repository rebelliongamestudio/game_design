"""Step 4 for both men: the finished maps from what `surface.py` baked.

  python3 tools/units3d/lamellar_leather/maps.py lamellar|leather FOLDER
Writes FOLDER/<name>_soldier_base.png, _mr.png (green roughness, blue metal), _n.png (OpenGL) and _tunic_mask.png (the
cloth a realm may dye), by the mail soldier's rules (`mail_soldier/maps.py`): metal and roughness come from what a texel
is made of, the import's painted light is evened out, its fine detail and relief stay. Here one part can hold several
stuffs, steel, cord and leather; they are told apart by the import's colour and, at the neck, by the place.
"""
import importlib.util
import sys
from pathlib import Path

import cv2
import numpy as np
from scipy.spatial import cKDTree

from shapes import JAW, LIFT, NECK, STEEP, THROAT

HERE = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("mail_maps", HERE.parent / "mail_soldier" / "maps.py")
mm = importlib.util.module_from_spec(spec)
spec.loader.exec_module(mm)
raster, spread, soft, noise = mm.raster, mm.spread, mm.soft, mm.noise

GREY = np.array([0.299, 0.587, 0.114])
LAMES = np.array([0.250, 0.256, 0.262])
CORD = np.array([0.60, 0.53, 0.41])
THREAD = np.array([0.47, 0.38, 0.26])
CLOTH = {"lamellar": np.array([0.395, 0.172, 0.184]), "leather": np.array([0.420, 0.212, 0.208])}         # the three views' cloth
TONE = {"lamellar": {"hose": (0.200, 0.128, 0.082), "leather": (0.315, 0.185, 0.115)},
        "leather": {"hose": (0.345, 0.300, 0.225), "leather": (0.300, 0.175, 0.110)}}
#        metal, roughness
STUFF = {"steel": (0.45, 0.40), "iron": (0.45, 0.42), "lames": (0.45, 0.42), "cord": (0.0, 0.82), "cloth": (0.0, 0.88), "hose": (0.0, 0.86),
         "leather": (0.0, 0.60), "skin": (0.0, 0.58), "hair": (0.0, 0.78), "linen": (0.0, 0.85)}
RELIEF = {"helmet": 0.35, "greave": 0.0, "hose": 0.5, "buckle": 0.0, "strap": 0.0, "armstrap": 0.0, "kneestrap": 0.0, "belt": 0.6, "splint": 0.25}
HOLE = ((57, 57, 60, 70, 80, 90, 100, 110, 118, 123, 126, 126, 123, 118, 110, 100, 90, 80, 70, 60, 57),
        (1.348, 1.345, 1.325, 1.299, 1.283, 1.277, 1.284, 1.299, 1.320, 1.338, 1.354, 1.358, 1.364, 1.376, 1.393, 1.396, 1.386, 1.380, 1.373, 1.362, 1.348))


def unrolled(where):
    """The angle from the front, in degrees, and the height as `body.ray` counts it."""
    x, y, z = where[..., 0], where[..., 1] - 0.015, where[..., 2]
    climb = np.arctan2(z - LIFT, np.hypot(x, y))
    return np.degrees(np.arctan2(x, -y)), np.where(z > LIFT, LIFT + climb / STEEP, z)


def stitches(a, h):
    """The whip stitches of the leather's neck and armholes, as fine as in front: 1 on a thread."""
    flat = lambda a, h: np.stack([a * 0.0031, np.where(h > LIFT, LIFT + (h - LIFT) * 1.7, h)], -1)
    out = np.zeros(a.shape, np.float32)
    side = np.abs(a)
    for at, line in (NECK["leather"], HOLE):
        p = flat(np.array(at, float), np.array(line))
        s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))])
        t = np.arange(0, s[-1], 0.0004)
        fine = np.stack([np.interp(t, s, p[:, k]) for k in (0, 1)], -1)
        d, i = cKDTree(fine).query(flat(side, h))
        place = t[i] + 0.15 * d                                # a little aslant
        k = np.floor(place / 0.0135)
        long = 0.0085 + 0.0035 * np.sin(k * 12.9)
        off = np.abs(place - (k + 0.5) * 0.0135)
        out = np.maximum(out, np.clip((0.0012 - off) / 0.0005, 0, 1) * np.clip((long - d) / 0.001, 0, 1))
    return out


def main(man, folder):
    folder = Path(folder)
    faces = np.load(folder / "faces.npz")
    names, kinds = [str(x) for x in faces["names"]], [str(x) for x in faces["kinds"]]
    raw = cv2.imread(str(folder / "raw_base.png"), cv2.IMREAD_UNCHANGED)
    n = raw.shape[0]
    kept = folder / "texels.npz"                                # slow to find, and the same as long as the mesh is
    if kept.exists() and kept.stat().st_mtime > (folder / "faces.npz").stat().st_mtime:
        part, where = (np.load(kept)[q] for q in ("part", "where"))
    else:
        part, where = raster(faces, n)
        np.savez(kept, part=part, where=where)
    erode = lambda x: cv2.erode(x.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0
    base, got = raw[..., 2::-1].astype(np.float32) / 255, erode(raw[..., 3] > 127)
    nor = cv2.imread(str(folder / "raw_normal.png"), cv2.IMREAD_UNCHANGED)
    n_got = erode(nor[..., 3] > 127)
    nor = nor[..., 2::-1].astype(np.float32) / 127.5 - 1
    ao = cv2.imread(str(folder / "raw_ao.png"), cv2.IMREAD_UNCHANGED)
    ao = spread(ao[..., :1].astype(np.float32) / 255, erode(ao[..., 3] > 250))[..., 0]
    ao = cv2.resize(ao, (n, n), interpolation=cv2.INTER_LINEAR)
    out, mr, rel, dye = np.zeros((n, n, 3), np.float32), np.zeros((n, n, 3), np.float32), np.zeros((n, n, 3), np.float32), np.zeros((n, n), np.float32)
    rel[..., 2] = 1
    broad, fine = noise(where, 0.05, 1), noise(where, 0.006, 2)
    tone = {k: np.array(v) for k, v in TONE[man].items()}
    for k, (name, kind) in enumerate(zip(names, kinds)):
        me = part == k
        if not me.any():
            continue
        ys, xs = np.flatnonzero(me.any(1)), np.flatnonzero(me.any(0))
        box = np.s_[max(ys[0] - 60, 0):ys[-1] + 60, max(xs[0] - 60, 0):xs[-1] + 60]
        m, ok, b, at = me[box], (me & got)[box], base[box], where[box]
        bn, fn = broad[box], fine[box]
        r_, g_, b_ = b[..., 0], b[..., 1], b[..., 2]
        l = b @ GREY
        red = (r_ > 1.5 * g_) & (np.abs(g_ - b_) < 0.35 * r_) & (b_ > 0.75 * g_) & (l > 0.08)
        brown = (r_ > 1.35 * b_) & (b_ < 0.8 * g_)
        bad = np.zeros(m.shape, bool)
        a, h = unrolled(at)
        if kind == "cloth":
            bad = ~red
        elif kind == "jerkin":
            bad = red | (l > 0.48)
        elif kind in ("lames",) or name.startswith("guard"):
            bad = red
        elif name.startswith(("belt", "strap", "armstrap")):
            bad = red | (l > 0.45)
        elif name.startswith(("vambrace", "knee")):
            bad = red
        elif kind == "collar":
            bad = brown & (l < 0.30)                            # the strap of the helmet, and the cuirass's edge
        elif kind in ("head", "skin"):
            bad = red & (l < 0.28) | (l < 0.03)
            if name == "head":                                  # specks of strap and collar on the bare throat
                y = at[..., 1]
                throat = at[..., 2] < np.interp(y, *JAW[man])
                good = l > 0.34
                hue = r_ / np.maximum(g_, 0.02)
                if (throat & ok & good).any():                  # cloth painted on the skin's edge
                    good &= hue < 1.12 * np.median(hue[throat & ok & good])
                bad |= throat & (y > -0.07) & ~good | (at[..., 2] < np.interp(y, *THROAT[man]) + 0.003)
        bad = cv2.dilate((bad & ok).astype(np.uint8), np.ones((9, 9) if kind == "cloth" else (3, 3), np.uint8)) > 0
        ok = ok & ~bad
        baked = ok.sum() > 50
        detail, slow, mean = np.ones((*m.shape, 1), np.float32), b, tone["leather"]
        if baked:
            b = spread(b, ok)
            l = b @ GREY
            mean = np.median(b[m], 0)
            slow = soft(b, m, n / 60)
            detail = np.clip((l + 0.03) / (soft(l, m, n / 170) + 0.03), 0.55, 1.6)[..., None]
        stuff = {"plate": "steel", "buckle": "iron"}.get(kind, kind)
        metal, rough = np.full(m.shape, STUFF.get(stuff, STUFF["leather"])[0], np.float32), np.full(m.shape, STUFF.get(stuff, STUFF["leather"])[1], np.float32)
        wear = (1 + 0.10 * bn + 0.05 * fn)[..., None]
        flat_ = np.zeros(m.shape, np.float32)                   # where the import's relief is not wanted

        def put(mask, colour, what):
            nonlocal c
            w = cv2.GaussianBlur(mask.astype(np.float32), (0, 0), 1.0)[..., None]
            c = c * (1 - w) + colour * w
            metal[mask], rough[mask] = STUFF[what]

        if kind == "lames" or name.startswith("guard"):
            c = LAMES * (1 + 0.08 * bn)[..., None] * detail ** 1.1
            metal[:], rough[:] = STUFF["lames"]
            cord = cv2.morphologyEx(((l > 0.40) & (r_ + 0 > 0)).astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)) > 0
            cord &= b[..., 0] > 1.10 * b[..., 2]
            rim = (h > np.interp(np.abs(a), *NECK["lamellar"]) - 0.0162) if kind == "lames" else np.zeros(m.shape, bool)
            cord &= ~rim | ((l > 0.52) & (np.abs(a) < 90))
            skin_ = (b[..., 0] > 1.45 * b[..., 2]) & (l < 0.40)
            put((rim & ~cord) | (skin_ & (h > 1.37) & (kind == "lames")), tone["leather"] * 1.15 * wear * detail ** 0.6, "leather")
            put(cord, CORD * np.clip(l / 0.66, 0.55, 1.2)[..., None], "cord")
        elif kind in ("plate", "buckle", "steel"):
            c = (mm.STEEL * (0.6 if kind == "buckle" else 1)) * (1 + 0.08 * bn + 0.04 * fn)[..., None]
            metal[:], rough[:] = STUFF["iron" if kind == "buckle" else "steel"]
            rough += 0.05 * bn
            if name == "helmet" and baked:
                c = c * np.clip(detail, 0.8, 1.2) ** 0.5
        elif kind == "hose":
            c = tone["hose"] * (1 + 0.05 * bn + 0.05 * fn)[..., None] * detail ** 0.8
        elif kind == "cloth":
            c = 1.04 * CLOTH[man] * (slow / np.maximum(mean, 0.01)) ** 0.25 * detail ** 0.9 * (1 + 0.06 * bn)[..., None]
            dye[box][m] = 1
        elif kind == "collar":
            linen = (l > 0.36) & (b[..., 0] < 1.5 * b[..., 2] + 0.05)
            linen = cv2.morphologyEx(linen.astype(np.uint8), cv2.MORPH_OPEN, np.ones((5, 5), np.uint8)) > 0
            linen &= (np.abs(a) < 14) | (man == "leather")
            c = CLOTH[man] * np.clip(detail, 0.7, 1.25) ** 0.9 * (1 + 0.06 * bn)[..., None]
            rough[:] = STUFF["cloth"][1]
            put(linen, np.array([0.56, 0.51, 0.42]) * np.clip(detail, 0.75, 1.2), "linen")
            dye[box][m] = np.where(linen, 0, 1)[m]
        elif kind in ("head", "skin"):
            c = b.copy()
            glow = soft(l, m, n / 120)
            c *= np.clip(1.12 * glow / np.maximum(l, 0.02), 0, 1)[..., None] ** 0.8      # painted highlights
            if name.startswith("hand"):                         # the import's thumbs are red at the tip
                red_ = b[..., 0] / np.maximum(b[..., 1:].mean(-1), 0.02)
                calm = np.median(red_[m & ok])
                c[..., 1:] *= np.clip(cv2.GaussianBlur(red_.astype(np.float32), (0, 0), 4) / (1.08 * calm), 1, 1.8)[..., None]
            else:
                hair = (l < 0.36) & (b[..., 0] > 1.3 * b[..., 2])
                metal[:], rough[:] = STUFF["skin"]
                rough[hair] = STUFF["hair"][1]
            if name == "neck":                                  # behind the strap, nothing to read
                c = np.array([0.52, 0.36, 0.29]) * (1 + 0.03 * bn)[..., None]
            # the skin that is made, in the collar and the sleeve, and a little beyond: one calm tone of his own
            past = (at[..., 2] - np.interp(at[..., 1], *THROAT[man])) / 0.016 if name == "head" else (np.abs(at[..., 0]) - 0.716) / 0.020
            edge = m & ok & (name != "neck") & (past > 0.2) & (past < 2.0) & (l > 0.34)
            w = (1 - np.clip(past, 0, 1))[..., None] * ((at[..., 1] > -0.085) | (name != "head"))[..., None]
            c = c if name == "neck" else c * (1 - w) + np.median(c[edge], 0) * (1 + 0.03 * bn)[..., None] * w
        elif kind == "jerkin":
            thread = (l > 1.28 * soft(l, m, n / 130)) & (at[..., 1] > 0.02) & (h > 1.30)
            thread = cv2.dilate(thread.astype(np.uint8), np.ones((11, 11), np.uint8)) > 0
            if thread.any():                                    # the import's heavy threads behind go, fine ones are sewn
                b = spread(b, m & ~thread)
                b = np.where(thread[..., None], soft(b.astype(np.float32), m, 9), b)
                l = b @ GREY
                slow = soft(b, m, n / 60)
                detail = np.clip((l + 0.03) / (soft(l, m, n / 170) + 0.03), 0.6, 1.5)[..., None]
                flat_ = thread.astype(np.float32)
            c = (0.45 * mean + 0.55 * tone["leather"] * 1.1) * (slow / np.maximum(mean, 0.01)) ** 0.45 * detail * (1 + 0.10 * bn + 0.05 * fn)[..., None]
            c = np.maximum(c, 0.42 * tone["leather"])           # the slit under the side's lacing is no hole
            w = (stitches(a, h) * (at[..., 1] > 0.02) * (h > 1.29))[..., None]
            c = c * (1 - w) + THREAD * w
        else:                                                   # leather
            if baked:
                own = mean if not name.startswith(("knee_l", "belt")) else tone["leather"] * (1.25 if name.startswith("knee") else 1.0)
                c = (0.6 * own + 0.4 * tone["leather"]) * (slow / np.maximum(mean, 0.01)) ** 0.4 * detail * (1 + 0.08 * bn)[..., None]
                if name.startswith("boot"):
                    rope = (l > 0.25) & (b[..., 0] < 1.75 * b[..., 2])
                    put(cv2.morphologyEx(rope.astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)) > 0, THREAD * 0.85 * detail, "cord")
            else:
                c = tone["leather"] * (1 + 0.14 * bn + 0.10 * fn)[..., None]
        shadow = ao[box]
        if name in ("skirt",) or name.startswith("greave"):     # a speck where the lining touches is no shadow
            q = 61 if name == "skirt" else 15
            near = spread(shadow[..., None], m)[..., 0]
            near = cv2.morphologyEx(near, cv2.MORPH_CLOSE, np.ones((q, q), np.uint8))
            ao[box][m] = (soft(near, m, n / 90) if name == "skirt" else near)[m]
        out[box][m] = np.clip(c, 0, 1)[m]
        mr[box][m] = np.stack([np.zeros_like(metal), np.clip(rough + 0.03 * fn, 0, 1), metal], -1)[m]
        s = next((v for q, v in RELIEF.items() if name.startswith(q)), 1.0)
        if s and baked:
            fit = (me & n_got)[box] & ok & (nor[box][..., 2] > 0.35) & (flat_ < 0.5)
            r = spread(nor[box], fit) if fit.sum() > 50 else np.broadcast_to(np.float32([0, 0, 1]), (*m.shape, 3)).copy()
            gone = soft((m & ~fit).astype(np.float32), m, 3)[..., None]          # no relief where it had to be made up
            r = r * np.array([s, s, 1]) * (1 - gone) + np.array([0, 0, 1.0]) * gone
            rel[box][m] = (r / np.maximum(np.linalg.norm(r, axis=-1, keepdims=True), 1e-6))[m]
    full = part >= 0
    shade = np.clip(0.42 + 0.58 * np.clip(ao / 0.9, 0, 1) ** 0.8, 0, 1)
    shade = np.where(np.isin(part, [i for i, q in enumerate(names) if q.startswith(("sleeve", "cuirass", "collar", "vambrace", "guard"))]),
                     np.maximum(shade, 0.70), shade)            # he lifts his arms: the armpit is not always dark
    skin = np.isin(part, [i for i, k in enumerate(kinds) if k in ("skin", "head")])
    out *= np.where(skin, np.maximum(shade, 0.72), shade)[..., None]
    out, mr, rel = (spread(x, full) for x in (out, mr, rel))
    dye = spread(dye[..., None], full)[..., 0]
    save = lambda suffix, img: cv2.imwrite(str(folder / (man + "_soldier" + suffix)), np.clip(np.rint(img[..., ::-1] * 255), 0, 255).astype(np.uint8))
    save("_base.png", out), save("_mr.png", mr), save("_n.png", rel * 0.5 + 0.5)
    dye = cv2.resize(dye, (mm.GAME, mm.GAME), interpolation=cv2.INTER_AREA)
    cv2.imwrite(str(folder / (man + "_soldier_tunic_mask.png")), np.rint(dye * 255).astype(np.uint8))


if __name__ == "__main__":
    main(*sys.argv[1:3])
