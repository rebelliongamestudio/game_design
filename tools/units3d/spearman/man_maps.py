"""The spearman's body maps from the bakes of `man.py`: `body_{base,mr,normal}.png`, 4096.

What no ray reached (the gaps between the mail's rings, the room between islands) takes its nearest baked texel.
Tripo marks cloth, leather and skin half metal, which shines like oil in any light: every texel gets the metal
and the roughness of its material, read from its group and, where a group mixes steel with cloth or leather,
from its colour. The map's own fine variation of roughness is kept.

Run: python3 tools/units3d/spearman/man_maps.py <folder of the bakes>
"""
import sys
from pathlib import Path

import cv2
import numpy as np

HERE = Path(__file__).resolve().parent
# material: metal, roughness, how far roughness may move either way
KINDS = {"steel": (1.0, .42, .10), "mail": (1.0, .52, .10), "cloth": (0.0, .88, .07), "leather": (0.0, .62, .10), "skin": (0.0, .60, .08)}
# a group is one material, or steel or mail where its colour is grey and cloth or leather elsewhere
OF = {"helmet": "steel", "head": "skin", "collar": "cloth", "mailcollar": "mail", "coat": ("steel",), "arm_r": ("mail",),
      "arm_l": ("mail",), "hand_r": "skin", "hand_l": "skin", "belt": ("steel",), "leg_r": "cloth", "leg_l": "cloth",
      "plate_r": ("steel",), "plate_l": ("steel",), "shoe_r": "leather", "shoe_l": "leather", "hem": "mail"}
GREY_BELOW, LEATHER_HUE = 0.20, (8, 24)   # saturation; OpenCV hue, half degrees
DARK_SKIN = 70                            # of 255: no skin of a hand is darker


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


def main(folder: Path):
    read = lambda n: cv2.imread(str(folder / f"man_{n}.png"), cv2.IMREAD_UNCHANGED)
    base, normal = read("base"), read("normal")
    names = groups()
    hand = np.isin(np.round(read("group")[..., 0] / 12).astype(int) - 1, [names.index("hand_r"), names.index("hand_l")])
    # between the fingers a ray lands inside the next finger and bakes black: such a texel is read as not baked
    valid = (base[..., 3] > 127) & ~(hand & (base[..., :3].max(2) < DARK_SKIN))
    ys, xs = nearest(valid)
    base, normal = base[ys, xs, :3], normal[ys, xs, :3]
    rough, metal = (read(n)[ys, xs, 0].astype(np.float32) / 255 for n in ("rough", "metal"))
    owner = np.round(read("group")[ys, xs, 0] / 12).astype(int) - 1
    hsv = cv2.cvtColor(cv2.GaussianBlur(base, (0, 0), 2.5), cv2.COLOR_BGR2HSV)
    grey = (hsv[..., 1] / 255 < GREY_BELOW) & (hsv[..., 2] > 40)
    brown = (hsv[..., 0] >= LEATHER_HUE[0]) & (hsv[..., 0] <= LEATHER_HUE[1]) & (hsv[..., 2] < 170)
    kind = np.full(owner.shape, "cloth", "<U8")
    for i, g in enumerate(names):
        m, of = owner == i, OF[g]
        if isinstance(of, str):
            kind[m] = of
        else:
            kind[m] = np.where(grey[m], of[0], np.where(brown[m], "leather", "cloth"))
    fine = rough - cv2.GaussianBlur(rough, (0, 0), 12)
    new_m, new_r, said = np.zeros_like(metal), np.zeros_like(rough), []
    for k, (m_, r_, span) in KINDS.items():
        w = kind == k
        if not w.any():
            continue
        new_m[w], new_r[w] = m_, np.clip(r_ + fine[w] * .6, r_ - span, r_ + span)
        seen = w & valid
        said.append(f"{k}: {seen.mean():.1%} of the map, metal {metal[seen].mean():.2f} -> {m_:.2f}, "
                    f"roughness {rough[seen].mean():.2f} -> {new_r[seen].mean():.2f}")
    new_m = cv2.GaussianBlur(new_m, (0, 0), .8)
    mr = np.dstack([new_m, new_r, np.ones_like(new_r)])   # OpenCV order: blue metal, green roughness, red unused
    cv2.imwrite(str(folder / "body_base.png"), base)
    cv2.imwrite(str(folder / "body_normal.png"), normal)
    cv2.imwrite(str(folder / "body_mr.png"), (mr * 255).round().astype(np.uint8))
    print(f"baked {valid.mean():.1%} of the map")
    print("\n".join(said))


if __name__ == "__main__":
    main(Path(sys.argv[1]))
