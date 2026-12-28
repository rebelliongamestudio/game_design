# The spearman

The new foot soldier of #1306: a man, a spear and a tall hand pavise, each made apart and joined on the rig.

| Part | Made by | State |
| --- | --- | --- |
| the man, 18,518 triangles | Tripo's model (`tools/art_pipeline/tripo_jobs.csv`: `units/no-rigging`, `spearman`), reduced and baked by `man.py` and `man_maps.py`, rigged by `rig.py` | rigged, the gear in his hands, 21 clips (`clips.py`) |
| the spear, 276 triangles | `gear.py` | built |
| the pavise, 1,148 triangles | `gear.py` | built |

Together 19,942 triangles, inside the foot soldier's 15,000 to 20,000. Still to do: one 2048 atlas and the game file (`tools/units3d/infantry_arp/README.md`).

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

`rig.py`, in the open Blender on the joined body (`Infantry_body`, its face attribute `part` naming the group), a step a call: Auto-Rig Pro's human skeleton from markers at measured joints, the limbs' reference bones set on those joints, match and bind; then `sides()` (a part of one side follows no bone of the other), `pin()`, `sockets()` and `armpits()`. The names are the foot soldiers' contract: rig `rig`, 68 deform bones, the gear `Weapon` and `Shield` on `cc_weapon.r` and `cc_weapon.l`.

