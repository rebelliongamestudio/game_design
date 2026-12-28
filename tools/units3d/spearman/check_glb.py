"""Round trip of the installed spearman.glb: what the game loads, not what the .blend holds.

  Blender -b --factory-startup --python tools/units3d/spearman/check_glb.py -- GLB [EXPORT.json]

Imports the file again and prints, as one JSON line after SPEARMAN_GLB: its bones and triangles; every clip's
keys; each loop's seam (how far its last key is from its first, the worst bone, in degrees and millimetres);
where the skin's lowest point is over each clip (a standing man's soles are on the ground in every key; in the
two walks a planted sole travels back at one speed, and what it drifts from that over a stance is the slide); and how far the
spear and the pavise leave the fists (only the deaths let go). With EXPORT.json (what game_export.py wrote) it
also lists what differs from the export's own account of the clips. `problems` is empty for a file that may be
installed.
"""
import json
import math
import sys
from pathlib import Path

import bpy
import numpy as np

LOOPS = ("MARCH", "GARRISON", "STANDBY", "DEFEND", "WALK", "TURTLE", "BRACE", "BRACE_L", "BRACE_R")
WALKS = ("MARCH", "WALK")
LET_GO = ("DEATH", "DEATH_2")
PIVOTS = ("PIVOT_LEFT", "PIVOT_RIGHT")       # appended after the export, from MARCH; measured by their own audit
TRIS = (15000, 20000)
SEAM = (0.05, 0.0005)                        # degrees, metres
GROUND_M = 0.002                             # how far the lowest skin of a standing key may be from the ground
SLIDE_M = 0.010                              # how far a planted sole may drift over one stance of a walk
FEET = {".l": ("foot.l", "toes_01.l"), ".r": ("foot.r", "toes_01.r")}
HANDS = {"cc_weapon.r": "hand.r", "cc_weapon.l": "hand.l"}


def _load(glb):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = 30        # the clips' own rate: a frame here is a key there
    bpy.ops.import_scene.gltf(filepath=str(glb))
    rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    body = next(o for o in bpy.data.objects if o.type == "MESH" and o.find_armature() == rig)
    return rig, body


def _set(rig, act):
    rig.animation_data_create()
    rig.animation_data.action = act
    if getattr(act, "slots", None):
        rig.animation_data.action_slot = act.slots[0]


def _skin(body):
    ev = body.evaluated_get(bpy.context.evaluated_depsgraph_get())
    me = ev.to_mesh()
    co = np.zeros(len(me.vertices) * 3)
    me.vertices.foreach_get("co", co)
    ev.to_mesh_clear()
    co = co.reshape(-1, 3)
    m = np.array(body.matrix_world)
    return co @ m[:3, :3].T + m[:3, 3]


def _owned(body, bones):
    """The vertices whose heaviest bone is one of `bones`."""
    names = {g.index: g.name for g in body.vertex_groups}
    return np.array([v.index for v in body.data.vertices
                     if v.groups and names[max(v.groups, key=lambda e: e.weight).group] in bones])


def _contacts(body, scn, f0, soles, n):
    """A walk's ground contacts off the skin: a sole is planted from one key to the next when it is on the
    ground at both; the deepest points of the first are followed to the second. The stride is the median
    planted travel over the loop; the slide is how far a planted sole drifts from that travel, added up over
    each stance; `sole_mm` and `travel_mm` are each foot's lowest point and planted travel, key by key."""
    travel = {s: [None] * n for s in soles}
    for s, keys in soles.items():
        for f in range(n):
            if keys[f][0] < 0.0015 and keys[f + 1][0] < 0.0015:
                scn.frame_set(f0 + f + 1)
                travel[s][f] = float(np.linalg.norm(_skin(body)[keys[f][2], :2].mean(0) - keys[f][1]))
    speed = float(np.median([t for row in travel.values() for t in row if t is not None]))
    slide = 0.0
    for row in travel.values():
        start = next((f for f in range(n) if row[f] is not None and row[f - 1] is None), 0)
        drift = 0.0
        for k in range(n):
            t = row[(start + k) % n]
            drift = 0.0 if t is None else drift + t - speed
            slide = max(slide, abs(drift))
    return {"stride_m": round(speed * n, 4), "slide_mm": round(slide * 1000, 1),
            "sole_mm": {s: [round(k[0] * 1000, 1) for k in keys[:n]] for s, keys in soles.items()},
            "travel_mm": {s: [None if t is None else round(t * 1000, 1) for t in row] for s, row in travel.items()}}


