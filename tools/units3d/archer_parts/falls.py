"""The longbowman knocked down by horse and getting up again, the bow in his left hand: `tools/units3d/infantry_arp/falls.py`
with his own ways of holding it (KIT there). He does not take the kneeling guard, so there are no clips of it.

In the open Blender, on a new copy of his work file: `exec()` this file with `__file__` set, then `build()` and
`report()` as there. `guards()` gives his two waiting clips the names the script asks for: `STANDBY` is his `IDLE` (the
map's STANDBY) and `DEFEND` his `AIM` (the map's GARRISON, which it plays for DEFEND); neither copy is exported.

Struck with the bow drawn he looses the string and the arrow is gone; getting up again he nocks and draws as he comes
into the aim. On the ground the bow lies along his left side, and he gets up on his empty right hand.
"""
from pathlib import Path

exec(open(Path(__file__).resolve().parents[1] / "infantry_arp" / "falls.py").read())

GEAR = {".l": "Bow", ".r": ""}
FACE, POINT, TOP = Vector((0, 0, 1)), Vector((0, 1, 0)), Vector((0, 1, 0))     # the bow's back, its upper limb
CAUGHT_IN, CAUGHT = "DEATH", {"doubled": 11, "bowed": 18, "landing": 58, "on_front": 72}


def guards():
    for name, source in (("STANDBY", "IDLE"), ("DEFEND", "AIM")):
        if name not in bpy.data.actions:
            act = bpy.data.actions[source].copy()
            act.name, act.use_fake_user = name, True


def hands(clip, end, n):
    """The string, the arrow and the fingers: let go in a fall's first frames, back in the aim over a rise's last."""
    if end != "DEFEND":
        return []
    body = {b for s in SIDES for b in ARM[s]}
    at = {g: {(fc.data_path, fc.array_index): fc.evaluate(1) for fc in SPEAR["curves"](bpy.data.actions[g])
              if fc.data_path.startswith('pose.bones["') and fc.data_path.split('"')[1] not in body
              and (fc.data_path.split('"')[1].startswith("cc_") or any(k in fc.data_path for k in ("thumb", "index", "middle", "ring", "pinky")))}
          for g in ("STANDBY", "DEFEND")}
    fall, out = "_FALL_" in clip, []
    for k in range(n):
        u = max(0.0, 1 - k / 2) if fall else max(0.0, 1 - (n - 1 - k) / 9)
        u = u * u * (3 - 2 * u)
        now = {c: v + (at["DEFEND"][c] - v) * (float(u > 0.6) if "cc_arrow" in c[0] else u) for c, v in at["STANDBY"].items() if c in at["DEFEND"]}
        out.append({(p.split('"')[1], p.rsplit(".", 1)[1], i): v for (p, i), v in now.items()})
    return out


def _bow(centre, face, up, **more):
    return dict(centre=centre, face=face, up=up, **{"bend": 22, "twist": (-70, 70), **more})


def _palm(centre, *near):
    return dict(centre=centre, near=near or None)


KIT = {
    # over backward: the bow goes out to the side, clear of the ground
    "reel": (_bow((0.45, -0.10, 1.15), (0.6, -0.8, 0.3), (0.1, 0.3, 1)), None),
    "over": (_bow((0.50, 0.05, 1.05), (0.6, -0.6, 0.5), (0.1, 0.6, 0.8)), None),
    "down": (_bow((0.55, 0.25, 0.85), (0.8, -0.4, 0.5), (0, 0.85, 0.5)), None),
    "seat": (_bow((0.62, 0.10, 0.45), (1, -0.1, 0.3), (0, 1, 0.2)), None),
    "on_back": (_bow((0.68, 0.30, 0.07), (1, 0, 0.1), (0.05, 1, 0)), _palm((-0.62, 0.30, 0.09), (-0.8, -0.3, -0.2), (-0.8, -0.5, 0))),
    # up from there
    "roll": (_bow((0.58, -0.04, 0.66), (0.6, -0.6, 0.5), (0.2, 0.75, 0.6)), _palm((-0.52, 0.20, 0.09), (-0.6, 0.0, -0.8), (-0.6, -0.8, -0.1))),
    "half": (_bow((0.46, -0.25, 0.82), (0.4, -1, 0.2), (0.25, 0.35, 0.9)), _palm((-0.50, 0.15, 0.09), (-0.5, 0.1, -0.85), (-0.4, -0.4, -0.7))),
    "sit": (_bow((0.42, -0.36, 0.88), (0.3, -1, 0), (0.25, 0, 1)), _palm((-0.48, 0.14, 0.09), (-0.5, 0.2, -0.85), (-0.3, -0.1, -0.95))),
    "lift": (_bow((0.42, -0.36, 0.90), (0.3, -1, 0), (0.2, 0, 1)), _palm((-0.48, 0.14, 0.09), (-0.2, 0.2, -0.95), (0.0, 0.2, -0.98))),
    "kneel": (_bow((0.34, -0.54, 0.92), (0.2, -1, 0), (0.2, 0, 1)), _palm((-0.22, -0.24, 0.62), (-0.3, 0.2, -0.9), (0.1, -0.9, -0.3))),
    "low": (_bow((0.42, -0.58, 0.90), (0.2, -1, 0), (0.2, 0, 1)), _palm((-0.26, -0.28, 0.56), (-0.3, 0.1, -0.9), (0.1, -0.8, -0.5))),
    # thrown on his face
    "doubled": (_bow((0.38, -0.38, 0.98), (0.5, -0.85, 0), (0.15, 0.1, 1)), None),
    "bowed": (_bow((0.44, -0.50, 0.90), (0.5, -0.85, -0.1), (0.35, 0.1, 0.95)), None),
    "landing": (_bow((0.34, -0.93, 0.13), (0.4, -0.9, 0), (0.85, 0.5, 0.03)), None),
    "on_front": (_bow((0.34, -0.93, 0.07), (0.4, -0.9, 0), (0.85, 0.5, 0.03)), None),
    "turned": (_bow((0.45, -0.55, 0.88), (0.6, -0.8, -0.1), (0.5, 0.1, 0.85)), None),
    "flat": (_bow((0.40, -0.86, 0.45), (0.3, -0.9, -0.2), (0.9, 0.3, 0.3)), None),
    # up from there: both fists on the ground, the bow under the left one
    "prop": (_bow((0.28, -0.74, 0.07), (0.3, -0.95, 0), (0.9, 0.4, 0.03)), _palm((-0.30, -0.52, 0.09), (-0.5, -0.1, -0.85), (-0.1, -0.4, -0.9))),
    "knee": (_bow((0.46, -0.56, 0.88), (0.2, -1, 0), (0.30, 0, 1)), _palm((-0.26, -0.46, 0.09), (-0.3, 0.0, -1), (0, -0.1, -1))),
}
for _n in [n for n in CLIPS if n.startswith(("CROUCH", "BRACE"))]:
    CLIPS.pop(_n)
