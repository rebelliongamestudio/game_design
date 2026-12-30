"""The militiaman's skirt under the clips of `tools/units3d/infantry_arp/falls.py`.

In the open Blender, on his work file with those clips made: `exec()` this file with `__file__` set and `FALLS` the
namespace falls.py was run in, then `cloth()`; `crossing()` says where a leg stands in the skirt.

The drape of his other clips (the source's own scripts, `scripts/` beside the .blend; README beside this file) hangs the
skirt round a man on his feet or on a knee, and does it well. Here he is also thrown, lies and sits. So a clip is draped
that way first, and then the skirt's ten chains of bones fall by themselves, drawn to that drape as far as his thighs
point down and his hips are upright: each chain is a string of points hung
from the belt, held to its neighbours as cloth is (they come together and part only as far as a loose wool goes), pulled down, and kept out of the legs, the seat and the ground. The clips that follow one another are laid end to
end (CHAINS), solved as one and cut apart again, so the skirt of a man on the ground is the same where his fall ends and
his rise begins; at the guard's ends it eases into the skirt the guard's own clip has.
"""
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector
from mathutils.bvhtree import BVHTree

CHAINS = [("CROUCH_IN", "BRACE", "CROUCH_OUT")]
for _way in ("BACK", "SIDE"):
    CHAINS += [("STANDBY_FALL_" + _way, "STANDBY_RISE_" + _way), ("DEFEND_FALL_" + _way, "DEFEND_RISE_" + _way),
               ("CROUCH_IN", "BRACE_FALL_" + _way, "BRACE_RISE_" + _way)]
N, SEG = 10, "abc"
SUBSTEPS, ROUNDS = 8, 6
GRAVITY, DRAG = 9.8, 0.25                                # m/s2; the share of its speed a point loses in a substep
WIDE = (0.55, 1.35)                                      # how near and how far two chains may be, of how far they are at rest
PAD = 0.018                                              # the cloth's points stay this far off the skin (it is straight between them), metres
FLOOR = 0.02
EASE = 6                                                 # frames over which the skirt leaves and meets the guard's


G = {}


def scripts():
    """The source's own cloth scripts, read once."""
    if not G:
        folder = Path(bpy.data.filepath).parent / "scripts"
        for name in ("p9_narrow", "p6_skirt", "p11_duel", "p12_falls"):
            G["__file__"] = str(folder / (name + ".py"))
            exec(open(G["__file__"]).read(), G)
    return G


def drape(chain):
    """The clips of `chain`, laid end to end, draped as a man on his feet is; keyed into each."""
    g, acts = scripts(), [bpy.data.actions[c] for c in chain]
    lengths = [int(a.frame_range[1]) for a in acts]
    whole = acts[0].copy()
    whole.name = "_CHAIN"
    theirs = [_curves(a) for a in acts]
    for key, fc in _curves(whole).items():
        _put(fc, [t[key].evaluate(f) if key in t else 0.0 for t, n in zip(theirs, lengths) for f in range(1, n + 1)])
    g["lie_axis"]("_CHAIN")
    made, at = _curves(bpy.data.actions["_CHAIN"]), 0
    for act, n in zip(acts, lengths):
        for key, fc in _curves(act).items():
            if "skirt_" in key[0] and key in made:
                _put(fc, [made[key].evaluate(at + f) for f in range(1, n + 1)])
        at += n
    bpy.data.actions.remove(bpy.data.actions["_CHAIN"])


def _put(fc, vals):
    fc.keyframe_points.clear()
    fc.keyframe_points.add(len(vals))
    fc.keyframe_points.foreach_set("co", [c for f, v in enumerate(vals, 1) for c in (f, v)])
    for kp in fc.keyframe_points:
        kp.interpolation = "LINEAR"
    fc.update()


def _name(k, s):
    return "skirt_%02d_%s" % (k, s)


def _curves(act):
    return {(fc.data_path, fc.array_index): fc for l in act.layers for s in l.strips for cb in s.channelbags for fc in cb.fcurves}


