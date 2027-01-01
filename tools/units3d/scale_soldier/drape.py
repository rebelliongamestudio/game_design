"""The scale soldier, step 9: coat and tunic hang by their own weight in every clip.

  python3 tools/units3d/scale_soldier/drape.py RIG_IN.npz RIG_OUT.npz IN.glb OUT.glb [CLIP ...]
A net of points, held at the belt and open at the slit in front, falls as cloth does over his hips, legs and the ground in
each clip; the bones of the skirt (`skirt.py`) are then fitted to it frame by frame and written as tracks. IN.glb is what
`clips.py` wrote. In the clips that go round, the last frame is the first.
"""
import os
import sys
from concurrent.futures import ProcessPoolExecutor
from itertools import chain
from pathlib import Path

os.environ["VECLIB_MAXIMUM_THREADS"] = os.environ["OPENBLAS_NUM_THREADS"] = "1"      # each clip has a process of its own

import numpy as np  # noqa: E402
from numba import njit  # noqa: E402
from scipy.ndimage import gaussian_filter1d  # noqa: E402
from scipy.spatial import cKDTree  # noqa: E402
from scipy.spatial.transform import Rotation as Rot  # noqa: E402

sys.path[:0] = [str(Path(__file__).resolve().parents[1] / d) for d in ("militia_cloth", "mail_soldier")]
import clips  # noqa: E402
import skirt  # noqa: E402
from glb import Glb  # noqa: E402
from pose import Men  # noqa: E402

ROUND = ("MARCH", "GARRISON", "STANDBY", "DEFEND", "BRACE", "CHEER", "PIVOT_LEFT", "PIVOT_RIGHT")
AROUND, DOWN = 48, 13                           # the net's points round the hips and from the belt to the tunic's edge
TOP, EDGE = 1.045, 0.660
HELD = 0.985                                    # above it the belt holds the net
STEPS = 24                                      # of the cloth in one frame
ROOM = 0.040                                    # metres from the net, the coat's outside, to the hose: the tunic lies between
GROUND = 0.008
STIFF = 0.35                                    # of a column's bend from belt to edge, taken out at each step: 0 a shirt, 1 a board
DRAG = 6.0                                      # a second: what the rubbing of scale on scale takes of its swing about the belt
GRIP = 0.3                                      # of the slide over what it lies on
# how much it gives: down, round (it has fullness: its edge widens over spread thighs), slantwise, bent, folded up
SOFT = {"down": 0.0, "round": 1.5e-3, "slant": 5e-4, "bend": 1e-4, "fold": 1e-5}
# how far the net may get from where it would be if it went with pelvis and thigh, in front and from the sides on back: without
# it a thigh thrown up quickly turns the front's two flaps inside out. Behind it hangs free
LEASH, FREE = (0.08, 0.45), (np.radians(35), np.radians(90))
THIGH = (1.00, 0.80)                            # from where to where the front goes over from the pelvis to the thigh
THICK = 0.04
HOLDS = ("STANDBY", "DEFEND", "BRACE")          # the stances other clips come out of and go over into
MEET = 10                                       # frames over which a clip's skirt comes to lie as it does in that stance
EVEN = 1.0                                      # frames: small jumps are evened out over so many
SETTLE = 45                                     # frames in which he takes the first pose before the clip begins


def net(m, v):
    """The net on the coat as it was imported, the coat's outside; below its edge the tunic's line goes on."""
    coat, tunic = m.of("skirt"), m.of("hem")
    key = lambda a, z: np.column_stack([np.cos(a) * 0.22, np.sin(a) * 0.22, z])
    out = lambda p: np.hypot(p[:, 0], p[:, 1] - skirt.MIDDLE)
    a = (np.arange(AROUND + 1) / AROUND * 2 * np.pi)[None].repeat(DOWN, 0).ravel()
    z = np.linspace(TOP, EDGE, DOWN)[:, None].repeat(AROUND + 1, 1).ravel()

    def far(ids, most):
        p = v[ids]
        near = cKDTree(key(skirt.angle(p), p[:, 2])).query(key(a, z), 14)
        r = out(p)[near[1]]
        r = np.where(r > r.max(1, keepdims=True) - most, r, np.nan)     # of the sheet's two sides the outer
        return np.nanmean(r, 1)

    low = v[coat][:, 2].min()
    k = skirt.smooth(z, low + 0.06, low)
    r = (far(coat, 0.02) * (1 - k) + (far(tunic, 0.02) + 0.012) * k).reshape(DOWN, -1)
    r = gaussian_filter1d(r[:, :-1], 1.5, axis=1, mode="wrap")
    r = np.c_[r, r[:, :1]].ravel()
    return np.column_stack([np.sin(a) * r, skirt.MIDDLE - np.cos(a) * r, z])


