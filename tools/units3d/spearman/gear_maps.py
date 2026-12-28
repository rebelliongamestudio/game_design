"""The atlas of the spearman's spear and pavise, 1024 x 1024: colour, normal (OpenGL), roughness-metal and the
realm's mask (`spearman_gear_tint.png`: the paint on the pavise's face, which the map's realm tint repaints;
the mean luminance it needs is printed).

The colours come from the approved pictures; the grip, strap, nails and hollow are geometry, so the shield's
inside is read from the picture of its bare boards. `gear.py` holds the same rectangles as UVs.

Run: python3 tools/units3d/spearman/gear_maps.py <pictures folder> <output folder>
"""
import sys
from pathlib import Path

import cv2
import numpy as np

SIZE = 1024
SHIELD_H, SHIELD_W = 1.2, 0.565          # metres
ARC_FROM = 0.72                          # the foot's half ellipse starts this far down
CORNER = 0.045 / SHIELD_H                # the top corners' radius
PANEL_H, PANEL_W = 944, 444              # pixels
FRONT, BACK = (8, 8), (500, 8)           # each panel's left top corner
HEAD = (962, 8, 54, 944)                 # x, y, w, h: the spearhead, point up
SHAFT = (8, 960, 690, 40)
LEATHER = (712, 960, 140, 56)
IRON = (864, 960, 60, 56)
OAK = (936, 960, 80, 56)
RIM = .026                               # metres: the leather binding round the pavise's edge
PAINT_HUE, PAINT_SAT = (165, 8), 100     # the face's paint: OpenCV hue from..to through red; least saturation of 255
PICTURES = {
    "front": "S-05_pavise_gear_qwen2512deskfull_s2612260.png",
    "back": "S-05_pavise_back_plain.png",
    "grip": "S-05_pavise_back_qwenedit_deskfull_s2612360.png",
    "spear": "S-07_long-spear_gear_qwen2512deskfull_s2612270.png",
}


def half_width(v):
    """Half the shield's width as a share of its full half width, `v` from 0 at the top to 1 at the foot."""
    v = np.asarray(v, float)
    foot = np.sqrt(np.clip(1 - (np.clip(v - ARC_FROM, 0, None) / (1 - ARC_FROM)) ** 2, 0, 1))
    top = np.clip(CORNER - v, 0, None) / CORNER
    cut = (1 - np.sqrt(np.clip(1 - top ** 2, 0, 1))) * 0.045 / (SHIELD_W / 2)
    return np.minimum(foot, 1 - cut)


def silhouette(img, floor):
    lab = cv2.cvtColor(img / 255, cv2.COLOR_BGR2LAB)
    m = ((abs(lab[..., 1]) + abs(lab[..., 2])) > floor).astype(np.uint8)
    for op in (cv2.MORPH_CLOSE, cv2.MORPH_OPEN):
        m = cv2.morphologyEx(m, op, np.ones((9, 9)))
    c = max(cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0], key=cv2.contourArea)
    m[:] = 0
    cv2.drawContours(m, [c], -1, 1, -1)
    return m


def panel(img):
    """The shield of a picture, each row stretched onto the outline the mesh has."""
    m = silhouette(img, 11)
    ys = np.where(m.any(1))[0]
    y0, y1 = ys[0] + 2, ys[-1] - 2
    cx = np.median([(np.where(m[y])[0][[0, -1]]).mean() for y in range(y0 + 100, y0 + 600)])
    full = np.median([np.ptp(np.where(m[y])[0]) for y in range(y0 + 100, y0 + 600)]) / 2 - 2
    px, py = np.meshgrid((np.arange(PANEL_W) + .5) / PANEL_W * 2 - 1, (np.arange(PANEL_H) + .5) / PANEL_H)
    want = np.maximum(half_width(py), 1e-3)
    rows = (y0 + py * (y1 - y0))
    has = np.array([(np.ptp(np.where(m[min(int(y), y1)])[0]) / 2 - 2) / full for y in rows[:, 0]])[:, None]
    has = np.where((py > CORNER * 1.5) & (py < .97), np.minimum(has, 1.02), want)
    x = cx + np.clip(px / want, -1, 1) * np.minimum(has, want * 1.06) * full
    return cv2.remap(img, x.astype(np.float32), rows.astype(np.float32), cv2.INTER_CUBIC, borderMode=cv2.BORDER_REPLICATE)


