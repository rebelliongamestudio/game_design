#!/usr/bin/env python3
"""Change small parts of an event picture, and lay real brush marks on it.

A whole-picture edit smooths the paint of the whole picture, so a face or an
object is changed alone: `cut` takes a square of the render, enlarged to the
edit model's size; `join` aligns the edited square with the render, matches its
tone to the surroundings and blends it in through a soft shape. `paint` then
replaces the render's polished fine detail with the brush marks and the canvas
of a scanned painting (event_paint_reference.jpg): each small patch takes the
marks of a place in the scan with the same light, slope and colour.

    python3 assets/imagegen/event_paint.py cut   render.png X Y R square.png
    python3 assets/imagegen/event_paint.py join  render.png edited.png X Y R out.png SHAPE [SHAPE ...]
    python3 assets/imagegen/event_paint.py paint render.png out.png [X:Y:R ...]
    python3 assets/imagegen/event_paint.py selftest

X Y R is the square's middle and half its side, in the render's pixels. A SHAPE
is what the join takes from the edited square, in thousandths of its side:
`x,y,rx,ry` is an ellipse, `x1,y1,x2,y2,x3,y3,...` (six numbers or more) a
polygon. `paint` takes the faces (X:Y:R) that are to keep more of their own detail.
"""
import collections
import sys
from pathlib import Path

import cv2
import numpy as np
from scipy.spatial import cKDTree

REFERENCE = Path(__file__).resolve().parent / "event_paint_reference.jpg"
EDIT_SIZE = 1024        # the square the edit model works on
SIGMA = 2.5             # finer than this is paint; coarser is the picture
AMOUNT = 1.05           # how strongly the paint is laid on
PATCH, STEP = 16, 4     # the patch of paint, and the grid it is laid on
SAMPLES = 60000         # places of the reference that are searched
RUN_ON = 0.35           # the cost of carrying on a neighbour's stroke, against a new place
CHOICES = 48            # the best places each patch chooses among
WORN = 0.25             # what each earlier use of a place adds to its cost, so that flat sky shows no pattern


def cut(image: np.ndarray, x: int, y: int, r: int) -> np.ndarray:
    return cv2.resize(image[y - r:y + r, x - r:x + r], (EDIT_SIZE, EDIT_SIZE), interpolation=cv2.INTER_CUBIC)


def shape_mask(shapes: list, side: int) -> np.ndarray:
    mask = np.zeros((side, side), np.float32)
    for shape in shapes:
        v = np.array([float(n) for n in shape.split(",")]) * side / 1000
        if len(v) == 4:
            cv2.ellipse(mask, (int(v[0]), int(v[1])), (int(v[2]), int(v[3])), 0, 0, 360, 1, -1)
        elif len(v) >= 6 and len(v) % 2 == 0:
            cv2.fillPoly(mask, [v.reshape(-1, 2).astype(np.int32)], 1)
        else:
            sys.exit("a shape is x,y,rx,ry or the corners of a polygon: %s" % shape)
    return mask


def join(image: np.ndarray, edited: np.ndarray, x: int, y: int, r: int, shapes: list) -> np.ndarray:
    side = 2 * r
    before = image[y - r:y + r, x - r:x + r].astype(np.float32)
    after = cv2.resize(edited, (side, side), interpolation=cv2.INTER_AREA).astype(np.float32)
    mask = shape_mask(shapes, side)
    around = ((cv2.dilate(mask, np.ones((9, 9))) == 0) * 255).astype(np.uint8)
    grey = [cv2.cvtColor(a.astype(np.uint8), cv2.COLOR_BGR2GRAY) for a in (before, after)]
    # The surroundings did not change, so they say where the edit moved to.
    score, warp = cv2.findTransformECC(grey[0], grey[1], np.eye(2, 3, dtype=np.float32), cv2.MOTION_AFFINE,
                                       (3, 300, 1e-6), around, 3)
    print("alignment %.3f" % score)
    if score < 0.9:
        sys.exit("the edit moved too far from the render: edit a smaller square again")
    after = cv2.warpAffine(after, warp, (side, side), flags=cv2.INTER_CUBIC + cv2.WARP_INVERSE_MAP,
                           borderMode=cv2.BORDER_REPLICATE)
    outside = (cv2.dilate(mask, np.ones((3, 3))) == 0)[..., None].astype(np.float32)
    weight = np.maximum(cv2.GaussianBlur(outside, (0, 0), 14), 0.02)[..., None]
    tone = (cv2.GaussianBlur(before * outside, (0, 0), 14) - cv2.GaussianBlur(after * outside, (0, 0), 14)) / weight
    after += 0.8 * np.clip(tone, -18, 18)
    soft = cv2.GaussianBlur(mask, (0, 0), 2.5)[..., None]
    out = image.copy()
    out[y - r:y + r, x - r:x + r] = np.clip(before * (1 - soft) + after * soft, 0, 255).astype(np.uint8)
    return out


