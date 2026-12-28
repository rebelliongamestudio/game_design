"""The committed solve of the axemen's two turns with the axe hand of their game file.

The turns (`PIVOT_LEFT`, `PIVOT_RIGHT`) were solved over the source's open fist. The clips' fist and the axe's seat in
it are `clips.grip()`'s, so a turn baked from the solve as it is opens the hand and moves the axe in it. This gives
every frame of the solve the fingers and the seat `MARCH` holds on its first key; every other bone is the solve's.
  python3 tools/units3d/axemen/regrip.py AXEMEN.glb canonical-samples.json OUT.json
AXEMEN.glb is the export before the turns are baked on; OUT.json is what `pivot.bake()` is then given.
"""
import importlib.util
import json
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("pivot", HERE.parent / "soldier_arp/pivot.py")
pivot = importlib.util.module_from_spec(spec)
spec.loader.exec_module(pivot)


def _first_key(data, binary, accessor):
    """The first value of a float accessor."""
    a = data["accessors"][accessor]
    at = data["bufferViews"][a["bufferView"]].get("byteOffset", 0) + a.get("byteOffset", 0)
    return np.frombuffer(binary, "<f4", {"VEC3": 3, "VEC4": 4}[a["type"]], at).astype(float)


def _held(data, binary, clip="MARCH", hand="hand.r"):
    """The matrix every bone under `hand` has in its parent on the first key of `clip`: {bone: 4 x 4}."""
    nodes = data["nodes"]
    under, stack = [], list(next(n for n in nodes if n.get("name") == hand).get("children", []))
    while stack:
        i = stack.pop()
        under.append(i)
        stack += nodes[i].get("children", [])
    animation = next(a for a in data["animations"] if a["name"] == clip)
    out = {}
    for i in under:
        trs = {p: np.array(nodes[i].get(p, d), float)
               for p, d in (("translation", (0, 0, 0)), ("rotation", (0, 0, 0, 1)), ("scale", (1, 1, 1)))}
        for c in animation["channels"]:
            if c["target"]["node"] == i:
                trs[c["target"]["path"]] = _first_key(data, binary, animation["samplers"][c["sampler"]]["output"])
        x, y, z, w = trs["rotation"] / np.linalg.norm(trs["rotation"])
        m = np.eye(4)
        m[:3, :3] = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                              [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                              [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]) @ np.diag(trs["scale"])
        m[:3, 3] = trs["translation"]
        out[nodes[i]["name"]] = m.tolist()
    return out


def regrip(glb, samples, out):
    """Write `samples` to `out` with the axe hand of `glb`; returns the bones changed."""
    held = _held(*pivot._read(glb))
    package = json.loads(Path(samples).read_text())
    for case in package["cases"]:
        for frame in case["frames"]:
            for name, m in held.items():
                assert name in frame["pose"], name
                frame["pose"][name] = m
    Path(out).write_text(json.dumps(package))
    return sorted(held)


if __name__ == "__main__":
    print("AXEMEN_REGRIP", *regrip(*sys.argv[1:4]))
