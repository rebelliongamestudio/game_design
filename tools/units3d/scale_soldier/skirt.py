"""The bones the scale soldier's skirt hangs by, for `rig.py`, `export.py` and `drape.py`.

COLUMNS chains round the hips, two bones each, beside the heavy infantry's seventy. The coat's skirt and the tunic under it
follow the same bones by their place alone (`share`), so neither comes through the other. The bones stand under the
pelvis; `drape.py` gives them their motion. Places are those of the import: metres, standing straight, facing -Y.
"""
import numpy as np

COLUMNS, ROWS = 12, (0.90, 0.735)
MIDDLE = 0.022                                  # the skirt's upright axis lies this far behind the import's origin
HANG = (1.005, 0.945)                           # above it is held by the belt, below it hangs
SLIT = (0.84, 0.90)                             # the front is open below and closed above
ABOVE = "root.x"
NAMES = ["skirt_%02d_%s" % (i + 1, r) for r in "ab" for i in range(COLUMNS)]


def smooth(x, a, b):
    x = np.clip((x - a) / (b - a), 0, 1)
    return x * x * (3 - 2 * x)


def angle(v):
    """0 at the slit in front, by his left side round to 2 pi."""
    return np.arctan2(v[:, 0], MIDDLE - v[:, 1]) % (2 * np.pi)


def hang(z):
    return smooth(z, *HANG)


def share(v):
    """What part of each point goes with each of the bones; what is left of one is the belt's."""
    a, z = angle(v), v[:, 2]
    c = a / (2 * np.pi) * COLUMNS - 0.5                         # the columns stand at half steps: none on the slit
    low = np.floor(c).astype(int)
    part = c - low
    over = (low < 0) | (low == COLUMNS - 1)                     # between the last column and the first lies the slit
    last = 1 - part
    side = np.where(low < 0, 0.0, 1.0)                          # open: each side goes with its own column
    k = smooth(z, *SLIT)
    last = np.where(over, last * k + side * (1 - k), last)
    down = np.clip((ROWS[0] - z) / (ROWS[0] - ROWS[1]), 0, 1)
    out = np.zeros((len(v), len(NAMES)))
    at = np.arange(len(v))
    for r, x in ((0, 1 - down), (1, down)):
        out[at, r * COLUMNS + low % COLUMNS] += last * x
        out[at, r * COLUMNS + (low + 1) % COLUMNS] += (1 - last) * x
    return out * hang(z)[:, None]


def places(v):
    """Where each bone stands: the middle of what follows it."""
    w = share(v) ** 2
    return (w.T @ v) / w.sum(0)[:, None]


def added(g, x, kind):
    """The rows of `x` put into the file (whose bytes are a bytearray): the number of their accessor."""
    g.b += b"\0" * (-len(g.b) % 4)
    data = np.ascontiguousarray(x, np.float32)
    g.j["bufferViews"].append({"buffer": 0, "byteOffset": len(g.b), "byteLength": data.nbytes})
    g.j["accessors"].append({"bufferView": len(g.j["bufferViews"]) - 1, "componentType": 5126, "count": len(data), "type": kind})
    g.b += data.tobytes()
    g.b += b"\0" * (-len(g.b) % 4)
    g.j["buffers"][0]["byteLength"] = len(g.b)
    return len(g.j["accessors"]) - 1