def _rest():
    """What does not change: the chains at rest, and the round bodies the cloth lies on: (bone, its two ends in the
    bone's own frame, how thick there)."""
    rig, body = FALLS["_rig"](), FALLS["_body"]()
    W, B = rig.matrix_world, rig.data.bones
    top = np.array([W @ B[_name(k, "a")].head_local for k in range(N)])
    ends = np.array([[W @ B[_name(k, s)].tail_local for s in SEG] for k in range(N)])
    kind = {g.index: g.name for g in body.vertex_groups}
    pts, sort = np.array([body.matrix_world @ v.co for v in body.data.vertices]), {}
    for v in body.data.vertices:
        own = [g for g in v.groups if kind[g.group] in B]
        if own:
            sort.setdefault(kind[max(own, key=lambda g: g.weight).group], []).append(v.index)
    round_ = []
    for s in (".l", ".r"):
        for a, b, groups in (("c_thigh_fk", "c_leg_fk", ("thigh_twist", "thigh_stretch")), ("c_leg_fk", "c_foot_fk", ("leg_stretch", "leg_twist"))):
            A, C = (np.array(W @ B[n + s].head_local) for n in (a, b))
            ids = [i for g in groups for i in sort.get(g + s, [])]
            t = np.clip(((pts[ids] - A) @ (C - A)) / ((C - A) @ (C - A)), 0, 1)
            r = np.linalg.norm(pts[ids] - (A + t[:, None] * (C - A)), axis=1)
            near = lambda lo, hi: float(np.percentile(r[(t >= lo) & (t <= hi)], 85))
            hung = np.concatenate([ends[:, 0], (top + ends[:, 0]) / 2, (ends[:, 0] + ends[:, 1]) / 2])
            t2 = np.clip(((hung - A) @ (C - A)) / ((C - A) @ (C - A)), 0, 1)      # where it hangs at rest is not in the leg
            free = float(np.linalg.norm(hung - (A + t2[:, None] * (C - A)), axis=1).min()) - PAD
            round_.append((a + s, b + s, min(near(0.1, 0.4), free), near(0.7, 1.0)))
    return top, ends, round_


def _stage(chain):
    """The pose of what moves the skirt, a frame of the chain at a time: the belt's turn and place, the legs' joints."""
    rig, sc = FALLS["_rig"](), bpy.context.scene
    W, out = rig.matrix_world, []
    joints = ("c_thigh_fk", "c_leg_fk", "c_foot_fk")
    for clip in chain:
        act = bpy.data.actions[clip]
        FALLS["show"](rig, act)
        for f in range(1, int(act.frame_range[1]) + 1):
            sc.frame_set(f)
            pb = rig.pose.bones
            M = W @ pb["root.x"].matrix @ rig.data.bones["root.x"].matrix_local.inverted() @ W.inverted()
            skirt = np.array([[W @ pb[_name(k, s)].tail for s in SEG] for k in range(N)])
            out.append((np.array(M), {n + s: np.array(W @ pb[n + s].head) for n in joints for s in (".l", ".r")}, skirt))
    return out


