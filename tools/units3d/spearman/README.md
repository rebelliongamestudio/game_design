# The spearman

The new foot soldier of #1306: a man, a spear and a tall hand pavise, each made apart and joined on the rig.

| Part | Made by | State |
| --- | --- | --- |
| the man, 18,398 triangles | Tripo's model (`tools/art_pipeline/tripo_jobs.csv`: `units/no-rigging`, `spearman`), reduced and baked by `man.py` and `man_maps.py` | reduced and baked; not rigged |
| the spear, 276 triangles | `gear.py` | built |
| the pavise, 1,148 triangles | `gear.py` | built |

Together 19,822 triangles, inside the foot soldier's 15,000 to 20,000. Still to do: the rig on the contract all foot shares (`tools/units3d/infantry_arp/README.md`), the gear in the hands, one 2048 atlas, the clips and the game file.

## The man

Tripo sends 38 closed parts, 5.3 million triangles, with the mail modelled ring by ring. In the open Blender, with the received model in the scene, run `man.py` and call, a step a call:

1. `high(root)`: copies of the parts at 1.8 m, feet on the ground.
2. `surface()`: one new closed skin a group of parts (`GROUPS`: helmet, head, coat, each arm, hand, leg, knee plate and shoe), smoothed, and cut where no ray from outside can reach. The parts meet in ragged cuts and the rings shatter under a collapse, so the collapse runs on these skins and not on Tripo's mesh.
3. `reduce()`: each skin collapsed to its own budget in halves, its needles turned, shaded from its skin, and audited against it (the decimation skill's gate: slivers, deviation, flipped faces, parts lost). The mail under the skirt is a band built on the rings' outer reach.
4. `unwrap()`, then `bake(folder, names)` a few groups a call, then `group_map(folder)`: colour, roughness, metal and normal of Tripo's parts on the new skin, each group lit only by its own parts, 4096.
5. Outside Blender, `python3 tools/units3d/spearman/man_maps.py <folder>` writes `body_{base,mr,normal}.png`: gaps filled, and every texel given the metal and roughness of its material. Tripo marks cloth, leather and skin about a tenth metal and the mail a third; the script prints each material's values before and after.
6. `dress(folder)` puts the finished maps on the groups to look at them.

The straps behind the knees are part of the knee plates' skins: painted on the hose they baked to grey patches. The work file and the maps stay local, in `assets/3D/model_wip/blender_output/units/spearman/`.

## The gear

1. `python3 tools/units3d/spearman/gear_maps.py <pictures> <output>` writes the atlas: colour, normal and roughness-metal, 1024 each. The pictures are local, in `assets/3D/model_wip/comfy-out/units/spearman/`; `PICTURES` names them.
2. In the open Blender, run `gear.py` and call `build(<output>)`. It makes `spear` and `pavise` in the scene `spearman_gear` and replaces only those two.

The spear is 2.5 m long and the pavise 1.2 m high. The origin of each is where the hand holds it. The spear's point is up; the pavise's painted side faces -Y. `gear_maps.py` holds the atlas rectangles and the pavise's outline, and `gear.py` reads them from there, so the picture and the mesh cannot drift apart. The pavise's ridge, hollow, grip, strap and nails are geometry; the stitches and the joints of the boards are in the normal map.
