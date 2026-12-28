"""The shoulder plates of the foot soldiers' body lift with the arm as one piece, hinged at the neck.

The body is one skin, and its two small shoulder plates were weighted like the sleeve under them, from the
shoulder girdle at the edge toward the neck to half the upper arm at the edge toward the arm. A lifted arm
so bent each plate across its middle and folded it over itself until it hid. `plates()` moves the bend to
where a plate is tied on: the strip of it next to the neck (`HINGE` of its width) still runs from the girdle
to the arm, and the rest takes one share of the upper arm's swing (`SHARE`, what its outer edge had), so
the plate tilts up and down with the arm as one stiff piece and its edge stays on the sleeve. The swing is
`c_arm_twist_offset`'s, which does not take the arm's turn about itself. The sleeve and the jack round the
plate keep their weights.

A plate's vertices are those of the faces the body's class map (`textures/body_class.npy` beside the file,
class 3) calls plate and that the shoulder girdle already moves; the helmet is plate too and is the head's.

In a live Blender on the body's work file, or headless:
  exec(open("tools/units3d/infantry_arp/shoulder.py").read()); plates()
"""
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector

BODY = "Infantry_body"
PLATE = 3            # the class map's plate
SHARE = 0.5          # of the upper arm's swing the plate takes beyond its hinge
HINGE = 0.4          # of the plate's width, from the neck, over which it comes up to SHARE
GIRDLE = 0.2         # a plate vertex is one the shoulder girdle moves by at least this weight
KEEP = 2             # other bones a plate vertex keeps beside the girdle and the arm (four influences in all)


def _plate_faces(body, lab):
    """Indices of the faces whose texels are plate: the class at the face's middle and toward each corner."""
    me, (h, w) = body.data, lab.shape[:2]
    uv = me.uv_layers.active.data

    def kind(u):
        return int(lab[min(h - 1, max(0, int((1 - u.y) * h))), min(w - 1, max(0, int(u.x * w)))])

    out = []
    for p in me.polygons:
        us = [uv[i].uv for i in p.loop_indices]
        c = sum(us, Vector((0, 0))) / len(us)
        ks = [kind(c)] + [kind(c.lerp(u, 0.6)) for u in us]
        if ks.count(PLATE) >= 0.75 * len(ks):
            out.append(p.index)
    return out


def plate_vertices(body=None, lab=None):
    """{side: vertex indices} of the two shoulder plates."""
    body = body or bpy.data.objects[BODY]
    if lab is None:
        lab = np.load(Path(bpy.data.filepath).parent / "textures/body_class.npy")
    me = body.data
    plate = {v for i in _plate_faces(body, lab) for v in me.polygons[i].vertices}
    out = {}
    for side in (".l", ".r"):
        g = body.vertex_groups["shoulder" + side].index
        out[side] = sorted(v for v in plate
                           if any(e.group == g and e.weight >= GIRDLE for e in me.vertices[v].groups))
    return out


def plates(share=SHARE, hinge=HINGE, body=None, lab=None):
    """Weigh each shoulder plate as one piece hinged at the neck. Returns {side: vertices changed}."""
    body = body or bpy.data.objects[BODY]
    me, rig = body.data, body.find_armature()
    done = {}
    for side, verts in plate_vertices(body, lab).items():
        girdle, arm = body.vertex_groups["shoulder" + side], body.vertex_groups["c_arm_twist_offset" + side]
        own = {girdle.index, arm.index, body.vertex_groups["arm_stretch" + side].index}
        bone = rig.data.bones["shoulder" + side]
        out = (bone.tail_local - bone.head_local).normalized()      # from the neck toward the arm, at rest
        along = {v: (body.matrix_world @ me.vertices[v].co).dot(out) for v in verts}
        lo, hi = min(along.values()), max(along.values())
        for v in verts:
            t = min(1.0, (along[v] - lo) / ((hi - lo) * hinge))
            a = share * t * t * (3.0 - 2.0 * t)
            rest = sorted(((e.weight, e.group) for e in me.vertices[v].groups if e.group not in own), reverse=True)[:KEEP]
            base = next((e.weight for e in me.vertices[v].groups if e.group == girdle.index), 0.0)
            total = base + sum(w for w, _ in rest)
            for g in body.vertex_groups:
                g.remove([v])
            arm.add([v], a, "REPLACE")
            girdle.add([v], (1.0 - a) * base / total, "REPLACE")
            for w, g in rest:
                body.vertex_groups[g].add([v], (1.0 - a) * w / total, "REPLACE")
        done[side] = len(verts)
    me.update()
    return done
