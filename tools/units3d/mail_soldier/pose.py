"""The mail soldier and the infantry in any frame of the infantry's clips, bent as the game bends them (four bones a
vertex, matrices blended), for `measure.py` and the review pictures. Positions in Blender's axes, facing -Y."""
import numpy as np

from glb import UP, Glb, clip_worlds


class Men:
    def __init__(self, src, rig, glb, bound=None):
        g, r, d = Glb(glb), np.load(rig), np.load(src)
        self.glb = g
        self.clips = [a["name"] for a in g.j["animations"]]
        rest, self.joints = clip_worlds(g, None)
        self.rest = rest[0]
        self.back = np.linalg.inv(self.rest)
        # his body is bound in the infantry's rest pose, whichever arm's file (`glb`) the clips come from
        self.his_back = np.linalg.inv(clip_worlds(Glb(bound), None)[0][0]) if bound else self.back
        self.order = [self.joints.index({"head.x": "head"}.get(str(n), str(n))) for n in r["bones"]]
        self.weights, self.guard, self.laid, self.f = r["weights"], r["guard"], r["laid"], d["mf"]
        self.names = [str(x) for x in d["parts"]]
        self.face_part = d["part"]
        p = g.j["meshes"][0]["primitives"][0]
        at = p["attributes"]
        # the armature's node turns him half round, and his mesh is stored turned
        self.inf = (g.array(at["POSITION"]).astype(float) @ UP[:3, :3].T) * (-1, -1, 1)
        self.inf_f = g.array(p["indices"]).reshape(-1, 3)
        self.inf_uv = g.array(at["TEXCOORD_0"])
        self.inf_w = np.zeros((len(self.inf), len(self.joints)))
        np.add.at(self.inf_w, (np.arange(len(self.inf))[:, None], g.array(at["JOINTS_0"])), g.array(at["WEIGHTS_0"]).astype(float))
        gear = [self.joints.index("cc_weapon" + s) for s in (".l", ".r")]
        self.inf_gear = self.inf_w[:, gear].sum(1) > 0.5
        self.inf_body = ~self.inf_gear

    def _own(self, name):
        return [i for i, n in enumerate(self.names) if n == name or n.startswith(name + "_")]

    def faces(self, name):
        return self.f[np.isin(self.face_part, self._own(name))]

    def of(self, name):
        return np.unique(self.faces(name))

    def worlds(self, clip):
        if clip == "REST":
            return self.rest[None]
        return clip_worlds(self.glb, next(a for a in self.glb.j["animations"] if a["name"] == clip))[0]

    @staticmethod
    def _bend(w, m, v):
        return np.einsum("ij,jkl,il->ik", w, m[:, :3], np.c_[v, np.ones(len(v))], optimize=True)

    def mail(self, world):
        return self._bend(self.weights, (world @ self.his_back)[self.order], self.guard)

    def infantry(self, world):
        return self._bend(self.inf_w, world @ self.back, self.inf)

    def slide(self, worlds):
        """The furthest a sole's point travels over the ground in one frame while the infantry's own foot stands."""
        out = []
        for man in (0, 1):
            worst = 0.0
            for side in (".l", ".r"):
                foot = [self.joints.index(n + side) for n in ("foot", "toes_01")]
                if man:
                    ids = np.flatnonzero(self.inf_w[:, foot].sum(1) > 0.9)
                    v, w, order, back = self.inf[ids], self.inf_w[ids], range(len(self.joints)), self.back
                else:
                    own = [self.order.index(i) for i in foot]
                    ids = np.flatnonzero(self.weights[:, own].sum(1) > 0.9)
                    v, w, order, back = self.guard[ids], self.weights[ids], self.order, self.his_back
                ids = v[:, 2] < v[:, 2].min() + 0.006
                q = np.stack([self._bend(w[ids], (x @ back)[order], v[ids]) for x in worlds])
                foot = worlds[:, foot[0], :3, 3]
                still = np.linalg.norm(np.diff(foot, axis=0), axis=1) < 0.002
                step = np.linalg.norm(np.diff(q, axis=0)[..., :2], axis=-1)
                down = (q[1:, :, 2] < q[..., 2].min() + 0.008) & still[:, None]
                worst = max(worst, (step * down).max())
            out.append(worst * 1000)
        return out
