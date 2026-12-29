"""The camp's canvas: weathered off-white linen in sewn panels, tiling sideways. v = 0 lies on the ground (damp hem).
Drawn here, no source picture."""
import os
import numpy as np
from PIL import Image, ImageFilter
OUT = os.path.abspath(os.path.dirname(__file__) + '/../../..') + '/assets/3D/buildings/soldier_camp/'
N = 1024; r = np.random.default_rng(1450)
def noise(fx, fy, soft=True):
    g = r.random((fy, fx)); g = np.concatenate([g, g[:, :1]], 1); g = np.concatenate([g, g[:1]], 0)
    y, x = np.mgrid[0:N, 0:N] / N; X, Y = x * fx, y * fy; i, j = X.astype(int), Y.astype(int); a, b = X - i, Y - j
    if soft: a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b)
    return (g[j, i] * (1 - a) + g[j, i + 1] * a) * (1 - b) + (g[j + 1, i] * (1 - a) + g[j + 1, i + 1] * a) * b - .5
y, x = np.mgrid[0:N, 0:N] / N; up = 1 - y                      # up: 0 the hem, 1 the ridge
PAN = 4; p = (x * PAN) % 1; pi = (x * PAN).astype(int)
seam = np.exp(-(np.minimum(p, 1 - p) / .022) ** 2)
stitch = seam * (np.sin(y * N * .35) > .1)
weave = np.sin(x * N * 1.57) * np.sin(y * N * 1.57) * .5 + (r.random((N, N)) - .5)
folds = noise(14, 3) + .6 * noise(26, 5) + .4 * noise(50, 9)
stain = noise(5, 4) + .6 * noise(11, 9) + .35 * noise(24, 20)
streak = noise(90, 4) * .7 + noise(170, 5) * .5
L = 1 + .055 * np.array([.3, -1, .8, -.2])[pi] + .16 * stain + .10 * streak + .035 * weave + .05 * folds - .15 * seam - .10 * stitch
hem = np.clip(1 - up / .10, 0, 1) ** 1.3 * (1 + 1.2 * noise(20, 4)); L -= .34 * hem
H = 1.1 * folds + .9 * seam + .015 * weave
def patch(cx, cy, w, h, dark):
    global L, H
    e = .0012 * np.sin(y * 97) + .0015 * np.sin(x * 71)
    dx = np.abs((x - cx + .5) % 1 - .5) - w + e; dy = np.abs(up - cy) - h + e; d = np.maximum(dx, dy)
    m = np.clip(-d / .003, 0, 1); rim = np.exp(-((d + .007) / .004) ** 2) * (np.sin((x + y) * N * .5) > -.2)
    L = L * (1 - m * dark) - .16 * rim * m; H = H + .25 * m
for a in ((.17, .30, .045, .05, .16), (.62, .47, .06, .045, .10), (.86, .22, .035, .055, .2), (.40, .66, .04, .04, .14)): patch(*a)
warm = np.clip(.5 + stain * .8 + hem * .5, 0, 1)
base = np.stack([177 - 5 * warm, 169 - 11 * warm, 153 - 21 * warm], -1) * np.clip(L, .3, 1.25)[..., None]
Image.fromarray(np.clip(base, 0, 255).astype('uint8')).save(OUT + 'camp_canvas_base.jpg', quality=93)
gx = (np.roll(H, -1, 1) - np.roll(H, 1, 1)) * 9; gy = (np.roll(H, -1, 0) - np.roll(H, 1, 0)) * 9
n = np.stack([-gx, gy, np.ones_like(gx)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
Image.fromarray(((n * .5 + .5) * 255).astype('uint8')).save(OUT + 'camp_canvas_normal.jpg', quality=93)
