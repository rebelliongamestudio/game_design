# The dovecote from Tripo 3D

How to build the dovecote again, the one building with Tripo's shape. Every other one is built by hand (`tools/map3d/README.md`, "How the shipped meshes are made"), and so is every new one.

## Sources

| step | where |
| --- | --- |
| reference picture | `tools/map3d/gen_house_refs.py` → `assets/3D/model_wip/comfy-out/buildings/<type>/references/<type>_ref_<model>[_vN].png` |
| Tripo generation | by hand, in Tripo's web studio: single image, high-detail model, texture 2K, de-lighting ON, PBR, private |
| GLB | `assets/3D/model_wip/tripo_inbox/buildings/dovecote/dovecote_tripo.glb` (git-ignored; about five million triangles, 4K PBR) |

## Run

In the open Blender, through the Blender MCP. `tripo_houses.py`'s last part does it (`ROUND` holds its numbers), in two halves with one step outside Blender between them, because Blender's Python has neither PIL nor scipy:

```python
T = {}; exec(open("<repo>/tools/map3d/tripo_houses/tripo_houses.py").read(), T)
T["round_load"]("dovecote")      # the source as dovecote_hd, on a free cell
T["round_build"]("dovecote")     # the near level and the far levels' outlines, baked
```

```bash
python3 tools/map3d/tripo_houses/grade_atlas.py dovecote
```

```python
T["round_finish"]("dovecote")    # the lantern, the second level, posts, footings, roof and wall
T["round_export"]("dovecote")    # dovecote.glb, the CSV's sizes, houses.json
```

Then `Godot --headless --path . --import`, and `tools/map3d/build_pack.sh` where the size has changed. A headless import can drop the renderer's lines of `project.godot`: leave that file as it was.

**Never run `build_all` or `export_all`.** `JOBS` still holds the cottages and the byre, which the game now takes from `tools/map3d/cottages/`, and `export_all` would write over them.

It needs the decimation kit of the `blender-decimate-quality` skill (`DECIKIT`). The model is worked in the source's own units, the
building about 1 high, and comes to metres at export. What it takes from `tools/map3d/blender_houses/` is in that README.

## What it does

* **The near level** is the source's voxel shell collapsed in halving passes. The shell closes the
  pigeon holes, so they are cut in again: a ring of rays finds them on the source, and each is a
  wedge-shaped box taken out of the wall.
* **Normal, colour and roughness are baked** from the source through a cage pushed out along the
  smooth normals. The game's material uses the colour and the normal.
* **The lantern is opened.** The shell's posts are thick and leave only slits; what lies between
  the lantern's floor and its ceiling is cut away, the stubs are closed level, and six thin posts
  stand in their place, wearing a patch of the door's boards.
* **The second level** is a collapse of the near one. **The third and the fourth** are the
  building's outline turned round its axis, 24 and 10 sides, on a strip of the same atlas above the
  near level's islands; the third is baked, the fourth shares its rows.
* **The footing** is a plain round wall 18 m deep that repeats two rows of the wall from the strip.
* **The colours** of the bake are brought to the new houses' stone, slate and timber by
  `grade_atlas.py`, which also writes the game's two pictures (`dovecote_atlas.jpg`,
  `dovecote_nrm.jpg`).
* **One mesh, eight surfaces**: each level's roof and wall, named `hh_roof<n>_dovecote` and
  `hh_wall<n>_dovecote` for `house_lods_import.gd`.

**What a rebuild gives.** The same shape, but not the same atlas: the packing of its islands turns on differences of a ten-millionth in the points, which depend on where in the scene the model stands while it is cut. So a rebuild replaces the mesh and both pictures together.

**The kit's audit** (`round_finish` returns it) passes for the second level. For the near level
against the shell it reports two things, and both are meant: the largest deviation is 2.2 % of the
diagonal against a limit of 2 %, because the holes are cut deeper than the shell has them, and the
model is two parts where the shell is one, because the open lantern parts the little roof from the
body.
