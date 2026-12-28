"""The halberdier's clips: the spearman's, with the halberd's blade turned to where a halberd is carried.

In the open Blender, on a copy of the spearman's clips' source (`../spearman/README.md`), with `__file__` set to
this file's path: `exec()` this file, then `arm(blend)` once, `face(name)` for each clip, and the spearman's own
`gates(names)`, with `head(names)` for what a spear never had to pass.

The halberdier is the spearman's body, rig, grips and clips with another mesh on `Weapon`. A spear is round: the
spearman's clips let the fist sit at any turn about the shaft, and the spear turns with the fist (`_hold_spear()`),
since no eye can tell where a leaf's flat looks. A halberd has a blade on one side, so the same keys would show it
turning in the hand from frame to frame. `face()` therefore keys the socket bone `cc_weapon.r`, a frame a key, and
turns the halberd about its own shaft inside the fist; the shaft stays where it was, so the body, the arms, the
fingers and the pavise are the spearman's, key for key.

Where the blade goes (`CARRY`): to the front on an upright shaft, down on a levelled one, and between them the
nearest the shaft allows. A halberd that is let go turns on the way down and lies on its flat.
"""
import math
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

HERE = Path(__file__).resolve().parent
exec(open(HERE.parent / "spearman" / "clips.py").read())     # CLIPS, GEAR, curves, show, gates, _rests, _close

BLADE = Vector((1.0, 0.0, 0.0))           # where the blade stands from the shaft, in the halberd's own frame
CARRY = Vector((0.0, -0.6, -0.8))         # the way the blade is carried: he faces -Y, so forward and down
HEAD_FROM = 1.0                           # metres up the shaft from the hand: over this, a vertex is the head's


def arm(blend, name="halberd"):
    """`Weapon` takes the mesh `name` of the gear's file `blend`. The object, its socket bone and its seat on it
    stay, so every grip and every clip holds the halberd where it held the spear. Returns its triangles."""
    weapon = bpy.data.objects[GEAR[".r"]]
    old = weapon.data
    with bpy.data.libraries.load(str(blend)) as (src, dst):
        dst.meshes = [name]
    me = dst.meshes[0]
    brought = me.materials[0]
    me.materials[0] = old.materials[0]                         # the file's own material and maps, not a second copy
    weapon.data = me
    if brought.users == 0:
        bpy.data.materials.remove(brought)
    return sum(len(p.vertices) - 2 for p in me.polygons)


def _turn(world, to):
    """Radians to turn the halberd at `world` about its shaft so that its blade is as near `to` as the shaft
    allows, and how much of `to` stands off the shaft (near 0, the shaft points along `to` and any turn is as good)."""
    R = world.to_3x3().normalized()
    shaft, blade = R @ Vector((0, 0, 1)), R @ BLADE
    want = to - shaft * to.dot(shaft)
    return math.atan2(shaft.dot(blade.cross(want)), blade.dot(want)), want.length


def _near(angle, ref):
    """`angle`, a whole turn more or less, as near `ref` as it gets."""
    return ref + (angle - ref + math.pi) % (2 * math.pi) - math.pi


