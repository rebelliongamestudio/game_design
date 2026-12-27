# The spearman

The new foot soldier of #1306: a man, a spear and a tall hand pavise, each made apart and joined on the rig.

| Part | Made by | State |
| --- | --- | --- |
| the man | Tripo, from three approved views (`tools/art_pipeline/tripo_jobs.csv`, `units/no-rigging`, `spearman`) | waits for its run in Studio |
| the spear, 276 triangles | `gear.py` | built |
| the pavise, 1,148 triangles | `gear.py` | built |

## The gear

1. `python3 tools/units3d/spearman/gear_maps.py <pictures> <output>` writes the atlas: colour, normal and roughness-metal, 1024 each. The pictures are local, in `assets/3D/model_wip/comfy-out/units/spearman/`; `PICTURES` names them.
2. In the open Blender, run `gear.py` and call `build(<output>)`. It makes `spear` and `pavise` in the scene `spearman_gear` and replaces only those two.

The spear is 2.5 m long and the pavise 1.2 m high. The origin of each is where the hand holds it. The spear's point is up; the pavise's painted side faces -Y. `gear_maps.py` holds the atlas rectangles and the pavise's outline, and `gear.py` reads them from there, so the picture and the mesh cannot drift apart. The pavise's ridge, hollow, grip, strap and nails are geometry; the stitches and the joints of the boards are in the normal map.
