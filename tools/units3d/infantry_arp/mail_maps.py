"""The mail of the foot soldiers, drawn as rings: a repeating tile of linked rings and the mask of where it lies.

  python3 tools/units3d/infantry_arp/mail_maps.py TEXTURES UNITS
TEXTURES is the infantry source's folder of maps (`body_class.npy`, `body_base.png`), UNITS `assets/3D/units`.
Writes into UNITS/infantry infantry_mail_rings.png (what the rings do to the colour under them: 1 on a wire's crown, dark between),
infantry_mail_rings_n.png (their relief, OpenGL) and infantry_mail_mask.png (where the body's classes say mail, in the game atlas), and
UNITS/axemen/axemen_tunic_mask.png, the infantry's dye mask without the specks it has in the mail: the realm's colour
would show between the rings.
The tile lies on the body's second UV map (mail_uv.py), whose unit is a metre: the scene's material repeats it
`1 / TILE_M` times a metre. Mail is woven four in one: rows of rings, each row leaning the other way, every ring
through two of the row above and two of the row below.
"""
import sys
from pathlib import Path

import cv2
import numpy as np

SIZE, COLS, ROWS = 512, 10, 14            # texels a side, rings across, rows down (even)
RING_M = 0.0155                           # metres from ring to ring along a row: half as large again as real mail, to be seen
TILE_M = RING_M * COLS
OUTER, WIRE, LEAN = 0.71, 0.125, 31.0      # a ring's outer radius and its wire's, in ring spacings; degrees it leans
FINE = 4                                  # drawn this much finer, then brought down
ATLAS, BODY = 2048, (0, 0, 1536, 1536)    # the game atlas and the body's place in it (x, y from below, w, h)
MAIL = (2, 7)                             # the classes that are mail, and the dark between its rings
BLOT = 40000                              # texels of the body's map the largest dark blot in the mail has


def heights():
    """The tile's relief, in ring spacings above the lowest wire's middle, and each texel's ring's own shade."""
    n = SIZE * FINE
    ys, xs = np.mgrid[0:n, 0:n].astype(np.float32)
    x, y = (xs + 0.5) * COLS / n, (ys + 0.5) * COLS / n          # one ring spacing is 1 both ways
    down = COLS / ROWS
    mid, out = OUTER - WIRE, np.full((n, n), -9.0, np.float32)
    slope = np.tan(np.radians(LEAN))
    own, tone = np.ones_like(out), np.random.default_rng(7).uniform(0.78, 1.0, (ROWS, COLS))   # no two rings as bright
    for j in range(ROWS):
        lean = slope if j % 2 == 0 else -slope
        for i in range(COLS):
            dx = (x - (i + 0.5 * (j % 2)) - 0.5 + COLS / 2) % COLS - COLS / 2
            dy = (y - (j + 0.5) * down + COLS / 2) % COLS - COLS / 2
            r = np.hypot(dx * np.sqrt(1 + slope * slope) * 0.92, dy)
            lift = WIRE ** 2 - (r - mid) ** 2
            high = np.where(lift > 0, np.sqrt(np.maximum(lift, 0)) + dx * lean, -9.0)
            own = np.where(high > out, tone[j, i], own)
            out = np.maximum(out, high)
    return out, own


def rings():
    """The tile: its colour share (0..1) and its relief as an OpenGL normal map, both SIZE square."""
    h, own = heights()
    top, low = h.max(), h[h > -8].min()
    solid = h > -8
    h = np.where(solid, h, low - 0.15)
    wrap = lambda a, s: cv2.GaussianBlur(np.pad(a, 64, mode="wrap"), (0, 0), s)[64:-64, 64:-64]
    small = lambda a: a.reshape(SIZE, FINE, SIZE, FINE, -1).mean((1, 3)).squeeze()
    px = SIZE * FINE / COLS                                      # fine texels a ring spacing
    open_ = np.clip(0.55 + (h - wrap(h, 0.12 * px)) / 0.30, 0, 1)     # what stands over its surroundings gets the sky
    shade = np.where(solid, (0.22 + 0.78 * open_ * (0.62 + 0.38 * (h - low) / (top - low))) * own, 0.10)
    s = wrap(h, 0.02 * px)
    gx = (np.roll(s, -1, 1) - np.roll(s, 1, 1)) * px / 2
    gy = (np.roll(s, -1, 0) - np.roll(s, 1, 0)) * px / 2
    n = np.stack([-gx, gy, np.full_like(gx, 1.6)], -1)              # y up: the rows run down the picture
    n = small(n / np.linalg.norm(n, axis=-1, keepdims=True))
    return small(shade), n / np.linalg.norm(n, axis=-1, keepdims=True)


def _with_blots(m, hsv):
    """The mail `m` with the dark grey blots in it, which the class map calls cloth or leather."""
    near = cv2.dilate(m, np.ones((3, 3), np.uint8)) > 0
    count, own, stats, _ = cv2.connectedComponentsWithStats(1 - m, connectivity=4)
    for i in range(1, count):
        x, y, w, h, area = stats[i]
        if not 30 <= area <= BLOT:
            continue
        at = (slice(y, y + h), slice(x, x + w))
        blot = own[at] == i
        rim = blot & (cv2.erode(np.pad(blot.astype(np.uint8), 1), np.ones((3, 3), np.uint8))[1:-1, 1:-1] == 0)
        grey, dark = hsv[at][..., 1][blot].mean() / 255 < 0.20, hsv[at][..., 2][blot].mean() / 255 < 0.30
        if grey and dark and near[at][rim].mean() > 0.5:
            m[at][blot] = 1
    return m


def mask(lab, base):
    """Where the game atlas shows mail, 0..1: the classes that are mail with their pinholes closed, and the dark
    blots of the body's colour map `base` that lie in it."""
    m = np.isin(lab, MAIL).astype(np.uint8)
    k = lambda r: cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (r, r))
    m = cv2.morphologyEx(cv2.morphologyEx(m, cv2.MORPH_CLOSE, k(9)), cv2.MORPH_OPEN, k(7))
    m = _with_blots(m, cv2.cvtColor(base, cv2.COLOR_BGR2HSV)).astype(np.float32)
    x, y, w, h = BODY
    out = np.zeros((ATLAS, ATLAS), np.float32)
    out[ATLAS - y - h:ATLAS - y, x:x + w] = cv2.resize(m, (w, h), interpolation=cv2.INTER_AREA)
    return out


if __name__ == "__main__":
    source, units = Path(sys.argv[1]), Path(sys.argv[2])
    folder = units / "infantry"
    where = mask(np.load(source / "body_class.npy"), cv2.imread(str(source / "body_base.png")))
    colour, normal = rings()
    cv2.imwrite(str(folder / "infantry_mail_rings.png"), np.repeat((colour / colour.max() * 255).round().astype(np.uint8)[..., None], 3, -1))
    cv2.imwrite(str(folder / "infantry_mail_rings_n.png"), ((normal[..., ::-1] + 1) / 2 * 255).round().astype(np.uint8))
    cv2.imwrite(str(folder / "infantry_mail_mask.png"), (where * 255).round().astype(np.uint8))
    dye = cv2.imread(str(folder / "infantry_tunic_mask.png"), cv2.IMREAD_GRAYSCALE)
    cv2.imwrite(str(units / "axemen" / "axemen_tunic_mask.png"), (dye * (1 - where)).round().astype(np.uint8))
    print("MAIL_MAPS tile_m %.3f mean %.2f mask %.3f" % (TILE_M, (colour / colour.max()).mean(), where.mean()))
