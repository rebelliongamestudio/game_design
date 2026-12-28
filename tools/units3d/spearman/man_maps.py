"""The spearman's body maps from the bakes of `man.py`: `body_{base,mr,normal}.png` and the realm's mask
`body_tint.png`, 4096.

What no ray reached takes its nearest baked texel, but for the mail: there a miss is the gap between two rings,
and it stays dark and dull, so that the rings read as rings. Then each material gets its own surface, by group
and, where a group mixes steel with cloth or leather, by colour:

- steel: one sheet a piece. Tripo paints highlights into the colour; the piece keeps its fine detail on its mean
  colour, drawn towards the installed infantryman's steel, with scratches and smudges in the roughness.
- mail: the rings in the grey of worn iron, whatever colour Tripo gave them (it paints the mail under the skirt
  white and red).
- cloth: fulled wool has no visible weave: a fine nap in the normal and the roughness, a faint mottle in the colour.
- leather: grain and creases.

Tripo marks cloth, leather and skin about a tenth metal and the mail a third, which shines like oil: every texel
gets the metal of its material. Roughness keeps only the map's fine variation about the material's value: Tripo's broad variation is tiles.

`body_tint.png` (white where the realm's colour goes) is the dyed wool: the red cloth of the coat, its sleeves
and the collar. The map's realm tint (`scenes/map3d/materials/unit_realm_tint.gdshader`) repaints there, in the
cloth's own light and shade about the mean luminance this script prints. Hose, leather, mail and steel keep
their colours in every realm.

Run: python3 tools/units3d/spearman/man_maps.py <folder of the bakes>
"""
import sys
from pathlib import Path

import cv2
import numpy as np

HERE = Path(__file__).resolve().parent
# material: metal, roughness, how far roughness may move either way, the tilt its surface adds to the normal
KINDS = {"steel": (1.0, .40, .16, .010), "mail": (1.0, .46, .12, 0), "cloth": (0.0, .90, .08, .040),
         "leather": (0.0, .64, .14, .045), "skin": (0.0, .60, .08, 0)}
# a group is one material, or steel or mail where its colour is grey and cloth or leather elsewhere
OF = {"helmet": "steel", "head": "skin", "collar": "cloth", "mailcollar": "mail", "coat": ("steel",), "arm_r": ("mail",),
      "arm_l": ("mail",), "hand_r": "skin", "hand_l": "skin", "belt": ("steel",), "leg_r": "cloth", "leg_l": "cloth",
      "plate_r": ("steel",), "plate_l": ("steel",), "shoe_r": "leather", "shoe_l": "leather", "hem": "mail"}
GREY_BELOW, LEATHER_HUE = 0.20, (8, 24)   # saturation; OpenCV hue, half degrees
DARK_SKIN = 70                            # of 255: no skin of a hand is darker
# The installed infantryman's helmet (blue, green, red), so that both wear one steel; how far a piece's mean
# colour goes towards it
BARE_STEEL, STEEL_PULL = (89, 90, 88), .75
IRON, IRON_SPREAD = 118, 34               # the rings' grey of 255 and the spread of their own light and dark
GAP = (16, 15, 15)                        # between the rings
TINTED = ("coat", "arm_r", "arm_l", "collar")    # the groups that wear the realm's dyed wool
DYE_HUE, DYE_SAT = (165, 12), 0.35        # the dye as painted: OpenCV hue from..to through red; least saturation


def groups():
    src = (HERE / "man.py").read_text()
    ns = {}
    exec(src[src.index("GROUPS = {"):src.index("HEM =")], ns)
    return list(ns["GROUPS"]) + ["hem"]