def face(name):
    """Turn the halberd about its shaft through the clip `name`, a key a frame on `cc_weapon.r`: the blade as
    CARRY has it while a hand holds it; after a fall's let-go it turns to its flat by the frame it comes to rest,
    and rests on the ground. Returns `off`, the degrees the spearman's own keys had the blade from there (least,
    most); `step`, the most the blade's own direction turns in one frame; `free`, the least of CARRY that stood
    off the shaft (0 to 1); and, for a loop, how far the last key was from the first."""
    C = CLIPS[name]
    rig, sc, gear = bpy.data.objects["rig"], bpy.context.scene, bpy.data.objects[GEAR[".r"]]
    act = bpy.data.actions[name]
    show(rig, act)
    f0, f1 = map(int, act.frame_range)
    W, sock = rig.matrix_world, rig.pose.bones["cc_weapon.r"]
    held = C["fall"]["at"] if "fall" in C else f1
    was = {}
    for f in range(f0, f1 + 1):
        sc.frame_set(f)
        was[f] = (sock.matrix.copy(), gear.matrix_world.copy())
    seat = (W @ was[f0][0]).inverted() @ was[f0][1]               # the halberd in its socket's frame
    rest = next((f for f in range(held + 1, f1 + 1) if (was[f][1].translation - was[f1][1].translation).length < 1e-3), f1)
    turns, free, last = {}, 1.0, 0.0
    for f in range(f0, f1 + 1):
        world = was[f][1]
        carried, off = _turn(world, CARRY)
        if f <= held:
            free = min(free, off)
        angle = _near(carried, last)
        if f > held:
            shaft = world.to_3x3().normalized() @ Vector((0, 0, 1))
            level = shaft.cross(Vector((0, 0, 1)))
            if level.length > 0.05:                             # a blade on its flat looks along the ground, either way
                flat = min((_near(_turn(world, way)[0], angle) for way in (level, -level)), key=lambda a: abs(a - angle))
                u = min(1.0, (f - held) / max(1, rest - held))
                angle += (flat - angle) * u * u * (3 - 2 * u)
        turns[f] = last = angle
    made, quat, dirs = {}, None, []
    for f in range(f0, f1 + 1):
        world = was[f][1] @ Matrix.Rotation(turns[f], 4, "Z")
        if f > held:
            world = _rests(gear, world, max(0.0, min((world @ Vector(c)).z for c in gear.bound_box)))
        made[f] = world
        dirs.append(world.to_3x3().normalized() @ BLADE)
    for f in range(f0, f1 + 1):
        sc.frame_set(f)
        sock.matrix = W.inverted() @ made[f] @ seat.inverted()
        bpy.context.view_layer.update()
        if quat is not None and sock.rotation_quaternion.dot(quat) < 0:
            sock.rotation_quaternion.negate()
        quat = sock.rotation_quaternion.copy()
        sock.keyframe_insert("location", frame=f, group=sock.name)
        sock.keyframe_insert("rotation_quaternion", frame=f, group=sock.name)
    out = dict(off=(round(math.degrees(min(turns[f] for f in range(f0, held + 1))), 1), round(math.degrees(max(turns[f] for f in range(f0, held + 1))), 1)),
               step=round(max((math.degrees(a.angle(b)) for a, b in zip(dirs, dirs[1:])), default=0.0), 1), free=round(free, 2))
    if C.get("loop"):
        out["closed"] = round(_close(act, ("cc_weapon.r",)), 4)
    return out


def head(clips):
    """What a blade adds to the spearman's gates, a line a clip: the lowest the head comes over the ground while a
    hand holds it (mm, and the frame), and the nearest it comes to the man's own head (mm from the middle of
    `c_head.x`, and the frame)."""
    rig, sc, gear = bpy.data.objects["rig"], bpy.context.scene, bpy.data.objects[GEAR[".r"]]
    iron = [v.co.copy() for v in gear.data.vertices if v.co.z > HEAD_FROM]
    out = {}
    for clip in clips:
        act = bpy.data.actions[clip]
        show(rig, act)
        f0, f1 = map(int, act.frame_range)
        held = CLIPS[clip]["fall"]["at"] if "fall" in CLIPS[clip] else f1
        low, near = (9.0, 0), (9.0, 0)
        for f in range(f0, held + 1):
            sc.frame_set(f)
            pts = [gear.matrix_world @ p for p in iron]
            skull = rig.matrix_world @ ((rig.pose.bones["c_head.x"].head + rig.pose.bones["c_head.x"].tail) / 2)
            low = min(low, (min(p.z for p in pts), f))
            near = min(near, (min((p - skull).length for p in pts), f))
        out[clip] = dict(low_mm=(round(low[0] * 1000), low[1]), skull_mm=(round(near[0] * 1000), near[1]))
    return out