def threads(x):
    """Pairs of points, their distance and how much each gives: neighbours, and points further off against bending and
    against folding up: scales on a coat do not fold as a shirt does."""
    n = np.arange(len(x)).reshape(DOWN, AROUND + 1)
    pairs = [(n[:-1], n[1:], "down"), (n[:, :-1], n[:, 1:], "round"), (n[:-1, :-1], n[1:, 1:], "slant"), (n[:-1, 1:], n[1:, :-1], "slant"),
             (n[:, :-2], n[:, 2:], "bend"), (n[:, :-4], n[:, 4:], "bend"), (n[:-2], n[2:], "fold"), (n[:-4], n[4:], "fold"),
             (n[:-7], n[7:], "fold")]
    pairs = [(a.ravel(), b.ravel(), np.full(a.size, SOFT[s])) for a, b, s in pairs]
    shut = x[n[:, 0], 2] > skirt.SLIT[0] + 0.02                 # above the slit the net's two ends are one
    pairs.append((n[shut, 0], n[shut, -1], np.zeros(shut.sum())))
    a, b, soft = (np.concatenate(p) for p in zip(*pairs))
    return a.astype(np.int64), b.astype(np.int64), np.linalg.norm(x[a] - x[b], axis=1), soft


def out(x):
    """Which way is outward at each point of the net."""
    g = x.reshape(DOWN, AROUND + 1, 3)
    n = np.cross(np.gradient(g, axis=0), np.gradient(g, axis=1)).reshape(-1, 3)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)


def columns(x):
    """Threes of points down the net that want to lie in one line; at the belt it turns freely, as on a hinge."""
    n = np.arange(len(x)).reshape(DOWN, AROUND + 1)
    held = int((x[n[:, 0], 2] >= HELD).sum())
    threes = [(n[i - k], n[i], n[i + k]) for k in (1, 2, 4) for i in range(held - 1 + k, DOWN - k)]
    return np.concatenate([np.column_stack(t) for t in threes]).astype(np.int64)


