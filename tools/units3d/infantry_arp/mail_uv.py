"""A second UV map for the mail of the foot soldiers' body: the cloth of rings laid out flat, in metres.

The body's own map gives a ring too few texels to be drawn, and turns every piece of it another way. Here the
faces that show mail are cut as a mail shirt is: one tube an arm, one a leg, one round the trunk and the neck,
each opened where it is seen least (under the arm, inside the leg, down the back). They are laid flat with the least
stretch and turned so the rows of rings run round the limb. One unit of the map is one metre of the body, so a
repeating tile of rings (mail_maps.py) keeps one size all over him.
`lay(body)` is called by an arm's export on its source's body, in the pose it was modelled in, before the parts are
joined; every other face has no place in the map (all 0).
"""
import math

import bpy
import numpy as np
from mathutils import Vector

LAYER = "Mail"
SHARE = 0.08                  # a face with this much mail on it is laid out
LIMBS = {"arm": ("arm_twist", "arm_stretch", "forearm", "hand", "index", "middle", "ring", "pinky", "thumb"),
         "leg": ("thigh", "leg_", "foot", "toes")}


def _share(uv, mail, tris=6):
    """The share of the texels under a face (its map corners `uv`, 0..1) that are mail."""
    n, hit, all_ = mail.shape[0], 0, 0
    for i in range(1, len(uv) - 1):
        a, b, c = uv[0], uv[i], uv[i + 1]
        for j in range(tris + 1):
            for k in range(tris + 1 - j):
                p = a + (b - a) * j / tris + (c - a) * k / tris
                hit += mail[min(n - 1, max(0, int(p[1] * n))), min(n - 1, max(0, int(p[0] * n)))] > 0.5
                all_ += 1
    return hit / all_


def _limb(body, poly, names):
    """The tube a face belongs to: "arm.l", "leg.r", ... or "trunk"."""
    much = {}
    for v in poly.vertices:
        for e in body.data.vertices[v].groups:
            much[e.group] = much.get(e.group, 0.0) + e.weight
    bone = names[max(much, key=much.get)]
    for limb, parts in LIMBS.items():
        if any(p in bone for p in parts):
            return limb + bone[-2:]
    return "trunk"


def _axis(rig, limb):
    """A tube's middle line (a point, its direction away from the trunk) and the way its seam faces."""
    head = lambda n: rig.data.bones[n].head_local.copy()
    side = limb[-2:]
    if limb.startswith("arm"):
        a, b = head("arm_stretch" + side), head("hand" + side)
        return a, (b - a).normalized(), Vector((0, 0.5, -1))
    if limb.startswith("leg"):
        a = head("leg_stretch" + side)
        return a, Vector((0, 0, -1)), Vector((-math.copysign(1.0, a.x), 0.4, 0))
    return head("spine_01.x"), Vector((0, 0, -1)), Vector((0, 1, 0))