- **Pinned whole**: the helmet to the head, the cuirass (the coat's vertices whose texels are metal) to the upper spine, each knee plate half to the thigh and half to the shin.
- **The sockets** sit in the middle of the closed fist, found from the knuckles. A fist holds a bar across the forearm: the spear's shaft and the pavise's grip lie along the fist. The pavise's grip is a horizontal bar, so the shield hand is turned palm down to hold the board upright; a clip for it must do the same.
- **The armpits** (`armpits()`): the coat and each sleeve are open tubes that meet at the armhole's rim, so an arm that moves leaves the rim and shows the hollow body and the hollow sleeve. Each opening gets a lid of the coat's wool, 120 triangles in all: over the coat's armhole a shallow dome that follows what the rim follows (the collar bone and the spine, never the arm), over the sleeve's mouth a lid that follows the sleeve, and a patch over a small hole in the left sleeve. A lid's corners lie 5 mm behind the rim and 3 mm under the part's own surface, each following the rim vertex beside it. The lids take their colour from an even patch of the dyed wool in the body's maps, so they are inside the realm's mask. They are joined after the body's own vertices: the body's vertex order stands, and a clip made before them plays as it did.
- **The gate** (`gate()`): no bare vertex, none over four bones, none whose weights do not add to one, no leg vertex on the other leg's bones.
- `pose(name)` sets one of three test poses on the FK controls with both fists closed; `pose()` is the rest pose. The fists are closed by a plain curl: the true grip is made with the clips.

## The realm's colour

Coat and pavise are red in the pictures; on the map each realm dyes them its own colour, as it does the infantryman's tabard (`scenes/map3d/materials/unit_realm_tint.gdshader`: where a mask is white, the realm's colour in the texel's own light and shade about `tunic_luminance`). The two map scripts write the masks beside their maps and print that luminance:

| Mask | White where | `tunic_luminance` |
| --- | --- | --- |
| `body_tint.png` (`man_maps.py`) | the red wool of the coat, its sleeves and skirt, and the collar; not hose, leather, mail or steel | 0.041 |
| `spearman_gear_tint.png` (`gear_maps.py`) | the paint on the pavise's face, to where it runs under the leather binding; scratches and worn patches included | 0.113 |

The paint is nearly three times as light as the wool. One tint material has one luminance, so under one material the pavise would draw far lighter than the coat: the game file needs a material for each (as the commander has for tunic and trapper), or the masks' texels brought to one level when the 2048 atlas is made. The masks are in each map's own layout and move to the atlas with the maps.

## The clips

`grip.py`, `clips.py` and `clips_view.py`, in the open Blender on the rigged source, a step a call; each file's header says how. Every clip is an action on the rig, 30 frames a second, from frame 1. Nothing is generated: the bodies are the motion captures the project has (the sword and shield pack, and two general ones), retargeted as the swordsman's are (`tools/units3d/soldier_arp/retarget.py`), and what the spear and the pavise do is keyed here.

1. `captures(folder)` retargets the captures of `CAPTURES` from the local motion folder onto the rig, as `CAP_*`.
2. `grip.py`: `solve("shaft")` and `solve("bar", roll)` close each hand on what it holds and write `GRIP_shaft` and `GRIP_bar_0`, `_30`, `_60`. No clip closes a fist by itself.
3. `idle()`, `walk()`, then `clip(name)` for each name of `CLIPS`.
4. `gates(names)` measures each clip; `clips_view.py` draws it (`strip()` a row of frames a view, `film()` every frame, `reel()` several clips one after another with the camera still; with `REAL` set, under the file's own light with the materials' maps, where Workbench lights every surface alike).

A clip of `CLIPS` is a row of a table: the captures its body is, laid end to end; the pose it starts in; the poses the gear is in and the frame each is reached; and what is laid over them (a thrust, a jolt, a fall). `POSES` says where the spear and the pavise are in a pose, from the chest or standing on the ground. The arms are found from that, a frame a key.

| Clip | Frames | The body | The spear and the pavise |
| --- | --- | --- | --- |
| `IDLE`, the game's GARRISON, loop | 76 | a man standing (`Start Walking`, first frame) with the sway of `idle (4)` | the spear upright, its butt on the ground; the pavise hanging at the left side |
| `WALK`, the game's MARCH, loop | 34 | `walk`, in place | the spear levelled at the right hip; the pavise upright before the left side |
| `STANDBY`, loop | 76 | `idle (4)` | the guard: the spear levelled at the hip, the pavise before the left side |
| `DEFEND`, loop | 42 | `block idle` | the shield wall: the pavise square before him, the spear overhand over its top |
| `TURTLE`, loop | 42 | `block idle` | the pavise overhead, the spear upright on the ground |
| `BRACE`, `BRACE_L`, `BRACE_R`, loops | 73 | `crouch block idle` (first frame) with the sway of `crouch idle`; for a flank the trunk turned 20 degrees left or 15 right | the pavise planted before him, the spear braced from the ground past its edge; for a flank both turned 30 degrees left or 25 right |
| `CROUCH_IN` | 32 | `crouch`, then `crouch block` | guard to brace; the spear swings round the outside of the right knee |
| `CROUCH_OUT` | 28 | `crouching (2)`, then `crouching` | brace to guard |
| `ATTACK` | 33 | `block`, then `block (2)`: a step in and back | the low thrust from the hip, 0.38 m |
| `ATTACK_2` | 31 | `attack (4)` | the high thrust: the fist drawn up beside the breast, the spear level at shoulder height past the pavise's right edge, 0.44 m |
| `WALL_HIT` | 22 | `impact` (it starts and ends in the wall) | the pavise jolted back at its top, the spear's point thrown up |
| `KNEEL` | 93 | `Kneeling Inspecting`, eased from and to the guard over 20 frames | the spear upright on the ground at his right, the pavise standing at his left, 40 frames held |
| `BLOCK` | 38 | `block`, `block idle` held, `block (2)` | the pavise raised to the wall and back, the spear drawn aside |
| `BLOCK_2` | 54 | `block`, `impact`, `block (2)` | the same, with a blow taken on the pavise |
| `HIT` | 30 | `impact (2)` | carried with the body, thrown up and dropped |
| `HIT_2` | 22 | `impact (3)` | the same, the pavise lifted over the knee that comes up |
| `DEATH` | 70 | `death`: backward, 1.3 m | let go on frame 7: the spear drops before him, the pavise topples forward on its face |
| `DEATH_2` | 118 | `death (2)`: to the knees, then forward, 1.1 m | let go on frame 12: the spear drops at his right, the pavise topples to his left |
| `CHEER` | 72 | `power up` | the spear raised upright and shaken three times |

What the clips are held to, and what `gates()` reads on the work file:

- **On the ground.** A capture retargeted onto this body hangs over the ground, 4 cm in the guard and 11 in the crouch, so `settle()` sets the lowest skin of every frame on it. Every clip made by `clip()` reads 0 mm; `IDLE` stands 1.6 mm in it, and `WALK`'s soles are set down at the export as the swordsman's are.
- **No gear in the body, no spear in the pavise**: no frame of any clip.
- **Loops close**: the last frame is the first within half a degree on every deform bone.
- **Feet.** The standing loops slide under 0.3 mm a frame. A clip that steps keeps the shuffle of its capture, up to 43 mm in its worst frame (70 in a death); the reading counts an ankle that turns over a planted toe, so part of it is no slide.
- **No snap.** The largest turn of a bone in one frame, 47 degrees, is the head thrown back in `HIT_2`. The arms' fastest are the thrust of `ATTACK_2` (37) and the raising of the spear in `CHEER` (35). Where two captures meet in `CROUCH_OUT` the left forearm steps 16.

What is weak:

- The guard and the wall are the pack's stances, a wide lunge.
- `ATTACK_2` is not an overhand thrust: the grip made for the shaft holds it with the point out of the thumb's side, and that hand cannot follow a spear over the shoulder and forward without the wrist turning over. `DEFEND` holds it overhand, still.
- The thrusts are short, and `ATTACK` shares its body with `BLOCK`.
- The fist's turn about the shaft at the end of `ATTACK_2` is 12 degrees off the guard's.
- In `KNEEL` and `CHEER` the forearm that holds the spear upright is twisted about 95 to 115 degrees from its rest, and in `HIT_2` the pavise's hand is 4 cm short of its bar for a few frames.
- `BRACE_R` turns less than `BRACE_L`: turned further, the spear's butt goes under the body.
- A death keys the socket bones away from the hands, so the export must carry their motion as it carries a bone's.

## The gear

1. `python3 tools/units3d/spearman/gear_maps.py <pictures> <output>` writes the atlas: colour, normal and roughness-metal, 1024 each. The pictures are local, in `assets/3D/model_wip/comfy-out/units/spearman/`; `PICTURES` names them.
2. In the open Blender, run `gear.py` and call `build(<output>)`. It makes `spear` and `pavise` in the scene `spearman_gear` and replaces only those two.

The spear is 2.5 m long and the pavise 1.2 m high. The origin of each is where the hand holds it. The spear's point is up; the pavise's painted side faces -Y. `gear_maps.py` holds the atlas rectangles and the pavise's outline, and `gear.py` reads them from there, so the picture and the mesh cannot drift apart. The pavise's ridge, hollow, grip, strap and nails are geometry; the stitches and the joints of the boards are in the normal map.
