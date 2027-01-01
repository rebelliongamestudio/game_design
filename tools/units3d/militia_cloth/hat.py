"""The militiaman's kettle hat, taken from the file of the figure the militia had before him; `game_files.py` calls it.

That figure's hat hangs on the head bone alone, and its skeleton's head has the same axes as the infantry's, so the hat
keeps its place on the bone. Its texels lie scattered over the old atlas, island by island; they are packed, all at one
size and none of them turned, into the free room over the body on the new one.
"""
import cv2
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

from glb import Glb

FILE = "militia"
ROOM = (0.746, 0.246)                           # the free room on the atlas, from its corner: wide and high
GAP = 4                                         # texels between two islands, and how far each is painted over its edge


def head(g):
    """The head's place among the joints, and the matrix from the file's space to the bone's."""
    skin = g.j["skins"][0]
    k = [g.j["nodes"][i]["name"] for i in skin["joints"]].index("head")
    return k, g.array(skin["inverseBindMatrices"]).reshape(-1, 4, 4)[k].T


def pieces(v, f):
    """Which triangles hang together."""
    _, same = np.unique(np.round(v, 5), axis=0, return_inverse=True)
    q = same.ravel()[f]
    edges = np.concatenate([q[:, :2], q[:, 1:]])
    n = q.max() + 1
    return connected_components(coo_matrix((np.ones(len(edges)), edges.T), (n, n)), False)[1][q[:, 0]]


def taken_off(folder):
    """The hat in the bone's space: the piece that reaches highest."""
    g = Glb(folder / (FILE + ".glb"))
    p = g.j["meshes"][0]["primitives"][0]
    v, n, uv = (g.array(p["attributes"][a]) for a in ("POSITION", "NORMAL", "TEXCOORD_0"))
    f = g.array(p["indices"]).reshape(-1, 3)
    f = f[(v[f, 1] > 1.3).all(1)]
    part = pieces(v, f)
    ids, f = np.unique(f[part == part[v[f, 1].max(1).argmax()]], return_inverse=True)
    m = head(g)[1]
    return v[ids] @ m[:3, :3].T + m[:3, 3], n[ids] @ m[:3, :3].T, uv[ids], f.reshape(-1, 3)


def packed(uv, f, size):
    """Per corner the island it is of, and per island where it lay, in texels, and where it goes; and their common scale."""
    edges = np.concatenate([f[:, :2], f[:, 1:]])
    _, same = np.unique(np.round(uv, 6), axis=0, return_inverse=True)
    edges = same.ravel()[edges]
    of = connected_components(coo_matrix((np.ones(len(edges)), edges.T), (len(uv), len(uv))), False)[1][same.ravel()]
    of = np.unique(of, return_inverse=True)[1]
    low = np.array([uv[of == k].min(0) for k in range(of.max() + 1)]) * size
    box = np.array([uv[of == k].max(0) for k in range(of.max() + 1)]) * size - low
    wide, high = (x * size for x in ROOM)
    for scale in np.arange(1.5, 0.1, -0.01):
        to, x, y, row = np.zeros_like(low), GAP, GAP, 0
        for k in np.argsort(-box[:, 1]):                         # rows of islands, the highest first
            w, h = box[k] * scale + 2 * GAP
            if x + w > wide:
                x, y, row = GAP, y + row, 0
            to[k], x, row = (x, y), x + w, max(row, h)
        if y + row <= high:
            return of, low, to, scale
    raise AssertionError("no room for the hat")


def put_on(folder, g, corner, size):
    """The hat's corners in the infantry's file `g`, and its triangles. `corner` has the kind of every attribute."""
    v, n, uv, f = taken_off(folder)
    k, m = head(g)
    back = np.linalg.inv(m)
    of, low, to, scale = packed(uv, f, size)
    out = {a: np.zeros((len(v), x.shape[1]), x.dtype) for a, x in corner.items()}
    out["POSITION"][:] = v @ back[:3, :3].T + back[:3, 3]
    out["NORMAL"][:] = n @ back[:3, :3].T
    out["TEXCOORD_0"][:] = ((uv * size - low[of]) * scale + to[of]) / size
    out["JOINTS_0"][:, 0], out["WEIGHTS_0"][:, 0] = k, 1
    return out, f.ravel()


def painted(folder, img, suffix):
    """The atlas `img` with the hat's islands in the free room."""
    _, _, uv, f = taken_off(folder)
    old = cv2.imread(str(folder / ("%s_%s_atlas%s.jpg" % (FILE, FILE, suffix))))
    size = len(img)
    assert len(old) == size
    of, low, to, scale = packed(uv, f, size)
    for k in range(len(low)):
        own = np.zeros((size, size), np.uint8)
        for t in (uv[f[of[f[:, 0]] == k]] * size - low[k]) * scale + to[k]:
            cv2.fillConvexPoly(own, np.round(t).astype(np.int32), 255)
        own = cv2.dilate(own, np.ones((2 * GAP - 1, 2 * GAP - 1), np.uint8)) > 0
        move = np.float32([[scale, 0, to[k][0] - low[k][0] * scale], [0, scale, to[k][1] - low[k][1] * scale]])
        img[own] = cv2.warpAffine(old, move, (size, size), flags=cv2.INTER_LINEAR)[own]
    return img