@njit(cache=True, fastmath=True)
def fall(x, old, free, a, b, far, soft, lines, stiff, pin0, pin1, s0, s1, n0, n1, led0, led1, leash, dt, steps, drag, grip, room, ground):
    """One frame: the points fall, keep their distances, and stay outside the body (spots s with normals n) and the ground."""
    h = dt / steps
    with_him = np.zeros(3)                                      # the belt's own way in one step
    for i in range(len(x)):
        if not free[i]:
            for k in range(3):
                with_him[k] += (pin1[i, k] - pin0[i, k]) / steps / (len(x) - free.sum())
    close = np.zeros((len(x), len(s0)), np.int32)               # the spots a point may come to touch in the next few steps
    many = np.zeros(len(x), np.int32)
    for step in range(steps):
        if step % 6 == 0:
            for i in range(len(x)):
                many[i] = 0
                for j in range(len(s0)):
                    d = 0.0
                    for k in range(3):
                        e = x[i, k] - s0[j, k] - (s1[j, k] - s0[j, k]) * (step + 3) / steps
                        d += e * e
                    if d < 0.0256:
                        close[i, many[i]] = j
                        many[i] += 1
        t = (step + 1) / steps
        keep = np.exp(-drag * h)
        for i in range(len(x)):
            for k in range(3):
                now = x[i, k]
                if free[i]:
                    x[i, k] = now + with_him[k] + (now - old[i, k] - with_him[k]) * keep - (9.81 * h * h if k == 2 else 0.0)
                else:
                    x[i, k] = pin0[i, k] + (pin1[i, k] - pin0[i, k]) * t
                old[i, k] = now
        for turn in range(2):
            for j in range(len(a)):
                p, q = a[j], b[j]
                w = (1.0 if free[p] else 0.0) + (1.0 if free[q] else 0.0)
                if w == 0:
                    continue
                dx, dy, dz = x[p, 0] - x[q, 0], x[p, 1] - x[q, 1], x[p, 2] - x[q, 2]
                d = np.sqrt(dx * dx + dy * dy + dz * dz) + 1e-12
                f = (far[j] - d) / (w + soft[j] / (h * h)) / d
                if free[p]:
                    x[p, 0] += f * dx
                    x[p, 1] += f * dy
                    x[p, 2] += f * dz
                if free[q]:
                    x[q, 0] -= f * dx
                    x[q, 1] -= f * dy
                    x[q, 2] -= f * dz
        for j in range(len(lines)):
            p, i, q = lines[j]
            for k in range(3):
                off = stiff * (x[i, k] - (x[p, k] + x[q, k]) / 2) / 1.5
                x[i, k] -= off
                x[q, k] += off / 2
                if free[p]:
                    x[p, k] += off / 2
        for i in range(len(x)):
            if not free[i]:
                continue
            if leash[i] < LEASH[1]:
                led = led0[i] + (led1[i] - led0[i]) * t
                d = np.sqrt(((x[i] - led) ** 2).sum())
                if d > leash[i]:
                    by = (led - x[i]) * (1 - leash[i] / d)
                    x[i] += by
                    old[i] += by * 0.9                          # held back, not thrown back
            best, at = 0.0064, -1
            for j in close[i, :many[i]]:
                d = 0.0
                for k in range(3):
                    e = x[i, k] - s0[j, k] - (s1[j, k] - s0[j, k]) * t
                    d += e * e
                if d < best:
                    best, at = d, j
            if at >= 0:
                up, size = 0.0, 0.0
                n = np.zeros(3)
                for k in range(3):
                    n[k] = n0[at, k] + (n1[at, k] - n0[at, k]) * t
                    size += n[k] * n[k]
                size = np.sqrt(size) + 1e-12
                for k in range(3):
                    n[k] /= size
                    up += (x[i, k] - s0[at, k] - (s1[at, k] - s0[at, k]) * t) * n[k]
                if up < room:
                    slip = np.zeros(3)
                    along = 0.0
                    for k in range(3):
                        slip[k] = x[i, k] - old[i, k] - (s1[at, k] - s0[at, k]) / steps
                        along += slip[k] * n[k]
                    for k in range(3):                          # pushed, it goes as fast as what pushes it and no faster
                        x[i, k] += (room - up) * n[k] - grip * (slip[k] - along * n[k])
                        old[i, k] += (room - up + along) * n[k]
            if x[i, 2] < ground:
                x[i, 2] = ground
                for k in range(2):
                    x[i, k] -= grip * (x[i, k] - old[i, k])


