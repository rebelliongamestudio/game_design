"""A .glb read into arrays, and where each joint of its skin stands in each frame of a clip."""
import json
import struct

import numpy as np

KIND = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
UP = np.array([[1, 0, 0, 0], [0, 0, -1, 0], [0, 1, 0, 0], [0, 0, 0, 1.0]])       # its y up to Blender's z up


class Glb:
    def __init__(self, path):
        raw = open(path, "rb").read()
        n = struct.unpack("<I", raw[12:16])[0]
        self.j, self.b = json.loads(raw[20:20 + n]), raw[28 + n:]

    def array(self, i):
        a = self.j["accessors"][i]
        v = self.j["bufferViews"][a["bufferView"]]
        k = WIDE[a["type"]]
        x = np.frombuffer(self.b, KIND[a["componentType"]], a["count"] * k, v.get("byteOffset", 0) + a.get("byteOffset", 0))
        return x.reshape(a["count"], k) if k > 1 else x


def turn(q):
    x, y, z, w = np.moveaxis(q / np.linalg.norm(q, axis=-1, keepdims=True), -1, 0)
    m = [1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w), 2 * (x * y + z * w), 1 - 2 * (x * x + z * z),
         2 * (y * z - x * w), 2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]
    return np.stack(m, -1).reshape(q.shape[:-1] + (3, 3))


def clip_worlds(g, clip):
    """(frames x joints x 4 x 4, the joints' names) in Blender's axes, facing -Y as the soldier does in his .blend: the
    half turn of the armature's own node is left out. `clip` None: the rest pose."""
    nodes = g.j["nodes"]
    parent = {c: i for i, x in enumerate(nodes) for c in x.get("children", [])}
    tracks, times = {}, np.zeros(1)
    for c in clip["channels"] if clip else ():
        s = clip["samplers"][c["sampler"]]
        t = g.array(s["input"])
        tracks[c["target"]["node"], c["target"]["path"]] = (t, g.array(s["output"]).astype(float))
        times = t if len(t) > len(times) else times
    done = {}

    def track(i, path, rest):
        if (i, path) in tracks:
            t, x = tracks[i, path]
            return x if len(x) == len(times) else np.stack([np.interp(times, t, x[:, k]) for k in range(x.shape[1])], 1)
        return np.tile(np.array(nodes[i].get(path, rest), float), (len(times), 1))

    def world(i):
        if i not in done:
            m = np.tile(np.eye(4), (len(times), 1, 1))
            if i in parent:
                m[:, :3, :3] = turn(track(i, "rotation", [0, 0, 0, 1])) * track(i, "scale", [1, 1, 1])[:, None, :]
                m[:, :3, 3] = track(i, "translation", [0, 0, 0])
                m = world(parent[i]) @ m
            done[i] = m
        return done[i]

    joints = g.j["skins"][0]["joints"]
    return UP @ np.stack([world(i) for i in joints], 1), [nodes[i]["name"] for i in joints]