def solve(stage, more):
    """Where the points of the chains are, frame by frame: (frames, N, 4, 3), the belt's first. `more`: how much further
    than PAD each point stays off the legs on each frame, metres."""
    top, ends, bodies = _rest()
    rest = np.concatenate([top[:, None], ends], 1)
    length = np.linalg.norm(np.diff(rest, axis=1), axis=2)                        # of each bone
    wide = np.linalg.norm(rest - np.roll(rest, -1, 0), axis=2)                  # to the next chain
    belt = lambda M: rest[:, 0] @ M[:3, :3].T + M[:3, 3]
    x = np.concatenate([belt(stage[0][0])[:, None], stage[0][2]], 1)
    old, dt, out = x.copy(), 1 / 30 / SUBSTEPS, []
    frames = range(len(stage))
    hang = rest[:, 1] - rest[:, 0]
    for f in frames:
        a, b = stage[max(f - 1, 0)], stage[f]
        for step in range(1, SUBSTEPS + 1):
            u = step / SUBSTEPS
            M = a[0] * (1 - u) + b[0] * u
            legs = {n: a[1][n] * (1 - u) + b[1][n] * u for n in a[1]}
            v = (x - old) * (1 - DRAG)
            old = x.copy()
            x = x + v
            x[:, 1:, 2] -= GRAVITY * dt * dt
            x[:, 0] = belt(M)
            seat = M[:3, :3] @ rest[:, 0].mean(0) + M[:3, 3]
            out_way = x[:, 0] - seat
            out_way /= np.linalg.norm(out_way, axis=1)[:, None]
            down = _down(legs)
            out_way -= (out_way @ down)[:, None] * down                           # each chain's own side of the two legs
            out_way /= np.linalg.norm(out_way, axis=1)[:, None]
            stiff = x[:, 0] + hang @ M[:3, :3].T                                  # the belt holds the cloth's first span a little
            x[:, 1] += (stiff - x[:, 1]) * 0.02
            upright = min(max((-down[2] - 0.15) / 0.3, 0.0), 1.0)
            upright *= min(max((M[2, 2] - 0.35) / 0.35, 0.0), 1.0)                # on hands and knees it falls over his back
            x[:, 1:] += (a[2] * (1 - u) + b[2] * u - x[:, 1:]) * upright * 0.3
            for _ in range(ROUNDS if upright < 1 or more[f].any() else 0):
                d = x - np.roll(x, -1, 0)                                         # no further from the next chain than the cloth is wide
                n = np.linalg.norm(d, axis=2)
                over = (np.maximum(n - wide * WIDE[1], 0) + np.minimum(n - wide * WIDE[0], 0)) / np.maximum(n, 1e-6)
                over[:, 0] = 0
                x -= 0.5 * over[..., None] * d
                x += 0.5 * np.roll(over[..., None] * d, 1, 0)
                moved = _off(_around(x, legs, bodies, out_way, down, more[f]), legs, bodies, more[f])[:, 1:] - x[:, 1:]                   # put out, not thrown out
                x[:, 1:] += moved
                old[:, 1:] += moved
                x[:, 1:, 2] = np.maximum(x[:, 1:, 2], FLOOR)
                x[:, 0] = belt(M)
                for j in range(3):                                                # each bone as long as it is
                    d = x[:, j + 1] - x[:, j]
                    x[:, j + 1] = x[:, j] + d * (length[:, j] / np.maximum(np.linalg.norm(d, axis=1), 1e-6))[:, None]
        out.append(x.copy())
    return np.array(out), rest


def _down(legs):
    """The way the two thighs go between them."""
    d = sum((legs["c_leg_fk" + s] - legs["c_thigh_fk" + s]) for s in (".l", ".r"))
    return d / max(np.linalg.norm(d), 1e-6)


def _around(x, legs, bodies, out_way, down, more):
    """The points moved each to its own side of the two thighs, so the skirt goes round the pair and never between."""
    x = x.copy()
    most = np.full(x.shape[:2], -1e9)
    for a, b, ra, rb in bodies:
        if a.startswith("c_thigh"):
            A, C = legs[a], legs[b]
            t = np.clip(((x - A) @ down) / max((C - A) @ down, 0.12), 0, 1)
            most = np.maximum(most, np.einsum("kjc,kc->kj", A + t[..., None] * (C - A), out_way) + ra * (1 - t) + rb * t + more)
    short = np.maximum(most - np.einsum("kjc,kc->kj", x, out_way), 0)
    short[:, 0] = 0
    return x + short[..., None] * out_way[:, None] * 0.5


def _off(x, legs, bodies, more):
    """The points moved out of the legs, one leg bone after the other, and with them the middles of the bones and of the
    cloth between two chains."""
    x = x.copy()
    for a, b, ra, rb in bodies:
        A, C = legs[a], legs[b]
        for how in ("point", "down", "round"):
            of = (lambda v: v) if how == "point" else (lambda v: (v[:, :-1] + v[:, 1:]) / 2) if how == "down" else (lambda v: (v + np.roll(v, -1, 0)) / 2)
            p = of(x)
            t = ((p - A) @ (C - A)) / ((C - A) @ (C - A))
            above = (t < 0) & a.startswith("c_thigh")                             # over the hip it is the belt that holds the cloth
            t = np.clip(t, 0, 1)
            d = p - (A + t[..., None] * (C - A))
            n = np.linalg.norm(d, axis=-1)
            r = ra * (1 - t) + rb * t + PAD + of(more)
            push = (np.where(above, 0, np.maximum(r - n, 0)) / np.maximum(n, 1e-6))[..., None] * d
            if how != "down":
                push[:, 0] = 0
            if how == "point":
                x += push
            elif how == "down":
                x[:, 1:] += push * 0.7
                x[:, 1:-1] += push[:, 1:] * 0.3
            else:
                x += push * 0.5
                x += np.roll(push, 1, 0) * 0.5
    return x


