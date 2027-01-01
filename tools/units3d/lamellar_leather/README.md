# The lamellar and the leather soldier (札甲兵, 皮甲兵): from the import to the game mesh

Issue #2473. Two bodies on the infantry's skeleton with its 37 clips, the sword arm mended in eleven of them as on the mail
soldier in the game (`../militia_cloth/clips.py`). They are made the mail soldier's way: `../mail_soldier/README.md` says how
and why, and its scripts do the work. This folder holds what differs. They are not in the game yet.

Work files (git-ignored): `assets/3D/model_wip/blender_output/units/lamellar_soldier/` and `leather_soldier/`, of which
`*_00_import.blend` holds both imports as they came. In Blender each man's objects begin with his key, `lam_` or `lea_`.

## The steps

| Step | Runs in | What it does |
| --- | --- | --- |
| `shapes.py` | both | the lines on the two men that several steps read: jaw, throat, the cuirass's neck |
| `source.py` | Blender | copies of the import's parts at the game's height (x 1.87), and the rays and colours the later steps read |
| `../mail_soldier/trim.py` | Blender | drops the faces nobody can see: `run(work, into, source, trimmed, count, scale)` with his names |
| `body.py` | Blender | the game mesh. Cuirass, collar, sleeves, hose, skirt, belt, plates and straps are laid anew as grids; head, helmet, hand, shoe or boot are reduced, each held to the decimation kit's audit |
| `surface.py` | Blender | atlas and bakes, by `unwrap.py` and `bake.py` of the mail soldier |
| `maps.py` | Python | the finished maps; one part can hold steel, cord and leather, told apart by the import's colour and by the place |
| `join.py` | Blender | one mesh, one material; `dump` writes what the rig needs, with the infantry's skeleton from the mail soldier's `rig_in.npz` |
| `rig.py` | Python | where his joints and fingers lie in the import, and what the parts follow that the mail soldier does not have |
| `../militia_cloth/clips.py` | Python | the mended clips, from the mail soldier's `gear/infantry.glb` into a file that `rig.py`, `export.py` and `measure.py` read |
| `../mail_soldier/export.py`, `measure.py`, `side_by_side.gd` | Python, Godot | the `.glb`, the check of every clip, the film and the review pictures |

Only the left arm and leg are made. `join.py` mirrors them onto the same place in the atlas, so both sides share its pixels;
the shadow bake has the mirrored limbs standing there too.

## What differs from the import

- Lamellar: the leather edge at the neck is as wide behind as in front; the greaves' buckles are on the outer side only;
  the bar of the helmet follows the bridge of the nose; the strap above the elbow is one band, 4 cm up from the bend, where
  a raised forearm does not fold it in.
- Leather: the bands of the cuirass behind are made from the front's, and the heavy pale threads behind are replaced by
  whip stitches as fine as the front's.
- Both: the throat below `shapes.THROAT` is not the import's, which ends in rags there, but the head's own edge drawn down
  into the collar, in one calm tone of his skin. Behind the leather man's chin strap lies a strip of skin.
- The import's metal and roughness are not used. The cloth has the colour of the three views.

## The rig

- The cuirass takes the infantry's weights without those of head and neck (his hood hangs there), and stays stiff about the
  neck's opening. What lies under its edge, collar and throat, stays there; what stands free goes with the neck.
  Its sides stay with the trunk when an arm rises, and the edges of the leather man's shoulders go with the sleeves.
- Belt end and elbow strap move as the spot of cloth right under them (`lie_on`), not as its nearest points.
- The lamellar man's sleeve is open below the forearm's plate, so the cloth itself takes the forearm's roll, from the elbow on.
- Skirt and hose go over to the thighs as the mail soldier's do, over a longer stretch: on quilted cloth one sees the seams
  break where it bends. Behind, the cloth keeps more to the pelvis, so it hangs when he squats.

## Size

Lamellar 15,539 triangles, leather 15,500; one mesh, one material, an atlas of 4096 to work with and 2048 in the game.
Left out on purpose: weapons and shields, and an entry in the game's tables.
