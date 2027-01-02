# 3D military units

Every unit piece on the 3D map is one glTF per arm, holding the figure, its skeleton and its
clips. `assets/3D/units/army_models.tres` names the .glb an arm wears (couriers:
`courier_models.tres`) and `data/screens/map3d/army_art.csv` its stride and phase map. Each
arm is built by its own folder here; read that folder's README to rebuild it. A new Tripo model reaches `tripo_inbox` through
`tools/art_pipeline/` (the Tripo canvas line); the `tripo/` subfolders some arms still read are the
older layout.

| Arm | Game file | Built by |
| --- | --- | --- |
| infantry | `assets/3D/units/infantry/`, its maps in `mail_soldier/` | `mail_soldier/` (the body, and `install.py`), on the clips and with the gear of `infantry_arp/` |
| heavy infantry | `assets/3D/units/heavy_infantry/` | `infantry_arp/` |
| militia (the archers' man with the infantry's sword, shield, skeleton and clips) | `assets/3D/units/militia/` | `militia_cloth/` |
| archers | `assets/3D/units/archers/` | `archer_parts/` |
| cavalry | `assets/3D/units/cavalry/` | `cavalry_arp/` |
| artillery | `assets/3D/units/artillery/` | `artillery_arp/` |
| commander (a figure, not an arm) | `assets/3D/units/commander/commander.glb` | `commander_arp/` |
| royal household (the armoured cavalryman) | `assets/3D/units/armoured_cavalry/` | `armoured_cavalry/` (`game_export.py` over `cavalry_arp/`'s) |
| courier | `assets/3D/units/courier/courier.glb` | model: `courier/` (`build.py` is the one command); rig and clips: `courier_rig/` |
| scale infantry (the scale soldier: #2474) | `assets/3D/units/scale_infantry/` | `scale_soldier/` (`install.py`) |
| halberdier (the spearman with a halberd: #1901) | `assets/3D/units/halberdier/` | `halberdier/` (`game_export.py` over `spearman/`'s) |
| spearman | `assets/3D/units/spearman/` | `spearman/` (`game_export.py` over `infantry_arp/`'s) |
| axemen (the infantry's body with the hand axe and their own clips) | `assets/3D/units/axemen/`, its maps in `mail_soldier/` | `mail_soldier/`, on the clips and with the gear of `axemen/` |
| spy (rides as a courier) | `assets/3D/units/spy/spy.glb` | `spy_arp/` |
| field camp | none: the camps on the map are `tools/map3d/soldier_camp/`'s | `field_camp/` |

Shared by several arms:

- `short_sword/`: the straight crossguard of the sword of the infantry, the militia, the heavy and the scale infantry.
- `soldier_arp/`: the foot arms' turns on the spot, hit reactions, planted blocks and cheer.
- `archer_arp/`: the post-import scripts the units' `.glb.import` files name, and the transplant of a MARCH from one file to another.
- `armour_review.gd`: every man side by side in the map's own sun and sky, by day, dusk and night, for his steel against
  his cloth and leather; `helpers/steel_map.py` marks the grey plates of an atlas as steel, whole pieces at a time. What the
  map makes of the mark: `scenes/map3d/materials/steel.gdshaderinc`.
- `helpers/`: `crisp_atlas.py`, `loop_seam.py`, `shoot_glb.py`, `cloth_mask.py`,
  `bench_pivot_solve.gd`: atlas, loop, photograph and cloth helpers, and a bench; `glb_io.py`: a .glb read and written as its
  JSON and its binary part; `march_frames.gd` and `pivot_frames.gd`: pictures of an arm's MARCH over striped ground and of its turns; `quadkit.py`: the quad modelling kit and its `audit_game` gate for a game mesh (`field_camp/` builds with it); `march_gait_review.gd` with `data/cavalry_march_phase.json`: a gait review strip for one
  arm's MARCH against the cavalry contract's measured atlas.
- `refs/`: the ComfyUI reference sheets (`gen_cavalry_v2.py` holds the graphs and calls;
  `gen_arm_refs.py` and `gen_courier_designs.py` use it).
- `legacy/`: the older pipelines' modules that current pipelines still import (below). A script that
  imports one puts `legacy/` on `sys.path`; the module names are unchanged.

Work files (`.blend`, Tripo downloads, the scripts that sit beside a `.blend`) live in the
git-ignored work folders `assets/3D/model_wip/` and `assets/3D/units/*/model_wip/` on the
machine that made them; a README naming one of those files names a local file, not a lost one.

## Rules

- **No base** (`docs/design/ART_DIRECTION.md`, "The world is one picture"). The feet stand on the ground plane; the runtime
  seats a piece on its own half extents (`Map3DUnits.stand_extent`).
- Joint positions and sizes come from measuring the model, never from fixed metres; the runtime
  measures each model's height and half width off its meshes.
- A realm tint's mask (`*_tunic_mask.png`, `*_trapper_mask.png`) imports as BC4 with mipmaps: VRAM
  Compressed, channel pack Optimized, green and blue remapped to Zero, so that red is packed alone.
  Without the remap a grey picture becomes DXT1, whose coarser steps show first at the mask's edge,
  where the realm's colour is cut.

## Blender traps

**`ob.bound_box` is a cache.** In background Blender nothing refreshes it
between an operator and the next read, so a mesh that has just had a
rotation applied still reports its old box. `bounds()` measures the
vertices.

**The glTF importer leaves every object in QUATERNION rotation mode**, where
assigning `rotation_euler` changes nothing and `transform_apply` then
reports `FINISHED` having baked an identity. A silent failure with no error
anywhere. `place()` turns through the matrix instead.

**Nothing raises when weighting fails.** Bone heat prints a *warning*, leaves
the vertices bare, and the glTF exporter quietly invents a `neutral_bone` to
park them on. The file exports, imports, plays its animations and does
not move. `skin()` therefore
measures the share of vertices no real bone holds and falls back to
`weight_by_distance` (nearest three bone segments, distance to the fifth).
The mesh is run through `validate()` first, because "Mesh is not valid" is
what makes heat refuse to solve at all.

**A prop welded to the body tears in two.** The kite shield rests against the
man's side, so heat flows into it from the chest and the hip: half the
shield belongs to the arm, half to the body, and the first frame that turns
one against the other shears the plate. `rigid_props` pins it whole to the
forearm, and the left arm is moved at the CLAVICLE, above everything the box
caught, so the assembly swings as one piece and the shoulder still deforms.
The spear and the lance are pinned the same way but by a fitted cylinder
(`weapon_seed` seeds the axis; `weapon_lock_below_m` cuts it off below the
grip, or the lance's own axis carries on into the horse and welds a stripe
of barrel to the rider's glove).

## Older pipelines

These built pieces the game no longer wears. Those a current pipeline still imports stay for that; a helper moved out
of one of them lets the rest of it go. Each folder's README says which of its files are read.

| Folder or file | Its piece was replaced by | Still used by |
| --- | --- | --- |
| `royal_rig/` | `armoured_cavalry/` | `courier_rig/` |
| `cavalry_rig/` | `cavalry_arp/` | `courier_rig/`: `weights.py` alone |
| `cavalry_tripo/` | `cavalry_arp/` | `cavalry_rig/`: its table of parts alone |
| `infantry_tripo/`, `infantry_blueprint/` | `infantry_arp/` | nothing but each other |
| `legacy/model_cavalry.py`, with `make_units.py` and `unit_common.py`, which it imports | `cavalry_arp/` | `courier/rig.py`; the old `cavalry_tripo/`, `infantry_blueprint/` |
| `legacy/cavalry_scan.py` | `cavalry_arp/` | the old `infantry_tripo/`, `infantry_blueprint/` |
| `legacy/build.sh`, `legacy/shoot_units.py`, `legacy/measure_units.py` | the arms' own folders | nothing |