def _turn(way, along):
    """The turn whose y goes `way` and whose x is as near `along` as that leaves."""
    y = Vector(way).normalized()
    x = Vector(along)
    x = (x - y * x.dot(y)).normalized()
    return Matrix((x, y, x.cross(y))).transposed().to_quaternion()


def lay(chain, x, rest):
    """Key the chains' bones through the points, in every clip of the chain but a lead-in."""
    rig, sc = FALLS["_rig"](), bpy.context.scene
    W, Wi, B, pb = rig.matrix_world, rig.matrix_world.inverted(), rig.data.bones, rig.pose.bones
    names = [[_name(k, s) for s in SEG] for k in range(N)]
    guard = lambda clip: "DEFEND" if clip.startswith("DEFEND") else "STANDBY"
    own = {}
    for g in ("STANDBY", "DEFEND"):
        at = _curves(bpy.data.actions[g])
        own[g] = {n: Quaternion([at['pose.bones["%s"].rotation_quaternion' % n, i].evaluate(1) for i in range(4)]) for r in names for n in r}
    base = {names[k][j]: _turn(rest[k, j + 1] - rest[k, j], rest[(k + 1) % N, j + 1] - rest[k - 1, j + 1]).inverted() @ (W @ B[names[k][j]].matrix_local).to_quaternion()
            for k in range(N) for j in range(3)}
    at = 0
    for i, clip in enumerate(chain):
        act = bpy.data.actions[clip]
        n = int(act.frame_range[1])
        if chain[1] != "BRACE" and not (i == 0 and len(chain) == 3):
            FALLS["show"](rig, act)
            keys = {m: [] for r in names for m in r}
            for f in range(1, n + 1):
                sc.frame_set(f)
                p = x[at + f - 1]
                world = {(k, j): _turn(p[k, j + 1] - p[k, j], p[(k + 1) % N, j + 1] - p[k - 1, j + 1]) @ base[names[k][j]] for k in range(N) for j in range(3)}
                root = (W @ pb["root.x"].matrix).to_quaternion()
                share = 0.0                                                       # of the guard's own skirt
                if i == 0:
                    share = max(share, 1 - (f - 1) / EASE)
                if i == len(chain) - 1 and not clip.startswith("BRACE"):
                    share = max(share, 1 - (n - f) / EASE)
                share = share * share * (3 - 2 * share) if share > 0 else 0.0
                for k in range(N):
                    for j in range(3):
                        m = names[k][j]
                        up = B[m].parent
                        above = root if j == 0 else world[k, j - 1]
                        local = (up.matrix_local.inverted() @ B[m].matrix_local).to_quaternion()
                        q = local.inverted() @ above.inverted() @ world[k, j]
                        q = q.slerp(own[guard(clip)][m], share) if share else q
                        if keys[m] and q.dot(keys[m][-1]) < 0:
                            q.negate()
                        keys[m].append(q)
            curves = _curves(act)
            for m, qs in keys.items():
                for c in range(4):
                    fc = curves['pose.bones["%s"].rotation_quaternion' % m, c]
                    _put(fc, [q[c] for q in qs])
        at += n


