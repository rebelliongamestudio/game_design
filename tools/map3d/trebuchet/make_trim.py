"""siege_trim: one sheet for what is not hewn timber, repeating along u. From the top of the picture down:
v 1..0.5 stone and iron (dressed, pitted; tinted by vertex colour), v 0.5..0.25 wicker, v 0.25..0 laid rope of three strands.
Albedo and normal both come from one height field, so they agree. All of it is computed here: no outside source."""
import os
import numpy as np
from PIL import Image
N = 1024; OUT = os.path.abspath(os.path.dirname(__file__) + "/../../..") + "/assets/3D/buildings/trebuchet/"; rng = np.random.default_rng(1450)
def noise(h, w, fy, fx, oct=5):                                              # periodic value noise
    out = np.zeros((h, w)); amp, tot = 1.0, 0.0
    for o in range(oct):
        gy, gx = fy * 2 ** o, fx * 2 ** o; g = rng.random((gy, gx)); y = np.arange(h) / h * gy; x = np.arange(w) / w * gx
        y0, x0 = y.astype(int), x.astype(int); ty, tx = y - y0, x - x0; ty, tx = ty * ty * (3 - 2 * ty), tx * tx * (3 - 2 * tx)
        a, b = g[np.ix_(y0 % gy, x0 % gx)], g[np.ix_(y0 % gy, (x0 + 1) % gx)]; c, d = g[np.ix_((y0 + 1) % gy, x0 % gx)], g[np.ix_((y0 + 1) % gy, (x0 + 1) % gx)]
        out += amp * ((a * (1 - tx) + b * tx) * (1 - ty)[:, None] + (c * (1 - tx) + d * tx) * ty[:, None]); tot += amp; amp *= .55
    return out / tot
H = np.zeros((N, N)); A = np.zeros((N, N, 3)); yy, xx = np.mgrid[0:N, 0:N] / N
# stone
h = N // 2; big, fine = noise(h, N, 3, 6), noise(h, N, 24, 48, 4); pits = np.clip((noise(h, N, 20, 40, 3) - .60) * 6, 0, 1)
H[:h] = big * 9 + fine * 4.5 - pits * 4.5
lum = .60 + (big - .5) * .34 + (fine - .5) * .30 - pits * .16; stain = np.clip((noise(h, N, 2, 4, 4) - .5) * 3, 0, 1)
A[:h] = lum[..., None] * (np.array([1, .985, .95]) * (1 - stain[..., None] * .16) + np.array([.62, .60, .50]) * stain[..., None] * .16)
# wicker: withies over and under the stakes
q = N // 4; y, x = np.mgrid[0:q, 0:N]; row = y // 32; fy = (y % 32) / 32 - .5; ph = np.cos(np.pi * (x / 64 + row)); round_ = np.sqrt(np.clip(1 - (fy * 2) ** 2, 0, 1))
H[h:h + q] = round_ * 7 + ph * 5 * round_ + noise(q, N, 16, 8, 3) * 2
A[h:h + q] = ((.34 + .34 * round_ * (.62 + .38 * ph) + (noise(q, N, 32, 6, 3) - .5) * .22)[..., None]) * np.array([1.02, .84, .60])
# rope: strands laid slantwise, each of many yarns
y, x = np.mgrid[0:q, 0:N]; s = (x / N * 16 + y / q * 3) % 1; r = np.sqrt(np.clip(1 - (2 * s - 1) ** 2, 0, 1)); yarn = np.cos(2 * np.pi * (x / N * 32 - y / q * 24 + s * 2))
H[h + q:] = r * 12 + yarn * .7 * r
A[h + q:] = ((.20 + .46 * r ** .8 + yarn * .035 + (noise(q, N, 8, 32, 4) - .5) * .16)[..., None]) * np.array([1.0, .86, .63])
gx = (np.roll(H, -1, 1) - np.roll(H, 1, 1)) / 2; gy = np.gradient(H, axis=0); n = np.dstack([-gx * .55, gy * .55, np.ones_like(H)]); n /= np.linalg.norm(n, axis=2, keepdims=True)
Image.fromarray((np.clip(A, 0, 1) * 255).astype("uint8")).save(OUT + "siege_trim_base.jpg", quality=94)
Image.fromarray(((n * .5 + .5) * 255).astype("uint8")).save(OUT + "siege_trim_normal.jpg", quality=95)
