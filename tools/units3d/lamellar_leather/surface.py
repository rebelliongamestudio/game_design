"""Step 3 for both men: the atlas and what is baked from the import, with the mail soldier's `unwrap.py` and `bake.py`.
After `body.py`, in the same Blender: `run("lamellar", FOLDER)`; then `maps.py lamellar FOLDER` outside it.
"""
import bpy

from body import HERE, module
from source import Man

HIGH = {
    "lamellar": {"cuirass": (0, 17), "collar": (1, 18), "sleeve_l": (1,), "guard_l": (0,), "splint_l": (14,), "hose_l": (3,), "skirt": (7,),
                 "belt": (0,), "belt_end": (0,), "greave_l": (8,), "head": (5, 6, 12), "neck": (5,), "helmet": (4,), "hand_l": (1,), "shoe_l": (9,)},
    "leather": {"cuirass": (1,), "collar": (13,), "sleeve_l": (11,), "vambrace_l": (3, 22, 23), "hose_l": (4, 17), "skirt": (0,), "belt": (1,),
                "belt_end": (1,), "belt_tail": (1,), "head": (7, 21), "neck": (7, 21), "chinstrap": (16,), "helmet": (6,), "hand_l": (5,),
                "knee_l": (15,), "boot_l": (2,)}}
REACH = {"skirt": 0.016, "belt": 0.008, "belt_end": 0.008, "belt_tail": 0.008, "head": 0.006, "hand_l": 0.006, "collar": 0.010, "cuirass": 0.010,
         "sleeve_l": 0.014, "guard_l": 0.010, "splint_l": 0.008, "boot_l": 0.006, "shoe_l": 0.006, "knee_l": 0.008, "helmet": 0.006, "chinstrap": 0.005}
DENSITY = {"head": 1.55, "neck": 0.5, "helmet": 0.9, "hand": 1.1, "cuirass": 1.25, "collar": 1.1, "guard": 1.25, "sleeve": 0.95, "skirt": 0.9,
           "hose": 0.7, "buckle": 1.1, "belt": 1.1, "boot": 0.95}
SHARP = {"plate": 38, "steel": 38, "buckle": 38, "leather": 45, "cloth": 60, "collar": 60, "skin": 60, "hose": 80, "lames": 32, "jerkin": 32}


def unwrap(man):
    m = module("mail_unwrap", HERE.parent / "mail_soldier" / "unwrap.py")
    m.LOW, m.PREFIX, m.DENSITY, m.SHARP = man.key + "_low", man.key + "_lp_", DENSITY, SHARP
    return m.run()


def run(name, folder, what=("base", "normal", "ao")):
    man = Man(name)
    out = unwrap(man)
    m = module("mail_bake", HERE.parent / "mail_soldier" / "bake.py")
    m.LOW, m.PREFIX, m.TRIMMED, m.COUNT = man.key + "_low", man.key + "_lp_", man.key + "_t_%02d", man.parts
    m.MATERIAL = man.source(0).data.materials[0].name
    m.HIGH, m.REACH = HIGH[name], REACH
    others = [o for o in bpy.context.scene.objects if o.type == "MESH" and not o.hide_render and not o.name.startswith((m.PREFIX, man.key + "_t_"))]
    mirrored = []                                               # the shadow of the limbs that `join.py` mirrors
    for o in list(bpy.data.collections[m.LOW].objects):
        if "_l" in o.name[len(m.PREFIX):]:
            q = bpy.data.objects.new("shade_" + o.name, o.data.copy())
            q.scale = (-1, 1, 1)
            bpy.data.collections[man.work].objects.link(q)
            mirrored.append(q)
    for o in others:
        o.hide_render = True
    try:
        for q in mirrored:
            q.hide_render = True
        m.run(folder, [w for w in what if w != "ao"])
        for q in mirrored:
            q.hide_render = False
        if "ao" in what:
            shade(m, folder)
    finally:
        for o in others:
            o.hide_render = False
        for q in mirrored:
            bpy.data.meshes.remove(q.data)
    return out


def shade(m, folder):
    """The shadow in the folds, with both halves of him standing there."""
    from pathlib import Path
    sc = bpy.context.scene
    keep = sc.render.engine
    sc.render.engine, sc.cycles.samples = "CYCLES", 16
    for i in range(m.COUNT):
        bpy.data.objects[m.TRIMMED % i].hide_render = True
    try:
        m._ao(Path(folder))
    finally:
        for i in range(m.COUNT):
            bpy.data.objects[m.TRIMMED % i].hide_render = False
        sc.render.engine = keep