def check(glb, export=None):
    rig, body = _load(glb)
    scn = bpy.context.scene
    for t in list(rig.animation_data.nla_tracks) if rig.animation_data else []:
        t.mute = True
    gear = _owned(body, tuple(HANDS))
    man = np.setdiff1d(np.arange(len(body.data.vertices)), gear)
    feet = {s: _owned(body, b) for s, b in FEET.items()}
    out = {"bones": len(rig.data.bones), "tris": sum(len(p.vertices) - 2 for p in body.data.polygons),
           "gear_vertices": len(gear), "clips": {}, "problems": []}
    bad = out["problems"]
    if not TRIS[0] <= out["tris"] <= TRIS[1]:
        bad.append("triangles %d outside %d..%d" % (out["tris"], *TRIS))
    for act in sorted(bpy.data.actions, key=lambda a: a.name):
        name = act.name
        if name in PIVOTS:
            continue
        _set(rig, act)
        f0, f1 = map(int, act.frame_range)
        poses, low, soles, gap = [], [], {s: [] for s in feet}, {b: [] for b in HANDS}
        for f in range(f0, f1 + 1):
            scn.frame_set(f)
            poses.append({b.name: b.matrix.copy() for b in rig.pose.bones})
            co = _skin(body)
            low.append(float(co[man, 2].min()))
            for s, idx in feet.items():
                deep = idx[co[idx, 2] <= co[idx, 2].min() + 0.002]
                soles[s].append((float(co[idx, 2].min()), co[deep, :2].mean(0), deep))
            for sock, hand in HANDS.items():
                gap[sock].append((poses[-1][hand].inverted() @ poses[-1][sock]).translation.copy())
        row = {"keys": f1 - f0 + 1, "lowest_mm": [round(min(low) * 1000, 1), round(max(low) * 1000, 1)],
               "left_fists_m": {s: round(max((g - gap[s][0]).length for g in gap[s]), 3) for s in gap}}
        if name in LOOPS:
            deg = max(math.degrees(poses[0][b].to_quaternion().rotation_difference(poses[-1][b].to_quaternion()).angle)
                      for b in poses[0])
            mm = max((poses[0][b].translation - poses[-1][b].translation).length for b in poses[0])
            row["seam"] = [round(deg, 4), round(mm * 1000, 3)]
            if deg > SEAM[0] or mm > SEAM[1]:
                bad.append("%s does not close: %.3f degrees, %.2f mm" % (name, deg, mm * 1000))
        if name not in LET_GO and name not in WALKS and max(abs(v) for v in low) > GROUND_M:
            bad.append("%s leaves the ground: lowest skin %.1f to %.1f mm" % (name, min(low) * 1000, max(low) * 1000))
        if name in LET_GO and min(low) < -0.01:
            bad.append("%s goes %.1f mm into the ground" % (name, -min(low) * 1000))
        if name not in LET_GO and max(row["left_fists_m"].values()) > 0.25:
            bad.append("%s lets the gear go: %s" % (name, row["left_fists_m"]))
        if name in WALKS:
            row.update(_contacts(body, scn, f0, soles, len(low) - 1))
            if row["slide_mm"] > SLIDE_M * 1000:
                bad.append("%s slides: a planted sole drifts %.1f mm over its stance" % (name, row["slide_mm"]))
            if max(abs(v) for v in low) > GROUND_M:
                bad.append("%s leaves the ground: lowest skin %.1f to %.1f mm" % (name, min(low) * 1000, max(low) * 1000))
        out["clips"][name] = row
    if export:
        told = json.loads(Path(export).read_text())
        for name, c in told["clips"].items():
            if name not in out["clips"]:
                bad.append("%s is not in the file" % name)
            elif out["clips"][name]["keys"] != c["frames"]:
                bad.append("%s has %d keys, the export keyed %d" % (name, out["clips"][name]["keys"], c["frames"]))
        for name in out["clips"]:
            if name not in told["clips"]:
                bad.append("%s is in the file and not in the export" % name)
        for key in ("tris", "bones"):
            if told[key] != out[key]:
                bad.append("%s: %s in the file, %s exported" % (key, out[key], told[key]))
    return out


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:]
    print("SPEARMAN_GLB", json.dumps(check(argv[0], argv[1] if len(argv) > 1 else None)))