def nearest(valid):
    """For every texel, the row and column of its nearest valid one."""
    _, lab = cv2.distanceTransformWithLabels((~valid).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
    ys, xs = np.where(valid)
    at = np.zeros((lab.max() + 1, 2), np.int32)
    at[lab[ys, xs]] = np.stack([ys, xs], 1)
    return at[lab][..., 0], at[lab][..., 1]


def soft(img, mask, sigma):
    """`img` blurred inside `mask` only."""
    m = mask.astype(np.float32)
    w = np.maximum(cv2.GaussianBlur(m, (0, 0), sigma), 1e-4)
    if img.ndim == 3:
        return cv2.GaussianBlur(img * m[..., None], (0, 0), sigma) / w[..., None]
    return cv2.GaussianBlur(img * m, (0, 0), sigma) / w


def luminance(bgr):
    """Mean linear luminance of sRGB texels (blue, green, red, 0..255): the tint material's `tunic_luminance`."""
    c = bgr.astype(np.float64) / 255
    lin = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    return float((lin @ np.array((0.0722, 0.7152, 0.2126))).mean())


class Grain:
    def __init__(self, shape, seed=11):
        self.shape, self.rng = shape, np.random.default_rng(seed)

    def __call__(self, sigma):
        g = cv2.GaussianBlur(self.rng.normal(0, 1, self.shape).astype(np.float32), (0, 0), sigma)
        return g / g.std()

    def scratches(self, count=9000):
        s = np.zeros(self.shape, np.float32)
        h, w = self.shape
        for _ in range(count):
            x, y, a, n = self.rng.uniform(0, w), self.rng.uniform(0, h), self.rng.uniform(0, np.pi), self.rng.uniform(14, 110)
            cv2.line(s, (int(x), int(y)), (int(x + np.cos(a) * n), int(y + np.sin(a) * n)), float(self.rng.uniform(.3, 1)), 1, cv2.LINE_AA)
        return cv2.GaussianBlur(s, (0, 0), .6)


def tilt_of(height, amount):
    """The lean a height map adds to a tangent normal (red, green), scaled so its spread is `amount`."""
    gx, gy = cv2.Sobel(height, cv2.CV_32F, 1, 0, ksize=3), cv2.Sobel(height, cv2.CV_32F, 0, 1, ksize=3)
    k = amount / max(float(np.hypot(gx, gy).std()), 1e-6)
    return -gx * k, gy * k


def main(folder: Path):
    read = lambda n: cv2.imread(str(folder / f"man_{n}.png"), cv2.IMREAD_UNCHANGED)
    names = groups()
    base, normal = read("base"), read("normal")
    raw_owner = np.round(read("group")[..., 0] / 12).astype(int) - 1
    hit = base[..., 3] > 127
    hand = np.isin(raw_owner, [names.index("hand_r"), names.index("hand_l")])
    # between the fingers a ray lands inside the next finger and bakes black: such a texel is read as not baked
    valid = hit & ~(hand & (base[..., :3].max(2) < DARK_SKIN))
    ys, xs = nearest(valid)
    base = base[ys, xs, :3].astype(np.float32)
    normal = normal[ys, xs, :3].astype(np.float32) / 255 * 2 - 1          # blue z, green y, red x
    rough, metal = (read(n)[ys, xs, 0].astype(np.float32) / 255 for n in ("rough", "metal"))
    owner = raw_owner[ys, xs]
    hsv = cv2.cvtColor(cv2.GaussianBlur(base, (0, 0), 2.5).clip(0, 255).astype(np.uint8), cv2.COLOR_BGR2HSV)
    grey = (hsv[..., 1] / 255 < GREY_BELOW) & (hsv[..., 2] > 40)
    brown = (hsv[..., 0] >= LEATHER_HUE[0]) & (hsv[..., 0] <= LEATHER_HUE[1]) & (hsv[..., 2] < 170)
    kind = np.full(owner.shape, "cloth", "<U8")
    for i, g in enumerate(names):
        m, of = owner == i, OF[g]
        if isinstance(of, str):
            kind[m] = of
        else:
            kind[m] = np.where(grey[m], of[0], np.where(brown[m], "leather", "cloth"))
    is_ = {k: kind == k for k in KINDS}
    dyed = ((hsv[..., 0] >= DYE_HUE[0]) | (hsv[..., 0] <= DYE_HUE[1])) & (hsv[..., 1] / 255 >= DYE_SAT)
    tint = np.isin(owner, [names.index(g) for g in TINTED]) & is_["cloth"] & dyed
    grain = Grain(owner.shape)
    said = []

    # steel: one sheet a piece
    scr, smudge = grain.scratches(), grain(60)
    for i, g in enumerate(names):
        m = (owner == i) & is_["steel"]
        if m.sum() < 500:
            continue
        mean = base[m & valid].mean(0) if (m & valid).any() else base[m].mean(0)
        flat = mean * (1 - STEEL_PULL) + np.array(BARE_STEEL, np.float32) * STEEL_PULL
        fine = (base - soft(base, m, 36)) * .85
        base[m] = (flat + fine)[m] * (1 - .10 * scr + .035 * smudge)[m][:, None]
    # mail: iron rings, dark gaps
    gap = cv2.GaussianBlur((is_["mail"] & (raw_owner >= 0) & ~hit).astype(np.float32), (0, 0), .7)
    for i, g in enumerate(names):
        m = (owner == i) & is_["mail"]
        if not m.any():
            continue
        lum = base[..., :3].mean(2)
        ring = m & hit
        z = (lum - lum[ring].mean()) / max(float(lum[ring].std()), 1)
        base[m] = np.clip(IRON + z * IRON_SPREAD, 40, 215)[m][:, None] * np.array((1.0, .99, .97), np.float32)
        said.append(f"{g}: {1 - hit[m & (raw_owner >= 0)].mean():.0%} of its mail is gap")
    base = base * (1 - gap[..., None]) + np.array(GAP, np.float32) * gap[..., None]
    # cloth and leather
    nap, crease = grain(1.6) + .35 * grain(4.0), -np.abs(grain(2.2)) + .5 * grain(1.3)
    base[is_["cloth"]] *= (1 + .035 * grain(40) + .03 * grain(2.0))[is_["cloth"]][:, None]
    base[is_["leather"]] *= (1 + .06 * grain(30) + .05 * np.clip(crease, -2, 0))[is_["leather"]][:, None]

    # the normal: each material's own surface added to the baked one; flat in the gaps
    for k, h in (("cloth", nap), ("leather", crease), ("steel", scr * 3 + grain(1.5))):
        dx, dy = tilt_of(h, KINDS[k][3])
        normal[..., 2][is_[k]] += dx[is_[k]]
        normal[..., 1][is_[k]] += dy[is_[k]]
    normal = normal * (1 - gap[..., None]) + np.array((1, 0, 0), np.float32) * gap[..., None]
    normal /= np.maximum(np.linalg.norm(normal, axis=2, keepdims=True), 1e-6)

    # metal and roughness
    extra = {"steel": .14 * scr + .05 * smudge, "cloth": .03 * grain(2.0), "leather": -.07 * grain(25)}
    # Tripo gives each of its own UV islands one level of roughness, which shows as tiles on polished steel:
    # only what is finer than an island is kept, and on steel nothing
    fine = rough - cv2.GaussianBlur(rough, (0, 0), 7)
    new_m, new_r = np.zeros_like(metal), np.zeros_like(rough)
    for k, (m_, r_, span, _) in KINDS.items():
        w = is_[k]
        if not w.any():
            continue
        seen = w & valid
        own = (0 if k == "steel" else fine * .9) + extra.get(k, 0)
        new_m[w], new_r[w] = m_, np.clip(r_ + own, r_ - span, r_ + span)[w]
        said.append(f"{k}: {seen.mean():.1%} of the map, metal {metal[seen].mean():.2f} -> {m_:.2f}, roughness "
                    f"{rough[seen].mean():.2f} +- {rough[seen].std():.3f} -> {new_r[seen].mean():.2f} +- {new_r[seen].std():.3f}")
    new_m, new_r = new_m * (1 - gap), new_r * (1 - gap) + .92 * gap
    new_m = cv2.GaussianBlur(new_m, (0, 0), .8)
    mr = np.dstack([new_m, new_r, np.ones_like(new_r)])   # OpenCV order: blue metal, green roughness, red unused
    cv2.imwrite(str(folder / "body_base.png"), base.clip(0, 255).astype(np.uint8))
    cv2.imwrite(str(folder / "body_normal.png"), ((normal * .5 + .5) * 255).round().clip(0, 255).astype(np.uint8))
    cv2.imwrite(str(folder / "body_mr.png"), (mr * 255).round().astype(np.uint8))
    cv2.imwrite(str(folder / "body_tint.png"), (cv2.GaussianBlur(tint.astype(np.float32), (0, 0), 1.0) * 255).round().astype(np.uint8))
    said.append(f"realm tint: {(tint & valid).mean():.1%} of the map, tunic_luminance {luminance(base[tint & valid]):.3f}")
    print(f"baked {valid.mean():.1%} of the map")
    print("\n".join(said))


if __name__ == "__main__":
    main(Path(sys.argv[1]))