class Cloth:
    def __init__(self, src, rig, glb):
        d, r = np.load(src), np.load(rig)
        self.m = m = Men(src, rig, glb)
        self.v = d["mv"].astype(float)                          # as imported, standing straight
        self.x = net(m, self.v)
        self.free = self.x[:, 2] < HELD
        self.a, self.b, self.far, self.soft = threads(self.x)
        self.lines = columns(self.x)
        own = len(d["keep"])
        coat = np.concatenate([m.of("skirt"), m.of("hem")])
        belt = r["weights"][coat].copy()
        belt[:, own:] = 0
        some = belt.sum(1) > 0.5
        near = cKDTree(self.v[coat][some]).query(self.x, 6)[1]
        belt = belt[some][near].mean(1)
        self.belt = belt / belt.sum(1, keepdims=True)
        a = skirt.angle(self.x)
        a = np.minimum(a, 2 * np.pi - a)
        self.leash = LEASH[0] + (LEASH[1] - LEASH[0]) * skirt.smooth(a, *FREE)
        k = skirt.smooth(self.x[:, 2], *THIGH)
        self.led = self.belt * (1 - k)[:, None]
        left = self.x[:, 0] > 0
        left[::AROUND + 1], left[AROUND::AROUND + 1] = True, False      # the two edges of the slit
        names = r["bones"].tolist()
        for side, on in ((".l", left), (".r", ~left)):
            self.led[on, names.index("thigh_twist" + side)] += k[on]
        # what it lies on: points over the faces of legs and hips; the hips go on up to the belt, as one piece
        f = np.concatenate([m.faces(n) for n in ("hose", "knee", "boot")])
        f = f[self.v[f].mean(1)[:, 2] > 0.25]
        self.faces, self.hips = f, r["bones"].tolist().index(skirt.ABOVE)
        top = self.v[f].mean(1)
        self.cap = np.flatnonzero(top[:, 2] > 0.84)
        self.carry = d["G"][self.hips] @ np.linalg.inv(d["M0"][self.hips]) @ r["carry"][self.hips]
        full = lambda k: np.concatenate([d[k], np.repeat(d[k][[self.hips]], len(skirt.NAMES), 0)])
        self.each = full("G") @ np.linalg.inv(full("M0")) @ r["carry"]      # from the import to the game's rest pose
        self.back = np.linalg.inv(m.rest[m.order[self.hips]])
        inner = np.sign(top[self.cap, 0]) * self.normals(self.v)[self.cap, 0] > -0.2      # not the thighs' inner sides
        self.cap = self.cap[inner]
        self.w = skirt.share(self.x)
        hung = r["weights"][:, own:].any(1)
        self.places = skirt.places(self.v[hung])

    def normals(self, v):
        n = np.cross(v[self.faces[:, 1]] - v[self.faces[:, 0]], v[self.faces[:, 2]] - v[self.faces[:, 0]])
        return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)

    def spots(self, skin, pelvis):
        """Where he can be lain on, and which way is out."""
        s, n = skin[self.faces].mean(1), self.normals(skin)
        solid = self.v @ pelvis[:3, :3].T + pelvis[:3, 3]
        hs, hn = solid[self.faces].mean(1)[self.cap], self.normals(solid)[self.cap]
        up = pelvis[:3, 2] / np.linalg.norm(pelvis[:3, 2])
        return np.concatenate([s, hs, hs + 0.05 * up, hs + 0.1 * up]), np.concatenate([n, hn, hn, hn])

    def held(self, world, by):
        return Men._bend(by, (world @ self.m.his_back)[self.m.order] @ self.each, self.x)

    def clip(self, name, holds):
        m = self.m
        worlds = m.worlds(name)
        clip = next(c for c in m.glb.j["animations"] if c["name"] == name)
        times = max((m.glb.array(s["input"]) for s in clip["samplers"]), key=len)
        dt = float(np.median(np.diff(times)))
        frames = []
        for w in worlds:
            pelvis = w[m.order[self.hips]] @ self.back @ self.carry
            frames.append((self.held(w, self.belt), *self.spots(m.mail(w), pelvis), self.held(w, self.led), pelvis))
        # he takes the first pose out of standing straight, in the place of that pose's pelvis
        first = m.mail(worlds[0])
        pelvis = frames[0][4]
        straight = self.v @ pelvis[:3, :3].T + pelvis[:3, 3]
        x = self.x @ pelvis[:3, :3].T + pelvis[:3, 3]
        lead = []
        for i in range(SETTLE + 20):
            k = skirt.smooth(i, 0, SETTLE)
            lead.append((frames[0][0], *self.spots(straight * (1 - k) + first * k, pelvis), x * (1 - k) + frames[0][3] * k))
        old, out = x.copy(), []
        play = lead + [f[:4] for f in frames] * (2 if name in ROUND else 1)
        for p, q in zip([play[0]] + play[:-1], play):
            fall(x, old, self.free, self.a, self.b, self.far, self.soft, self.lines, STIFF, p[0], q[0], p[1], q[1], p[2], q[2], p[3], q[3], self.leash, dt, STEPS, DRAG, GRIP, ROOM, GROUND)
            out.append(x.copy())
        out = np.array(out[-len(worlds):])
        hips = worlds[:, m.order[self.hips]]
        under = np.linalg.inv(hips)
        out = np.einsum("fij,fnj->fni", under[:, :3, :3], out) + under[:, None, :3, 3]
        if name in ROUND:                                       # what is left between the end and the beginning is spread
            out -= np.linspace(-0.5, 0.5, len(out))[:, None, None] * (out[-1] - out[0])
            out[:-1] = gaussian_filter1d(out[:-1], EVEN, axis=0, mode="wrap")
            out[-1] = out[0]
        else:
            out = gaussian_filter1d(out, EVEN, axis=0, mode="nearest")
        for end in (0, -1):
            for pose, lies in holds:
                if np.abs(worlds[end, :, :3, :3] - pose).max() < 0.15:
                    k = 1 - skirt.smooth(np.arange(len(out)), 0, min(MEET, len(out) - 1))
                    out += (k if end == 0 else k[::-1])[:, None, None] * (lies - out[end])
                    break
        hold = (worlds[0, :, :3, :3], out[0].copy())
        out = np.einsum("fij,fnj->fni", hips[:, :3, :3], out) + hips[:, None, :3, 3]
        tracks, miss = self.fitted(out, worlds)
        stretch = np.linalg.norm(out[:, self.a] - out[:, self.b], axis=2)[:, self.soft == 0] / self.far[self.soft == 0]
        return name, tracks, miss, np.percentile(stretch, 99), hold

    def fitted(self, x, worlds):
        """The bones' turns and places under the pelvis that bring the skinned net nearest to the fallen one. The net is taken
        with its thickness, a point THICK inside and outside of each: a thin sheet says too little of which way a bone faces."""
        n = len(skirt.NAMES)
        rows = self.w.sum(1) > 0.5
        thick = lambda p: np.concatenate([p[rows] + out(p)[rows] * THICK * k for k in (0, 1, -1)])
        w = np.tile(self.w[rows] / self.w[rows].sum(1, keepdims=True), (3, 1))
        rest, x = thick(self.x), np.array([thick(p) for p in x])
        k = w * w
        mid = (k.T @ rest) / k.sum(0)[:, None]
        from_mid = rest[:, None] - mid                          # points x bones x 3
        turn, place = np.zeros((len(x), n, 3, 3)), np.zeros((len(x), n, 3))

        def nearest(want, k, mid, from_mid):
            """For each bone the turn and place that bring its points nearest to `want` (points x bones x 3)."""
            q = np.einsum("ij,ijk->jk", k, want) / k.sum(0)[:, None]
            u, _, v = np.linalg.svd(np.einsum("ij,ijk,ijl->jkl", k, from_mid, want - q, optimize=True))
            v = np.swapaxes(v, 1, 2)
            u = np.swapaxes(u, 1, 2)
            v[:, :, 2] *= np.sign(np.linalg.det(v @ u))[:, None]
            r = v @ u
            return r, q - np.einsum("jkl,jl->jk", r, mid)

        for f in range(len(x)):
            want = np.repeat(x[f][:, None], n, 1)
            for again in range(8):
                turn[f], place[f] = nearest(want, k, mid, from_mid)
                each = np.einsum("jkl,il->ijk", turn[f], rest) + place[f]
                want = each + 0.7 * (x[f] - np.einsum("ij,ijk->ik", w, each))[:, None]
        now = np.einsum("ij,fjkl,il->fik", w, turn, rest, optimize=True) + np.einsum("ij,fjk->fik", w, place)
        miss = np.linalg.norm(now - x, axis=2)[:, :rows.sum()]
        stand = np.tile(np.eye(4), (len(x), n, 1, 1))
        stand[..., :3, :3] = turn
        stand[..., :3, 3] = np.einsum("fjkl,jl->fjk", turn, self.places) + place
        own = np.linalg.inv(worlds[:, self.m.order[self.hips]])[:, None] @ stand
        return own, (np.percentile(miss, 95), miss.max())