def lay(body, mail, rig):
    """Add the map to `body`. `mail`: where the body's own map shows mail, 0..1, rows bottom-up. Returns the faces laid out, their pieces, the size of the
    rings (1 is right; the 5th and the 95th of a hundred) and how far the rows are turned from round the limb, degrees."""
    me = body.data
    names = {g.index: g.name for g in body.vertex_groups}
    main = me.uv_layers.active
    was_main = main.name
    uv = np.empty(len(me.loops) * 2)
    main.data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 2)
    tube = {}
    for p in me.polygons:
        at = uv[list(p.loop_indices)]
        if _share(at, mail) >= SHARE:
            tube[p.index] = _limb(body, p, names)
    axes = {t: _axis(rig, t) for t in set(tube.values())}

    def around(t, co):
        """The angle of a point about its tube's middle line, 0 opposite the seam."""
        at, along, seam = axes[t]
        d = co - at
        d -= along * d.dot(along)
        out = -(seam - along * seam.dot(along)).normalized()
        return math.atan2(d.dot(along.cross(out)), d.dot(out))

    faces_of = {}
    for i, t in tube.items():
        for key in me.polygons[i].edge_keys:
            faces_of.setdefault(key, []).append(i)
    layer = me.uv_layers.new(name=LAYER)
    me.uv_layers.active = layer
    index = {tuple(sorted(e.vertices)): e.index for e in me.edges}
    seams = [e.use_seam for e in me.edges]
    for e in me.edges:
        e.use_seam = False
    for key, faces in faces_of.items():
        cut = len({tube[i] for i in faces}) > 1
        if len(faces) == 2 and not cut:                # the seam runs between two faces on its two sides
            a, b = (around(tube[i], me.polygons[i].center) for i in faces)
            cut = abs(a - b) > math.pi
        me.edges[index[tuple(sorted(key))]].use_seam = cut
    for o in bpy.context.selected_objects:
        o.select_set(False)
    body.hide_set(False)
    body.select_set(True)
    bpy.context.view_layer.objects.active = body
    for p in me.polygons:
        p.select = p.index in tube
    for v in me.vertices:
        v.select = False
    bpy.context.tool_settings.mesh_select_mode = (False, False, True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.uv.unwrap(method="MINIMUM_STRETCH", iterations=60, fill_holes=True, margin=0.0)
    bpy.ops.object.mode_set(mode="OBJECT")
    layer = me.uv_layers[LAYER]
    got = np.empty(len(me.loops) * 2)
    layer.data.foreach_get("uv", got)
    got = got.reshape(-1, 2)
    # the pieces the cuts leave
    up = {i: i for i in tube}

    def root(i):
        while up[i] != i:
            up[i] = up[up[i]]
            i = up[i]
        return i

    for key, faces in faces_of.items():
        if not me.edges[index[tuple(sorted(key))]].use_seam:
            for i in faces[1:]:
                up[root(i)] = root(faces[0])
    pieces = {}
    for i in tube:
        pieces.setdefault(root(i), []).append(i)
    out, stretch, turned = np.zeros_like(got), [], []
    for piece in pieces.values():
        grads, sizes = [], []
        for i in piece:
            p, along = me.polygons[i], axes[tube[i]][1]
            loops = list(p.loop_indices)
            x = np.array([me.vertices[me.loops[k].vertex_index].co[:] for k in loops])
            q = got[loops]
            n = np.array(p.normal[:])
            e1 = np.cross(n, np.array(along[:]))
            if np.linalg.norm(e1) < 1e-3:
                continue
            e1 /= np.linalg.norm(e1)                    # round the limb, seen from outside
            flat = np.c_[(x - x[0]) @ e1, (x - x[0]) @ np.cross(n, e1)]
            j = np.linalg.lstsq(flat, q - q[0], rcond=None)[0].T        # the map's way per metre on the face
            grads.append(j)
            sizes.append(p.area)
        if not grads:
            continue
        w = np.array(sizes)
        j = np.array(grads)
        # the turn and the size that bring the piece to metres with its rows round the limb
        c = (w * (j[:, 0, 0] + j[:, 1, 1])).sum() + 1j * (w * (j[:, 1, 0] - j[:, 0, 1])).sum()
        scale = math.sqrt(w.sum() / max(1e-12, (w * np.abs(np.linalg.det(j))).sum()))
        r = np.conj(c) / max(1e-12, abs(c)) * scale
        m = np.array([[r.real, -r.imag], [r.imag, r.real]])
        loops = [k for i in piece for k in me.polygons[i].loop_indices]
        q = got[loops] @ m.T
        out[loops] = q - np.floor(q.min(0))
        for g, a in zip(m @ j, w):
            s = np.linalg.svd(g, compute_uv=False)
            stretch.append((s[0], s[1], a))
            turned.append((abs(math.degrees(math.atan2(g[1, 0], g[0, 0]))), a))
    layer.data.foreach_set("uv", out.ravel())
    for e, was in zip(me.edges, seams):
        e.use_seam = was
    me.uv_layers.active = me.uv_layers[was_main]
    s, t = np.array(stretch), np.array(turned)

    def at(values, weights, share):
        order = np.argsort(values)
        return float(values[order][np.searchsorted(np.cumsum(weights[order]), share * weights.sum())])

    return {"faces": len(tube), "pieces": len(pieces), "scale_p5": round(at(s[:, 1], s[:, 2], .05), 2),
            "scale_p95": round(at(s[:, 0], s[:, 2], .95), 2), "turn_p50": round(at(t[:, 0], t[:, 1], .5)),
            "turn_p90": round(at(t[:, 0], t[:, 1], .9))}