def even(p, inside, sigma, share):
    """The picture's own light taken out by `share`: its broad brightness, measured inside the outline."""
    m = inside.astype(np.float32)
    lum = p.mean(2)
    broad = cv2.GaussianBlur(lum * m, (0, 0), sigma) / np.maximum(cv2.GaussianBlur(m, (0, 0), sigma), 1e-3)
    return p * (np.median(broad[inside > 0]) / np.maximum(broad, 1)) [..., None] ** share


def fill_out(p, inside):
    """Every pixel outside the outline takes the nearest one inside, so no background shows at the rim."""
    _, lab = cv2.distanceTransformWithLabels(1 - inside, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
    ys, xs = np.where(inside > 0)
    at = np.zeros((lab.max() + 1, 2), int)
    at[lab[ys, xs]] = np.stack([ys, xs], 1)
    return p[at[lab][..., 0], at[lab][..., 1]]


def put(dst, x, y, img):
    dst[y:y + img.shape[0], x:x + img.shape[1]] = img


def swatch(img, box, w, h, turn=False):
    x, y, bw, bh = box
    p = img[y:y + bh, x:x + bw]
    p = cv2.rotate(p, cv2.ROTATE_90_CLOCKWISE) if turn else p
    return cv2.resize(p, (w, h), interpolation=cv2.INTER_CUBIC)


def spearhead(img, w, h):
    """The head and socket, each row stretched to the strip's width."""
    grey = img[600:601, 40:60].mean((0, 1))
    m = np.abs(img - grey).max(2) > 26
    top = np.where(m[:300, 230:285].any(1))[0][0]
    out = np.zeros((h, w, 3), np.float32)
    for i in range(h):
        y = min(top + 3 + (387 - top - 4) * i / h, 386)
        xs = np.where(m[int(y), 225:290])[0] + 225
        lo, hi = xs[0] + 1.5, max(xs[-1] - 1.5, xs[0] + 2)
        out[i] = cv2.remap(img, np.linspace(lo, hi, w)[None].astype(np.float32), np.full((1, w), y, np.float32), cv2.INTER_LINEAR)[0]
    return out


def main(src: Path, out: Path):
    pic = {k: cv2.imread(str(src / f)).astype(np.float32) for k, f in PICTURES.items()}
    base = np.full((SIZE, SIZE, 3), (60, 70, 80), np.float32)
    rough = np.full((SIZE, SIZE), .86, np.float32)
    metal = np.zeros((SIZE, SIZE), np.float32)
    height = np.zeros((SIZE, SIZE), np.float32)
    py, px = np.mgrid[0:PANEL_H, 0:PANEL_W]
    v, u = (py + .5) / PANEL_H, np.abs((px + .5) / PANEL_W * 2 - 1)
    inside = (u < half_width(v)).astype(np.uint8)
    edge = cv2.distanceTransform(np.pad(inside, 1), cv2.DIST_L2, 5)[1:-1, 1:-1] / PANEL_H * SHIELD_H
    for name, (x, y) in (("front", FRONT), ("back", BACK)):
        p = panel(pic[name])
        core = (edge > .005).astype(np.uint8)
        p = fill_out(even(p, core, 110, .75), core)
        put(base, x, y, p)
        lum = p.mean(2)
        fine = np.clip(lum - cv2.GaussianBlur(lum, (0, 0), 5), -40, 40) / 40
        rim = np.clip((RIM - edge) / .004, 0, 1)
        put(height, x, y, fine * (rim * 1.0 + (1 - rim) * (.35 if name == "front" else .5)))
    x, y, w, h = HEAD
    head = spearhead(pic["spear"], w, h)
    head = cv2.GaussianBlur(head, (0, 0), sigmaX=1.2, sigmaY=5)
    put(base, x, y, 165 * (head / 165) ** .38 * np.array((1.0, 1.0, .98), np.float32))  # iron as the map's light shows it
    rough[y:y + h, x:x + w], metal[y:y + h, x:x + w] = .42, .85
    x, y, w, h = SHAFT
    put(base, x, y, swatch(pic["spear"], (247, 400, 18, 1180), w, h, True) * .82)
    s = base[y:y + h, x:x + w]
    s *= (s.mean() / cv2.GaussianBlur(s.mean(2), (0, 0), sigmaX=60, sigmaY=6))[..., None]
    rough[y:y + h, x:x + w] = .62
    rng = np.random.default_rng(5)
    noise = lambda w, h, sx, sy: cv2.GaussianBlur(rng.normal(0, 1, (h, w)).astype(np.float32), (0, 0), sigmaX=sx, sigmaY=sy)
    x, y, w, h = LEATHER
    n = noise(w, h, 2.5, 1.0)
    put(base, x, y, np.array((46, 68, 104), np.float32) * .85 * (1 + .10 * n / n.std())[..., None])
    rough[y:y + h, x:x + w] = .7
    x, y, w, h = IRON
    n = noise(w, h, 2, 2)
    put(base, x, y, np.array((72, 74, 76), np.float32) * (1 + .10 * n / n.std())[..., None])
    rough[y:y + h, x:x + w], metal[y:y + h, x:x + w] = .5, 1
    x, y, w, h = OAK
    put(base, x, y, swatch(pic["grip"], (342, 434, 150, 28), w, h) * .8)
    rough[y:y + h, x:x + w] = .6
    gx, gy = cv2.Sobel(height, cv2.CV_32F, 1, 0, ksize=3) / 8, cv2.Sobel(height, cv2.CV_32F, 0, 1, ksize=3) / 8
    k = 2.6
    nrm = np.dstack([-gx * k, gy * k, np.ones_like(gx)])
    nrm /= np.linalg.norm(nrm, axis=2, keepdims=True)
    out.mkdir(parents=True, exist_ok=True)
    cv2.imwrite(str(out / "spearman_gear_base.png"), base.clip(0, 255).astype(np.uint8))
    cv2.imwrite(str(out / "spearman_gear_normal.png"), ((nrm[..., ::-1] * .5 + .5) * 255).round().astype(np.uint8))
    cv2.imwrite(str(out / "spearman_gear_orm.png"), (np.dstack([metal, rough, np.ones_like(rough)]) * 255).round().astype(np.uint8))
    # the paint as painted: it runs under the binding's inner edge, 14 to 22 mm from the board's edge
    x, y = FRONT
    hsv = cv2.cvtColor(cv2.GaussianBlur(base[y:y + PANEL_H, x:x + PANEL_W], (0, 0), 1.5).clip(0, 255).astype(np.uint8), cv2.COLOR_BGR2HSV)
    paint = ((hsv[..., 0] >= PAINT_HUE[0]) | (hsv[..., 0] <= PAINT_HUE[1])) & (hsv[..., 1] >= PAINT_SAT) & (edge > .010)
    paint = cv2.morphologyEx(paint.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8))
    outline, _ = cv2.findContours(paint, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    cv2.drawContours(paint, outline, -1, 1, cv2.FILLED)        # a scratch or a worn patch in the paint is paint
    tint = np.zeros((SIZE, SIZE), np.float32)
    put(tint, x, y, paint.astype(np.float32))
    cv2.imwrite(str(out / "spearman_gear_tint.png"), (cv2.GaussianBlur(tint, (0, 0), 1.0) * 255).round().astype(np.uint8))
    c = base[tint > .5].clip(0, 255) / 255
    lin = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    print(f"realm tint: {(tint > .5).mean():.1%} of the atlas, tunic_luminance {float((lin @ np.array((0.0722, 0.7152, 0.2126))).mean()):.3f}")


if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2]))
