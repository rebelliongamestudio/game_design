# The Blender kit under the dovecote (superseded)

A kit that modelled the settlement houses in Blender. The game's houses are now built without Blender (`tools/map3d/README.md`, "How the shipped meshes are made"), so a new building takes nothing from here.

What still reads this folder:

| Reader | Takes from `kit.py` |
| --- | --- |
| `tools/map3d/tripo_houses/tripo_houses.py`, for the dovecote | `_free_slot` (a place of its own in the scene for each model), `FOOT_M` (how deep a footing goes), `record` (writes the measured size into `houses.json` and `map3d_houses.csv`) |
| the same file's `build` and `export`, for the cottages and the byre, which the game no longer takes from it | the footing, the grime, `export` |

`scripts/map3d/town/map3d_houses.gd` and `tools/art_kit/extract_specs.py` hold the depth of a footing too and name `FOOT_M` as its source: the three stay the same.

`textures.py` fetches and tints the Poly Haven pictures (CC0) that `kit.py`'s own materials wear. Nothing the game ships needs them.