def crossing(clips, where=None):
    """clip -> the frames in which a leg stands in the skirt above its hem, as the game skins it, with how many faces.
    `where` (a dictionary) is given the skirt's bones there: (clip, frame) -> their names."""
    rig, body, sc = FALLS["_rig"](), FALLS["_body"](), bpy.context.scene
    kind = {g.index: g.name for g in body.vertex_groups if g.name in rig.data.bones}
    main = [kind.get(max((g for g in v.groups if g.group in kind), key=lambda g: g.weight).group, "") for v in body.data.vertices]
    hem = 0.06 + min((body.matrix_world @ v.co).z for v in body.data.vertices if main[v.index].startswith("skirt"))
    faces = [tuple(p.vertices) for p in body.data.polygons]
    cloth_ = [f for f in faces if all(main[v].startswith("skirt") and (body.matrix_world @ body.data.vertices[v].co).z > hem for v in f)]
    legs = [f for f in faces if all(main[v].startswith(("thigh", "leg_")) for v in f)]
    out = {}
    for clip in clips:
        act = bpy.data.actions[clip]
        FALLS["show"](rig, act)
        for f in range(1, int(act.frame_range[1]) + 1):
            sc.frame_set(f)
            pts = [tuple(p) for p in FALLS["_drawn"]()[0]]
            both = BVHTree.FromPolygons(pts, cloth_).overlap(BVHTree.FromPolygons(pts, legs))
            hit = {b for _a, b in both}
            if hit:
                out.setdefault(clip, []).append((f, len(hit)))
                if where is not None:
                    where[clip, f] = {main[v] for a in {a for a, _b in both} for v in cloth_[a]}
    return out


def _wider(more, where, chain, by=0.012, most=0.06):
    """`more` with the points about each place a leg came through kept a little further off, and those of the frames beside it."""
    add, at = np.zeros_like(more), 0
    for clip in chain:
        for (c, f), bones in where.items():
            if c == clip:
                for b in bones:
                    k, j = int(b.split("_")[1]), SEG.index(b[-1])
                    add[at + f - 1, k, j:j + 2] = by
        at += int(bpy.data.actions[clip].frame_range[1])
    out = add.copy()
    for d, u in ((1, 0.75), (2, 0.5), (3, 0.25)):
        out[d:] = np.maximum(out[d:], add[:-d] * u)
        out[:-d] = np.maximum(out[:-d], add[d:] * u)
    return np.minimum(more + out, most)


def _skirt(clip, f):
    """The turn of every skirt bone on frame `f` of a clip."""
    at = _curves(bpy.data.actions[clip])
    return {_name(k, s): Quaternion([at['pose.bones["%s"].rotation_quaternion' % _name(k, s), i].evaluate(f) for i in range(4)]) for k in range(N) for s in SEG}


def _ease(clip, to, end=False, over=8):
    """Bring the skirt of a clip's first frame (its last with `end`) to `to`, over so many frames."""
    act = bpy.data.actions[clip]
    n, curves = int(act.frame_range[1]), _curves(act)
    for d in range(over):
        f = n - d if end else 1 + d
        u = 1 - d / over
        now = _skirt(clip, f)
        for m, q in now.items():
            want = to[m] if q.dot(to[m]) >= 0 else -to[m]
            q = q.slerp(want, u * u * (3 - 2 * u))
            for c in range(4):
                curves['pose.bones["%s"].rotation_quaternion' % m, c].keyframe_points[f - 1].co.y = q[c]
    for (path, _i), fc in curves.items():
        if "skirt_" in path:
            fc.update()


def meet(chain):
    """Where two clips of the chain meet, or one meets the held kneel, the skirt is the same in both."""
    if chain[1] == "BRACE":
        kneel = _skirt("BRACE", 1)
        _ease("BRACE", kneel, end=True)
        _ease("CROUCH_IN", kneel, end=True)
        _ease("CROUCH_OUT", kneel)
        return
    fall, rise = chain[-2:]
    _ease(rise, _skirt(fall, int(bpy.data.actions[fall].frame_range[1])))
    if fall.startswith("BRACE"):
        kneel = _skirt("BRACE", 1)
        _ease(fall, kneel, over=5)
        _ease(rise, kneel, end=True)


def cloth(chains=None, tries=6):
    """Drape the clips; returns what is left of crossing() in them."""
    left = {}
    for chain in chains or CHAINS:
        drape(chain)
        stage = _stage(chain)
        more, best = np.zeros((len(stage), N, 4)), None
        for i in range(tries + 1):
            x, rest = solve(stage, more)
            lay(chain, x, rest)
            where = {}
            got = crossing(chain, where)
            count = sum(n for v in got.values() for _f, n in v)
            if best is None or count < best[0]:
                best = (count, x, got)
            if not count or i == tries:
                break
            more = _wider(more, where, chain)
        lay(chain, best[1], rest)
        meet(chain)
        left[" + ".join(chain)] = best[2]
    return left