def one(job):
    *files, name, holds = job
    return Cloth(*files).clip(name, holds)


def main(src, rig, glb, out, *names):
    g = Glb(glb)
    g.b = bytearray(g.b)
    nodes = {n["name"]: i for i, n in enumerate(g.j["nodes"])}
    long = {a["name"]: max(g.j["accessors"][s["input"]]["count"] for s in a["samplers"]) for a in g.j["animations"]}
    names = sorted(names or long, key=long.get, reverse=True)
    with ProcessPoolExecutor(6) as pool:
        holds = list(pool.map(one, [(src, rig, glb, n, ()) for n in HOLDS]))
        rest = pool.map(one, [(src, rig, glb, n, [h[-1] for h in holds]) for n in names if n not in HOLDS])
        for name, own, miss, drawn, _ in chain(holds, rest):
            clip = next(a for a in g.j["animations"] if a["name"] == name)
            times = max((s["input"] for s in clip["samplers"]), key=lambda i: g.j["accessors"][i]["count"])
            for j, bone in enumerate(skirt.NAMES):
                q = Rot.from_matrix(own[:, j, :3, :3]).as_quat()
                for i in range(1, len(q)):
                    q[i] *= 1 if q[i] @ q[i - 1] >= 0 else -1
                for path, x, kind in (("rotation", q, "VEC4"), ("translation", own[:, j, :3, 3], "VEC3")):
                    clip["samplers"].append({"input": times, "output": skirt.added(g, x, kind), "interpolation": "LINEAR"})
                    clip["channels"].append({"sampler": len(clip["samplers"]) - 1, "target": {"node": nodes[bone], "path": path}})
            print("%-18s bones off the cloth: %2.0f mm (95 of 100), %2.0f at most; drawn out to %.2f" % (name, miss[0] * 1000, miss[1] * 1000, drawn), flush=True)
    g.b = bytes(g.b)
    clips.save(g, out)


if __name__ == "__main__":
    main(*sys.argv[1:])