def to_lab(image: np.ndarray) -> np.ndarray:
    return cv2.cvtColor(image.astype(np.float32) / 255, cv2.COLOR_BGR2LAB)


class Places:
    """What a patch is matched by: its light, the slope of its light, and its colour."""

    def __init__(self, light: np.ndarray, colour: np.ndarray) -> None:
        soft = cv2.GaussianBlur(light, (0, 0), SIGMA)
        self.small = cv2.resize(soft, None, fx=.25, fy=.25, interpolation=cv2.INTER_AREA)
        self.colour = cv2.GaussianBlur(colour, (0, 0), 4)
        self.known = {}

    def at(self, y: int, x: int) -> np.ndarray:
        if (y, x) not in self.known:
            q = self.small[y // 4:y // 4 + PATCH // 4, x // 4:x // 4 + PATCH // 4]
            mean = q.mean()
            self.known[y, x] = np.r_[mean * 1.2, (q - mean).ravel() * .8,
                                     self.colour[y + PATCH // 2, x + PATCH // 2] * .6].astype(np.float32)
        return self.known[y, x]


def paint(image: np.ndarray, reference: np.ndarray, faces: list) -> np.ndarray:
    picture, scan = to_lab(image), to_lab(reference)
    h, w = picture.shape[:2]
    rows, cols = scan.shape[:2]
    marks = scan - cv2.GaussianBlur(scan, (0, 0), SIGMA)
    # Beyond the cap a mark is an edge of the scan's own drawing, not paint.
    size = np.abs(marks[..., 0])
    marks *= np.minimum(1, np.percentile(size, 93) / np.maximum(size, 1e-3))[..., None]
    light = (scan[..., 0] - scan[..., 0].mean()) / scan[..., 0].std() * picture[..., 0].std() + picture[..., 0].mean()
    source = Places(light, scan[..., 1:])
    rng = np.random.default_rng(1)
    ys = rng.integers(0, (rows - PATCH - 12) // 4, SAMPLES) * 4
    xs = rng.integers(0, (cols - PATCH - 12) // 4, SAMPLES) * 4
    places = [(int(y), int(x)) for y, x in zip(ys, xs)]
    padded = cv2.copyMakeBorder(picture, PATCH, PATCH + 4, PATCH, PATCH + 4, cv2.BORDER_REFLECT)
    target = Places(padded[..., 0], padded[..., 1:])
    grid_y = range(0, padded.shape[0] - PATCH - 3, STEP)
    grid_x = range(0, padded.shape[1] - PATCH - 3, STEP)
    spots = [(y, x) for y in grid_y for x in grid_x]
    wanted = np.array([target.at(*s) for s in spots])
    _, nearest = cKDTree(np.array([source.at(*p) for p in places])).query(wanted, k=CHOICES)
    ramp = np.hanning(PATCH + 2)[1:-1]
    window = np.outer(ramp, ramp).astype(np.float32) ** 2
    laid, weight = np.zeros_like(padded), np.zeros(padded.shape[:2], np.float32)
    used = collections.Counter()
    chosen = []
    for i, (y, x) in enumerate(spots):
        row, col = divmod(i, len(grid_x))
        candidates = [(places[j], 1.0) for j in nearest[i]]
        if col:
            candidates.append(((chosen[i - 1][0], chosen[i - 1][1] + STEP), RUN_ON))
        if row:
            above = chosen[i - len(grid_x)]
            candidates.append(((above[0] + STEP, above[1]), RUN_ON))
        best, best_cost = None, np.inf
        for place, cost in candidates:
            if place[0] + PATCH + 4 >= rows or place[1] + PATCH + 4 >= cols:
                continue
            total = (float(((source.at(*place) - wanted[i]) ** 2).sum()) + 6) * cost
            total *= 1 + WORN * used[place]
            if total < best_cost:
                best, best_cost = place, total
        chosen.append(best)
        used[best] += 1
        laid[y:y + PATCH, x:x + PATCH] += marks[best[0]:best[0] + PATCH, best[1]:best[1] + PATCH] * window[..., None]
        weight[y:y + PATCH, x:x + PATCH] += window
    laid = (laid / np.maximum(weight, 1e-4)[..., None])[PATCH:PATCH + h, PATCH:PATCH + w]
    strength = np.ones((h, w), np.float32)
    for x, y, r in faces:
        cv2.ellipse(strength, (x, y), (r, int(r * 1.25)), 0, 0, 360, .5, -1)
    strength = cv2.GaussianBlur(strength, (0, 0), 9)[..., None]
    polish = picture - cv2.GaussianBlur(picture, (0, 0), SIGMA)
    out = picture - polish * .45 * np.clip(strength * 2 - 1, .15, 1)
    out += laid * AMOUNT * strength * np.array([1, .8, .8], np.float32)
    return (np.clip(cv2.cvtColor(out.astype(np.float32), cv2.COLOR_LAB2BGR), 0, 1) * 255).round().astype(np.uint8)


def selftest() -> None:
    """A square cut out, shifted and changed in one spot joins back with only that spot changed."""
    rng = np.random.default_rng(1)
    noise = cv2.resize(rng.integers(40, 215, (40, 96, 3), dtype=np.uint8), (384, 160), interpolation=cv2.INTER_CUBIC)
    square = cut(noise, 100, 80, 64)
    cv2.circle(square, (512, 512), 150, (0, 0, 255), -1)
    moved = cv2.warpAffine(square, np.float32([[1, 0, 9], [0, 1, -6]]), (EDIT_SIZE, EDIT_SIZE), borderMode=cv2.BORDER_REPLICATE)
    out = join(noise, moved, 100, 80, 64, ["500,500,190,190"])
    assert out[80, 100, 2] > 200 and out[80, 100, 0] < 60, "the changed spot is missing"
    assert (out[:, 170:] == noise[:, 170:]).all(), "the picture changed outside the square"
    assert np.abs(out[20:36, 40:160].astype(int) - noise[20:36, 40:160]).max() <= 1, "the picture changed outside the shape"
    painted = paint(noise, cv2.imread(str(REFERENCE)), [(100, 80, 20)])
    drift = cv2.GaussianBlur(painted.astype(np.float32), (0, 0), 6) - cv2.GaussianBlur(noise.astype(np.float32), (0, 0), 6)
    assert painted.shape == noise.shape and np.abs(drift).mean() < 3, "the paint hides the picture"
    assert (painted != noise).any(), "no paint was laid on"
    print("selftest ok")


def main() -> None:
    args = sys.argv[1:]
    if args[:1] == ["cut"] and len(args) == 6:
        cv2.imwrite(args[5], cut(cv2.imread(args[1]), *map(int, args[2:5])))
    elif args[:1] == ["join"] and len(args) >= 8:
        cv2.imwrite(args[6], join(cv2.imread(args[1]), cv2.imread(args[2]), *map(int, args[3:6]), args[7:]))
    elif args[:1] == ["paint"] and len(args) >= 3:
        faces = [tuple(map(int, f.split(":"))) for f in args[3:]]
        cv2.imwrite(args[2], paint(cv2.imread(args[1]), cv2.imread(str(REFERENCE)), faces))
    elif args == ["selftest"]:
        selftest()
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
