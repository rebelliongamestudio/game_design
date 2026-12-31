"""The trodden earth of a camp: the game's own dirt_floor, fading into the grass, with the path out of the gate. Then the
soldiers' ground before a besieged town: the earth under an engine, darker and worn away in tatters, and the path to it."""
import os
import numpy as np
from PIL import Image
ROOT = os.path.abspath(os.path.dirname(__file__) + '/../../..')
N = 1024; r = np.random.default_rng(7)
d = np.asarray(Image.open(ROOT + '/assets/3D/terrain/textures/dirt_floor_alb_ht.png').convert('RGB').resize((512, 512), Image.LANCZOS)).astype(float)
d = np.tile(d, (2, 2, 1)); y, x = np.mgrid[0:N, 0:N] / N * 2 - 1
def noise(f):
    g = Image.fromarray((r.random((f, f)) * 255).astype('uint8')).resize((N, N), Image.BICUBIC); return np.asarray(g) / 255. - .5
n = noise(9) + .7 * noise(22) + .5 * noise(60); q = np.hypot(x, y)
ring = 1 - (q + n * .10 - .66) / .12                         # the palisade stands at .76 of the picture's half
path = 1 - (np.abs(x + .05 * np.sin(y * 9)) + n * .07 - .10) / .07; path = np.minimum(path, (y > 0) * (1 - (q + n * .1 - .90) / .1))
a = np.clip(np.maximum(ring, path), 0, 1); a = a * a * (3 - 2 * a)
c = d * np.array([.72, .74, .76]) * (1 + .22 * noise(6) + .15 * noise(30))[..., None]
Image.fromarray(np.dstack([np.clip(c, 0, 255), a * 235]).astype('uint8'), 'RGBA').save(ROOT + '/assets/3D/buildings/soldier_camp/camp_earth.png')

SIEGE = ROOT + '/assets/3D/buildings/siege_ground/'
def ease(a): a = np.clip(a, 0, 1); return a * a * (3 - 2 * a)
c = d * np.array([.50, .50, .50]) * (1 + .30 * noise(7) + .20 * noise(34))[..., None]
a = ease(1 - (q + noise(6) * .34 + noise(17) * .26 + noise(48) * .16 - .50) / .42) * (1 - .35 * np.clip(noise(26) * 2, 0, 1))   # tatters, no rim
Image.fromarray(np.dstack([np.clip(c, 0, 255), a * 225]).astype('uint8'), 'RGBA').resize((512, 512), Image.LANCZOS).save(SIEGE + 'siege_earth.png')
a = ease(1 - (np.abs(x + .22 * np.sin(y * 4)) + noise(8) * .22 + noise(40) * .20 - .22) / .34) * ease((1 - np.abs(y)) / .12) * (1 - .6 * np.clip(noise(12) * 2, 0, 1))
Image.fromarray(np.dstack([np.clip(c, 0, 255), a * 205]).astype('uint8'), 'RGBA').resize((128, 512), Image.LANCZOS).save(SIEGE + 'siege_path.png')
