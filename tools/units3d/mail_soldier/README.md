# The mail soldier (链甲兵): from the import to the game mesh

Issue #2442. He is to take the infantry's place later, on the infantry's own skeleton and with its clips; weapon and
shield are separate models (#2432), so none is part of him. He is not in the game yet.

Work files (git-ignored): `assets/3D/model_wip/blender_output/units/mail_soldier/`, of which
`mail_soldier_00_import.blend` is the import as it came: 44 parts, 880,000 faces, 0.98 high, in a T-pose.

## The steps

`trim.py` to `join.py` (but for `maps.py`) and `scene.py` are run in the Blender that holds the work file, the rest outside it.

| Step | What it does |
| --- | --- |
| `trim.py` | copies of the parts at the game's height (x 1.87: his joints then stand where the infantry's do), without the faces nobody can see |
| `build.py` | the game mesh, part by part. What bends (sleeves, hose, skirt, hem) and what the import cut up with grooves (greaves, forearm plates, straps, belt, the helmet's rim and nose bar) is laid anew as grids; the rest is reduced to a budget a part and held to the decimation kit's audit |
| `unwrap.py` | the atlas, and the mail's own map in metres for the scene's tile of rings (`infantry_arp/mail_maps.py`) |
| `bake.py` | colour and relief from the import, each part from its own, and the shadow in the folds |
| `maps.py` | the finished maps: metal and roughness by what a part is made of, evened colour, the masks of mail and tunic |
| `join.py` | one mesh `Mail_body`, one material; the face attribute `part` says which part a face is |
| `scene.py`, `rig.py` | he is set on the infantry's rig: his joints moved to where that skeleton has them, and what each vertex follows |
| `export.py` | the game's `.glb`: the infantry's own file, skeleton and 37 clips byte for byte, with his body in it |
| `measure.py`, `pose.py`, `side_by_side.gd` | the check: layers, ground and soles in every clip beside the infantry's, and the pictures of both for a film |

`glb.py` reads a `.glb` for the last four. How each is run stands in its head.

## The rig

- The skeleton is the infantry's and does not move; the body moves onto it. He keeps 8 mm more at each knee and 14 mm at
  each ankle, since greaves and shoes are thicker than the infantry's boots; the heel is rounded as the infantry's is.
- A plate follows one bone as a whole: the forearm plate the roll of the hand, the greave the shin. Twist lies where it is
  not seen: the arm's under the armhole, the forearm's inside its plate, the thigh's under the hem.
- Skirt, hem and the top of the hose go over to the thighs by one rule of height, so none comes through another.
- The game's rest pose is the guard (`GARRISON`'s first frame), as the infantry's. Each vertex lies there where it comes
  nearest, over all clips, to being bent once from the straight pose.
- The file has no sword and no shield; the sockets `cc_weapon.r` and `cc_weapon.l` are the infantry's.

## What differs from the import

- The buckles of the greaves are on the outer side only; behind the knee there are two straps and no plate.
- The bar of the helmet follows the bridge of the nose 4 to 5 mm off it and ends at its tip.
- The import's metal and roughness are not used (it calls cloth half metal), nor its relief map (its patches look like
  stains on cloth); the relief is baked from its shape.
- The helmet's rim is one ring with 15 modelled rivets (the import has it in five pieces with torn joints).

## Size

One mesh, one material; an atlas of 4096 to work with, 2048 in the game (the infantry's size). The mail is drawn by the
scene's own tile of rings, where `mail_soldier_mail_mask.png` says so. The triangle count is what `join.py` prints.
