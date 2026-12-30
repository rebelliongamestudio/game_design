"""The spearman and the halberdier knocked down by horse and getting up again, the pavise and the long shaft in their
hands: `tools/units3d/infantry_arp/falls.py` with this arm's own ways of holding them (KIT there). They have a kneeling
guard already (`BRACE`), and fall from it and rise to it.

In the open Blender: `exec()` this file with `__file__` set, then `build()` and `report()` as there.

On his back he has the pavise over him, its foot over the raised knee, and the shaft on the ground at his right. Up, he
sets the pavise on its foot at his left and leans on it. On his face the pavise lies under his left fist; he gets up
over it, its foot on the ground. Every guard has its own turn of the hand on the pavise's bar and its own place of the
fist on the shaft; on the ground both are STANDBY's, and the hands shift to them and back (`hands()`).
"""
from pathlib import Path

exec(open(Path(__file__).resolve().parents[1] / "infantry_arp" / "falls.py").read())

FACE, POINT, TOP = Vector((0, -1, 0)), Vector((0, 0, 1)), Vector((0, 0, 1))
KNEELS = True
LAID = ((0.55, 0.11), (0.28, -0.27))
SHIFT = {"DEFEND": -0.20}
ROLL = {"STANDBY": 60, "DEFEND": 55, "BRACE": 10}       # the hand's turn on the pavise's bar in each guard, degrees


def hands(clip, end, n):
    """From the guard's grips to STANDBY's over a fall's first frames, back to them over a rise's last."""
    if end == "STANDBY":
        return []
    fall, span = "_FALL_" in clip, 9 if "_FALL_" in clip else 14
    reach = {g: {(fc.data_path, fc.array_index): fc.evaluate(1) for fc in SPEAR["curves"](bpy.data.actions[g]) if "cc_weapon.r" in fc.data_path}
             for g in ("STANDBY", end)}
    out, last = [], None
    for k in range(n):
        u = max(0.0, 1 - (k if fall else n - 1 - k) / span)
        u = u * u * (3 - 2 * u)
        now = dict(SPEAR["_grip_values"](".l", "bar", ROLL["STANDBY"] + (ROLL[end] - ROLL["STANDBY"]) * u))
        now.update({c: v + (reach[end][c] - v) * u for c, v in reach["STANDBY"].items()})
        out.append({(p.split('"')[1], p.rsplit(".", 1)[1], i): v for (p, i), v in now.items()})
    return out


def _board(centre, face, up=(0, 0, 1), **more):
    return dict(centre=centre, face=face, up=up, **{"bend": 22, "twist": (-70, 70), **more})


def _shaft(centre, along, **more):
    return dict(centre=centre, along=along, **more)


_DOWN = _shaft((-0.60, 0.12, 0.05), (-0.38, -1, 0.02), near=((-0.8, -0.5, -0.2), (-0.7, -0.7, 0)))
_FIST = _shaft((-0.54, 0.08, 0.06), (-0.42, -1, 0.02), near=((-0.4, 0.2, -0.9), (-0.2, 0.0, -0.95)))
_LEANT = _board((0.46, -0.50, 0.68), (0.35, -1, 0.0))
KIT = {
    # over backward
    "reel": (_board((0.32, -0.28, 1.02), (0.2, -1, 0.35), (0, 0.35, 1)), _shaft((-0.48, 0.05, 1.02), (-0.2, -0.85, 0.5))),
    "over": (_board((0.32, -0.12, 1.05), (0.2, -0.9, 0.6), (0, 0.6, 0.9)), _shaft((-0.53, 0.20, 1.00), (-0.25, -0.75, 0.55))),
    "down": (_board((0.28, 0.04, 0.95), (0.15, -0.6, 0.8), (0, 0.8, 0.6)), _shaft((-0.58, 0.40, 0.72), (-0.3, -0.85, 0.4))),
    "knee_over": (_board((0.22, -0.24, 0.72), (0.1, -0.7, 0.6), (0, 0.6, 0.7)), _shaft((-0.55, 0.10, 0.56), (-0.1, -0.9, 0.4))),
    "seat": (_board((0.22, 0.00, 0.76), (0.1, -0.3, 0.95), (0, 0.95, 0.3)), _shaft((-0.62, 0.15, 0.40), (-0.3, -0.92, 0.25))),
    "on_back": (_board((0.10, 0.22, 0.50), (0, 0.28, 1), (0, 1, -0.28)), _DOWN),
    # up from there
    "roll": (_board((0.26, -0.03, 0.88), (0.1, -0.5, 0.85), (0, 0.85, 0.5)), _shaft((-0.60, 0.10, 0.05), (-0.38, -1, 0.02), near=((-0.6, 0.0, -0.8), (-0.6, -0.8, -0.1)))),
    "half": (_board((0.44, -0.36, 0.94), (0.3, -1, 0.3), (0, 0.3, 1)), _shaft((-0.57, 0.09, 0.055), (-0.40, -1, 0.02), near=((-0.5, 0.1, -0.85), (-0.4, -0.4, -0.7)))),
    "sit": (_LEANT, _FIST),
    "lift": (_LEANT, _FIST),
    "low": (_board((0.10, -0.76, 0.66), (0.05, -1, 0)), _shaft((-0.55, -0.15, 0.46), (0.05, -0.85, 0.5))),
    # thrown on his face
    "doubled": (_board((0.18, -0.58, 0.82), (0.15, -1, 0)), _shaft((-0.33, -0.05, 0.78), (0.0, -1, 0.1))),
    "bowed": (_board((0.25, -0.60, 0.78), (0.2, -1, -0.18), (0, -0.18, 1)), _shaft((-0.38, -0.20, 0.72), (-0.1, -1, 0.1))),
    "turned": (_board((0.42, -0.66, 0.76), (0.2, -0.9, -0.45), (0, -0.45, 0.9)), _shaft((-0.42, -0.50, 0.60), (-0.2, -1, 0.08))),
    "flat": (_board((0.42, -0.72, 0.45), (0.05, -0.6, -0.8), (0, -0.8, 0.6)), _shaft((-0.45, -0.60, 0.42), (-0.2, -1, 0.0))),
    "bow": (_board((0.28, -0.62, 0.68), (0.15, -1, -0.05), (0, -0.05, 1)), _shaft((-0.44, -0.30, 0.46), (-0.1, -1, 0.25))),
    "landing": (_board((0.48, -0.66, 0.13), (0, -0.12, -1), (0, -1, 0.12)), _shaft((-0.42, -0.60, 0.06), (-0.25, -1, 0.0))),
    "on_front": (_board((0.50, -0.62, 0.08), (0, -0.05, -1), (0, -1, 0.05)), _shaft((-0.42, -0.60, 0.05), (-0.25, -1, 0.0))),
    # up from there
    "prop": (_board((0.36, -0.68, 0.30), (0, -0.42, -0.9), (0, -0.9, 0.42)), _shaft((-0.34, -0.54, 0.06), (0.0, -1, 0.02), near=((-0.5, -0.1, -0.85), (-0.1, -0.4, -0.9)))),
    "knee": (_board((0.36, -0.60, 0.66), (0.1, -1, 0.0)), _shaft((-0.30, -0.50, 0.07), (-0.05, -1, 0.02), near=((-0.3, 0.0, -1), (0, -0.1, -1)))),
}
for _n in ("CROUCH_IN", "CROUCH_OUT"):
    CLIPS.pop(_n)
