"""The axeman's metal and roughness by material: `body_mr.png` and `HandAxe_mr.png` (green roughness, blue metal).

The body's maps as authored class its texels (`body_class.npy`: skin, green leather, mail, plate, brown leather,
cloth, rivets, the gaps of the mail, brass, hair) but give leather an oiled surface: a mean roughness of 0.57 with
broad patches down to 0.37, which is the plate's own shine, so that leather, plate and mail read as one wet
material. Here each class gets the roughness of what it is, and keeps only its fine variation about it (pores,
ring tops and gaps, weave), clipped: the broad patches go. Four surfaces stand apart: cloth dull, leather dry
with a soft light, mail a grey glitter, plate a clean highlight.

The hand axe's map is Tripo's own: its wood shines like varnish (0.35 to 0.5) and its iron head is no metal at
all. Its texels are classed by colour: iron where the colour is grey, a leather wrap where it is dark red, wood
elsewhere.

The shield's map is right as it is (boards 0.85 to 0.9, the iron rim and boss metal) and is not rewritten.

Run: python3 tools/units3d/axemen/maps.py <the source's textures folder> <folder to write to>
It prints the mean roughness and metal of every class, before and after.
"""
import sys
from pathlib import Path

import cv2
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "spearman"))
from man_maps import soft  # noqa: E402

CLASSES = ("skin", "green", "chain", "plate", "leather", "cloth", "rivet", "dark", "brass", "hair")
# class: roughness, how far its fine variation may move it either way
BODY = {"skin": (.60, .04), "green": (.68, .06), "chain": (.50, .16), "plate": (.36, .0), "leather": (.66, .06),
        "cloth": (.92, .04), "rivet": (.34, .05), "dark": (.78, .04), "brass": (.38, .05), "hair": (.80, .04)}
FINE = 6.0                                 # texels of 4096: variation broader than this is not the material's
# the axe, classed by colour: metal, roughness, spread
AXE = {"iron": (1.0, .46, .10), "wrap": (0.0, .72, .06), "wood": (0.0, .76, .06)}
GREY_BELOW, RED_HUE, DARK_RED = 0.28, (170, 8), 150   # saturation; OpenCV hue from..to through red; value of 255


def fine(rough, mask, spread):
    """`rough`'s own variation inside `mask` finer than `FINE` texels, clipped to `spread`."""
    if spread == 0:
        return np.zeros_like(rough)
    return np.clip(rough - soft(rough, mask, FINE), -spread, spread)


def body(src: Path, out: Path):
    lab = np.load(src / "body_class.npy")
    mr = cv2.imread(str(src / "body_mr.png")).astype(np.float32) / 255       # blue, green, red: metal, roughness, 1
    rough, new = mr[..., 1], np.zeros(lab.shape, np.float32)
    for k, name in enumerate(CLASSES):
        mask = lab == k
        if not mask.any():
            continue
        value, spread = BODY[name]
        new[mask] = (value + fine(rough, mask, spread))[mask]
        print("body %-8s roughness %.2f -> %.2f   metal %.2f" % (name, rough[mask].mean(), new[mask].mean(), mr[..., 0][mask].mean()))
    mr[..., 1] = new
    cv2.imwrite(str(out / "body_mr.png"), (mr * 255 + 0.5).astype(np.uint8))


def axe(src: Path, out: Path):
    base = cv2.imread(str(src / "HandAxe_base.png"))
    mr = cv2.imread(str(src / "HandAxe_mr.png")).astype(np.float32) / 255
    hsv = cv2.cvtColor(base, cv2.COLOR_BGR2HSV)
    hue, sat, val = hsv[..., 0], hsv[..., 1] / 255, hsv[..., 2]
    iron = sat < GREY_BELOW
    wrap = ~iron & ((hue >= RED_HUE[0]) | (hue <= RED_HUE[1])) & (val < DARK_RED)
    kinds = {"iron": iron, "wrap": wrap, "wood": ~iron & ~wrap}
    for name in kinds:                      # a class is whole pieces: stray texels join what surrounds them
        m = cv2.medianBlur(kinds[name].astype(np.uint8), 9) > 0
        kinds[name] = m
    kinds["wood"] = ~kinds["iron"] & ~kinds["wrap"]
    rough, metal = mr[..., 1], mr[..., 0]
    new_r, new_m = np.zeros_like(rough), np.zeros_like(metal)
    for name, mask in kinds.items():
        m, value, spread = AXE[name]
        new_r[mask] = (value + fine(rough, mask, spread))[mask]
        new_m[mask] = m
        print("axe  %-8s share %.2f   roughness %.2f -> %.2f   metal %.2f -> %.2f"
              % (name, mask.mean(), rough[mask].mean(), new_r[mask].mean(), metal[mask].mean(), m))
    mr[..., 1], mr[..., 0] = new_r, cv2.GaussianBlur(new_m, (0, 0), 1.0)
    cv2.imwrite(str(out / "HandAxe_mr.png"), (mr * 255 + 0.5).astype(np.uint8))


if __name__ == "__main__":
    source, target = Path(sys.argv[1]), Path(sys.argv[2])
    target.mkdir(parents=True, exist_ok=True)
    body(source, target)
    axe(source, target)
