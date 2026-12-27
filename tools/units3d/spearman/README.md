# The spearman

The new foot soldier of #1306: a man, a spear and a tall hand pavise, each made apart and joined on the rig.

| Part | Made by | State |
| --- | --- | --- |
| the man, 18,398 triangles | Tripo's model (`tools/art_pipeline/tripo_jobs.csv`: `units/no-rigging`, `spearman`), reduced and baked by `man.py` and `man_maps.py`, rigged by `rig.py` | rigged, the gear in his hands; no clips |
| the spear, 276 triangles | `gear.py` | built |
| the pavise, 1,148 triangles | `gear.py` | built |

Together 19,822 triangles, inside the foot soldier's 15,000 to 20,000. Still to do: the clips, one 2048 atlas and the game file (`tools/units3d/infantry_arp/README.md`).

## The man

Tripo sends 38 closed parts, 5.3 million triangles, with the mail modelled ring by ring. In the open Blender, with the received model in the scene, run `man.py` and call, a step a call:

1. `high(root)`: copies of the parts at 1.8 m, feet on the ground.
2. `surface()`: one new closed skin a group of parts (`GROUPS`: helmet, head, coat, each arm, hand, leg, knee plate and shoe), smoothed, and cut where no ray from outside can reach. The parts meet in ragged cuts and the rings shatter under a collapse, so the collapse runs on these skins and not on Tripo's mesh.
3. `reduce()`: each skin collapsed to its own budget in halves, its needles turned, shaded from its skin, and audited against it (the decimation skill's gate: slivers, deviation, flipped faces, parts lost). The mail under the skirt is a band built on the rings' outer reach.
4. `unwrap()`, then `bake(folder, names)` a few groups a call, then `group_map(folder)`: colour, roughness and metal of Tripo's parts on the new skin, and the normal of their shape, each group lit only by its own parts, 4096.
5. Outside Blender, `python3 tools/units3d/spearman/man_maps.py <folder>` writes `body_{base,mr,normal}.png`. Its header says what each material gets: steel as one sheet a piece, the mail as iron rings with dark gaps, a nap on the wool, grain on the leather, and the metal and roughness of each. It prints each material's values before and after.
6. `dress(folder)` puts the finished maps on the groups to look at them.

What Tripo's model cannot be trusted for, each found by looking at the result under a lit sky and not under flat grey light, where none of it shows:

- Its atlas is thousands of patches a few centimetres wide, and its normal and roughness maps give each patch a level of its own: tiles on every plate. The normal is baked from the parts' shape alone, and only the fine variation of roughness is kept.
- Its plates are coarse quads that its own normals make round. `high()` keeps those normals; a weld through bmesh drops them and the bake comes out faceted. The knee plates are hard quads even so, and take their normal from the skin (`SKIN_SHAPE`).
- It paints the mail under the skirt white and red, and marks all mail a third metal.

The straps behind the knees are part of the knee plates' skins: painted on the hose they baked to grey patches. The work file and the maps stay local, in `assets/3D/model_wip/blender_output/units/spearman/`.

## The rig

`rig.py`, in the open Blender on the joined body (`Infantry_body`, its face attribute `part` naming the group), a step a call: Auto-Rig Pro's human skeleton from markers at measured joints, the limbs' reference bones set on those joints, match and bind; then `sides()` (a part of one side follows no bone of the other), `pin()` and `sockets()`. The names are the foot soldiers' contract: rig `rig`, 68 deform bones, the gear `Weapon` and `Shield` on `cc_weapon.r` and `cc_weapon.l`.

- **Pinned whole**: the helmet to the head, the cuirass (the coat's vertices whose texels are metal) to the upper spine, each knee plate half to the thigh and half to the shin.
- **The sockets** sit in the middle of the closed fist, found from the knuckles. A fist holds a bar across the forearm: the spear's shaft and the pavise's grip lie along the fist. The pavise's grip is a horizontal bar, so the shield hand is turned palm down to hold the board upright; a clip for it must do the same.
- **The gate** (`gate()`): no bare vertex, none over four bones, none whose weights do not add to one, no leg vertex on the other leg's bones.
- `pose(name)` sets one of three test poses on the FK controls with both fists closed; `pose()` is the rest pose. The fists are closed by a plain curl: the true grip is made with the clips.

## The realm's colour

Coat and pavise are red in the pictures; on the map each realm dyes them its own colour, as it does the infantryman's tabard (`scenes/map3d/materials/unit_realm_tint.gdshader`: where a mask is white, the realm's colour in the texel's own light and shade about `tunic_luminance`). The two map scripts write the masks beside their maps and print that luminance:

| Mask | White where | `tunic_luminance` |
| --- | --- | --- |
| `body_tint.png` (`man_maps.py`) | the red wool of the coat, its sleeves and skirt, and the collar; not hose, leather, mail or steel | 0.041 |
| `spearman_gear_tint.png` (`gear_maps.py`) | the paint on the pavise's face, to where it runs under the leather binding; scratches and worn patches included | 0.113 |

The paint is nearly three times as light as the wool. One tint material has one luminance, so under one material the pavise would draw far lighter than the coat: the game file needs a material for each (as the commander has for tunic and trapper), or the masks' texels brought to one level when the 2048 atlas is made. The masks are in each map's own layout and move to the atlas with the maps.

## The gear

1. `python3 tools/units3d/spearman/gear_maps.py <pictures> <output>` writes the atlas: colour, normal and roughness-metal, 1024 each. The pictures are local, in `assets/3D/model_wip/comfy-out/units/spearman/`; `PICTURES` names them.
2. In the open Blender, run `gear.py` and call `build(<output>)`. It makes `spear` and `pavise` in the scene `spearman_gear` and replaces only those two.

The spear is 2.5 m long and the pavise 1.2 m high. The origin of each is where the hand holds it. The spear's point is up; the pavise's painted side faces -Y. `gear_maps.py` holds the atlas rectangles and the pavise's outline, and `gear.py` reads them from there, so the picture and the mesh cannot drift apart. The pavise's ridge, hollow, grip, strap and nails are geometry; the stitches and the joints of the boards are in the normal map.
