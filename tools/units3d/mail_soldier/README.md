# The mail soldier (链甲兵): from the import to the game mesh

Issue #2442. He is to take the infantry's place later, on the infantry's own skeleton and with its clips; weapon and
shield are separate models (#2432), so none is part of him. He is not in the game yet.

Work files (git-ignored): `assets/3D/model_wip/blender_output/units/mail_soldier/`, of which
`mail_soldier_00_import.blend` is the import as it came: 44 parts, 880,000 faces, 0.98 high, in a T-pose.

## The steps

Each is run in the Blender that holds the work file, but for `maps.py`, which is run outside it.

| Step | What it does |
| --- | --- |
| `trim.py` | copies of the parts at the game's height (x 1.87: his joints then stand where the infantry's do), without the faces nobody can see |
| `build.py` | the game mesh, part by part. What bends (sleeves, hose, skirt, hem) and what the import cut up with grooves (greaves, forearm plates, straps, belt, the helmet's rim and nose bar) is laid anew as grids; the rest is reduced to a budget a part and held to the decimation kit's audit |
| `unwrap.py` | the atlas, and the mail's own map in metres for the scene's tile of rings (`infantry_arp/mail_maps.py`) |
| `bake.py` | colour and relief from the import, each part from its own, and the shadow in the folds |
| `maps.py` | the finished maps: metal and roughness by what a part is made of, evened colour, the masks of mail and tunic |
| `join.py` | one mesh `Mail_body`, one material; the face attribute `part` says which part a face is |

## What differs from the import

- The buckles of the greaves are on the outer side only; behind the knee there are two straps and no plate.
- The bar of the helmet follows the bridge of the nose 4 to 5 mm off it and ends at its tip.
- The import's metal and roughness are not used (it calls cloth half metal), nor its relief map (its patches look like
  stains on cloth); the relief is baked from its shape.
- The helmet's rim is one ring with 15 modelled rivets (the import has it in five pieces with torn joints).

## Size

One mesh, one material; an atlas of 4096 to work with, 2048 in the game (the infantry's size). The mail is drawn by the
scene's own tile of rings, where `mail_soldier_mail_mask.png` says so. The triangle count is what `join.py` prints.
