# The spearman

The new foot soldier of #1306: a man, a spear and a tall hand pavise, each made apart and joined on the rig.

| Part | Made by | State |
| --- | --- | --- |
| the man, 18,518 triangles | Tripo's model (`tools/art_pipeline/tripo_jobs.csv`: `units/no-rigging`, `spearman`), reduced and baked by `man.py` and `man_maps.py`, rigged by `rig.py` | rigged, the gear in his hands, 22 clips (`clips.py`) |
| the spear, 276 triangles | `gear.py` | built |
| the pavise, 1,148 triangles | `gear.py` | built |

Together 19,942 triangles, inside the foot soldier's 15,000 to 20,000. He is in the game as the spearman arm's piece, `spearman` ("The game file", below).

## The man

Tripo sends 38 closed parts, 5.3 million triangles, with the mail modelled ring by ring. In the open Blender, with the received model in the scene, run `man.py` and call, a step a call:

1. `high(root)`: copies of the parts at 1.8 m, feet on the ground.
2. `surface()`: one new closed skin a group of parts (`GROUPS`: helmet, head, coat, each arm, hand, leg, knee plate and shoe), smoothed, and cut where no ray from outside can reach. The parts meet in ragged cuts and the rings shatter under a collapse, so the collapse runs on these skins and not on Tripo's mesh.
3. `reduce()`: each skin collapsed to its own budget in halves, its needles turned, shaded from its skin, and audited against it (the decimation skill's gate: slivers, deviation, flipped faces, parts lost). The mail under the skirt is a band built on the rings' outer reach.
4. `unwrap()`, then `bake(folder, names)` a few groups a call, then `group_map(folder)`: colour, roughness and metal of Tripo's parts on the new skin, and the normal of their shape, each group lit only by its own parts, 4096.
5. Outside Blender, `python3 tools/units3d/spearman/man_maps.py <folder>` writes `body_{base,mr,normal}.png`. Its header says what each material gets: steel as one sheet a piece in the installed infantryman's grey (`BARE_STEEL` is his helmet's colour, so the two stand in one steel), the mail as iron rings with dark gaps, a nap on the wool, grain on the leather, and the metal and roughness of each. It prints each material's values before and after.
6. `dress(folder)` puts the finished maps on the groups to look at them.

What Tripo's model cannot be trusted for, each found by looking at the result under a lit sky and not under flat grey light, where none of it shows:

- Its atlas is thousands of patches a few centimetres wide, and its normal and roughness maps give each patch a level of its own: tiles on every plate. The normal is baked from the parts' shape alone, and only the fine variation of roughness is kept.
- Its plates are coarse quads that its own normals make round. `high()` keeps those normals; a weld through bmesh drops them and the bake comes out faceted. The knee plates are hard quads even so, and take their normal from the skin (`SKIN_SHAPE`).
- It paints the mail under the skirt white and red, and marks all mail a third metal.

The straps behind the knees are part of the knee plates' skins: painted on the hose they baked to grey patches. The work file and the maps stay local, in `assets/3D/model_wip/blender_output/units/spearman/`.

## The rig

`rig.py`, in the open Blender on the joined body (`Infantry_body`, its face attribute `part` naming the group), a step a call: Auto-Rig Pro's human skeleton from markers at measured joints, the limbs' reference bones set on those joints, match and bind; then `sides()` (a part of one side follows no bone of the other), `pin()`, `sockets()`, `armpits()`, `sleeves()`, `skirt()` and `rim()`. The names are the foot soldiers' contract: rig `rig`, 68 deform bones, the gear `Weapon` and `Shield` on `cc_weapon.r` and `cc_weapon.l`.

- **Pinned whole**: the helmet to the head, the cuirass (the coat's vertices whose texels are metal) to the upper spine. A knee plate bends at the knee: over 56 cm from the ground it follows the thigh, under 44 the shin, and between them it eases from one to the other. All of it on both bones alike stood off a bent knee as a loose shell.
- **The sockets** sit in the middle of the closed fist, found from the knuckles. A fist holds a bar across the forearm: the spear's shaft and the pavise's grip lie along the fist. The pavise's grip is a horizontal bar, so the shield hand is turned palm down to hold the board upright; a clip for it must do the same.
- **The armpits** (`armpits()`): the coat and each sleeve are open tubes that meet at the armhole's rim, so an arm that moves leaves the rim and shows the hollow body and the hollow sleeve. Each opening gets a lid of the coat's wool, 120 triangles in all: over the coat's armhole a shallow dome that follows what the rim follows (the collar bone and the spine, never the arm), over the sleeve's mouth a lid that follows the sleeve, and a patch over a small hole in the left sleeve. A lid's corners lie 5 mm behind the rim and 3 mm under the part's own surface, each following the rim vertex beside it. The lids take their colour from an even patch of the dyed wool in the body's maps, so they are inside the realm's mask. They are joined after the body's own vertices: the body's vertex order stands, and a clip made before them plays as it did.
- **The sleeves** (`sleeves()`): a sleeve's head lies under the cuirass, so from 19 cm off the midline inward it follows the cuirass's own bone and eases into the arm's own bones by 30 cm. A sleeve that followed the upper arm from its root swung out from under the plate and stood beside the body; one that followed the collar bone came through the plate's edge. The short sleeve of wool ends at the elbow and belongs to the upper arm: nothing of it follows the forearm, so a bent elbow drags no corner of the cuff up.
- **The skirt** (`skirt()`): each side of the coat's skirt follows its own thigh (shared evenly on the midline), and from the hip down to 80 cm over the ground the thighs take most of what the bind gave the trunk, so a thigh that rises lifts the cloth over it. Between the thighs the front hangs from the hips (on the midline, at the hem, 0.7 of the thighs' share goes back to the hips; nothing from 11 cm off the midline outward), so in a crouch the cloth falls between the knees. The two edges of the slit at the front share both thighs alike, so the slit stays shut. What the skirt covers moves as its outer cloth does: its lining, the mail hem, and the hose from 72 cm up. What shows when the skirt is lifted is drawn with the wool patch of the armpits' lids, so it reads as cloth: the lining, the hose behind the hem (from 74 cm up), the hem's row of mail behind the cloth's edge (a face of the hem that reaches over 74.5 cm), and any face of the outer cloth whose own texels are not dyed wool.
- **The rim** (`rim()`): the three rings of cloth round the cuirass's steel follow the cuirass wholly, 0.75 and 0.40, from the steel outward, so no edge tears open beside the plate and no cloth under the plate's edge comes through it when a shoulder is thrown back.
- **The gate** (`gate()`): no bare vertex, none over four bones, none whose weights do not add to one, no leg vertex on the other leg's bones.
- `pose(name)` sets one of three test poses on the FK controls with both fists closed; `pose()` is the rest pose. The fists are closed by a plain curl: the true grip is made with the clips.

## The realm's colour

Coat and pavise are red in the pictures; on the map each realm dyes them its own colour, as it does the infantryman's tabard (`scenes/map3d/materials/unit_realm_tint.gdshader`: where a mask is white, the realm's colour in the texel's own light and shade about `tunic_luminance`). The two map scripts write the masks beside their maps and print that luminance:

| Mask | White where | `tunic_luminance` |
| --- | --- | --- |
| `body_tint.png` (`man_maps.py`) | the red wool of the coat, its sleeves and skirt, and the collar; not hose, leather, mail or steel | 0.041 |
| `spearman_gear_tint.png` (`gear_maps.py`) | the paint on the pavise's face, to where it runs under the leather binding; scratches and worn patches included | 0.113 |

The paint is nearly three times as light as the wool, and one tint material has one luminance: under it the pavise would draw far lighter than the coat. So the export scales the paint's texels, in linear light, to the wool's level as it lays the gear's map into the atlas, and one material with `tunic_luminance` 0.04 dyes both ("The game file"). The masks are in each map's own layout and move to the atlas with the maps.

## The clips

`grip.py`, `clips.py` and `clips_view.py`, in the open Blender on the rigged source, a step a call; each file's header says how. Every clip is an action on the rig, 30 frames a second, from frame 1. Nothing is generated: the bodies are the motion captures the project has (the sword and shield pack, and two general ones), retargeted as the swordsman's are (`tools/units3d/soldier_arp/retarget.py`), and what the spear and the pavise do is keyed here.

1. `captures(folder)` retargets the captures of `CAPTURES` from the local motion folder onto the rig, as `CAP_*`.
2. `grip.py`: `solve("shaft")`, `solve("shaft_over")` and `solve("bar", roll)` close each hand on what it holds and write `GRIP_shaft`, `GRIP_shaft_over` and `GRIP_bar_0`, `_30`, `_60`. No clip closes a fist by itself. The shaft lies slanted across the palm, 30 degrees off the knuckles, as a hand holds a pole: its point leaves the fist on the thumb's side (`shaft`), or on the little finger's side for a spear carried over the shoulder (`shaft_over`).
3. `clip(name)` for each name of `CLIPS`.
4. `gates(names)` measures each clip; `clips_view.py` draws it (`strip()` a row of frames a view, `film()` every frame, `reel()` several clips one after another with the camera still), in the file's own materials, world and light: a figure is judged in the materials the game shows (`docs/design/ART_DIRECTION.md`, "How art is judged").

A clip of `CLIPS` is a row of a table: the captures its body is, laid end to end; the pose it starts in; the poses the gear is in and the frame each is reached; and what is laid over them (a thrust, a jolt, a fall, a turn of the trunk). `POSES` says where the spear and the pavise are in a pose, from the chest or standing on the ground.

The arms are found from the hands (`docs/design/ART_DIRECTION.md`, "Realism, not toy": an arm bends at its joints). A hand stands in line with its forearm, so the hand says where the elbow is; the gear gives way up to 8 cm (3 for a pavise on the ground, which never goes down or toward his legs) to put that elbow an upper arm's length from the shoulder, and only what is left bends the wrist. Of the ways a hand can hold its gear (the spear turned about its own shaft, the fist slid along a spear that stands, the pavise's hand rolled about its bar, the elbow swung) `clip()` takes the one that keeps the wrist straight, the forearm least turned from its rest and the elbow where a man's is. A wrist leans to the little finger only in the wind-up of a thrust. Three more things cost: an upper arm turned about itself past what the project's captures show a shoulder do (30 degrees inward, 80 outward from the rest pose's), which wrings the sleeve; an elbow that hangs nearer than 30 cm to the midline, which lays the upper arm on the cuirass; a forearm inside the trunk.

The spear's origin, where a fist holds it, is 0.83 m from the butt: a third of its length. A spear that stands on the ground is held where a straight wrist can hold an upright shaft, at chest height, the forearm rising to the fist.

| Clip | Frames | The body | The spear and the pavise |
| --- | --- | --- | --- |
| `IDLE`, the game's GARRISON, loop | 76 | a man standing (`Start Walking`, first frame) with the sway of `idle (4)` | the spear upright, its butt on the ground, the fist at chest height; the pavise hanging at the left side |
| `ROAD`, the game's MARCH, loop | 36 | `Standard Walk`, in place: a man walking upright | the spear carried upright before the right shoulder, its point up and a little back; the pavise hanging at the left side |
| `WALK`, the advance on a foe, loop | 34 | `walk`, in place | the spear levelled at the right hip; the pavise upright before the left side |
| `STANDBY`, loop | 76 | `idle (4)` | the guard: the spear levelled at the hip, the pavise before the left side |
| `DEFEND`, loop | 42 | `block idle` | the shield wall: the pavise square before him, the spear levelled at the right hip, as in the guard, its point past the pavise's right edge |
| `WALL_HIT` | 22 | `impact` (it starts and ends in the wall) | the pavise jolted back at its top, the spear's point thrown up |
| `TURTLE`, loop | 42 | `block idle` | the pavise flat overhead, lying across him with its top to his left, the elbow out to the side under it; the spear upright on the ground |
| `BRACE`, `BRACE_L`, `BRACE_R`, loops | 73 | `crouch block idle` (first frame) with the sway of `crouch idle`; for a flank the trunk turned 20 degrees left or 15 right | the pavise planted before him, the spear braced from the ground past its edge; for a flank both turned 22 degrees left or 12 right |
| `CROUCH_IN` | 32 | `crouch`, then `crouch block` | guard to brace: the pavise is set down by frame 16, before he has sunk behind it; the spear swings round the outside of the right knee |
| `CROUCH_OUT` | 28 | `crouching (2)`, then `crouching` | brace to guard: the pavise stays planted until he is half up (frame 14) |
| `ATTACK` | 34 | the guard held still, the trunk turned 17 degrees back and 24 forward, bowed 9, the pelvis driven 0.20 m forward over the standing feet | the low thrust: the fist drawn back to the hip, then the arm straightened down and forward; the point travels level, 0.76 m in five frames |
| `ATTACK_2` | 34 | the same, the trunk kept upright | the thrust rising from the hip to breast height past the pavise's right edge, 0.70 m |
| `BLOCK` | 38 | `block`, `block idle` held, `block (2)` | the pavise raised to the wall and back, the spear drawn aside |
| `BLOCK_2` | 54 | `block`, `impact`, `block (2)` | the same, with a blow taken on the pavise |
| `HIT` | 30 | `impact (2)` | carried with the body, thrown up and dropped |
| `HIT_2` | 22 | `impact (3)` | the same, the pavise lifted over the knee that comes up |
| `DEATH` | 70 | `death`: backward, 1.3 m | let go on frame 7: the spear drops before him, the pavise topples forward on its face |
| `DEATH_2` | 118 | `death (2)`: to the knees, then forward, 1.1 m | let go on frame 8: the spear drops at his right, the pavise topples to his left |
| `CHEER` | 72 | `power up` | the spear brought up through a port and held aloft across him, the fist over the helmet, pumped three times |
| `KNEEL` | 93 | `Kneeling Inspecting`, eased from and to the guard over 20 frames | the spear upright on the ground at his right, the pavise standing at his left, 40 frames held |

`ROAD` is the march: a man walking a road, the trunk upright. `WALK` is the advance on a foe, the first of the battle design's clips for the spear: the pack's man leans 10 to 13 degrees forward on bent knees (its `walk (2)` leans more), which on a road reads as an attack. The export gives `ROAD` the name MARCH; `WALK` keeps a name of its own.

What the clips are held to, and what `gates()` reads on the work file:

- **On the ground.** A capture retargeted onto this body hangs over the ground, 4 cm in the guard and 11 in the crouch, so `settle()` sets the lowest skin of every frame on it: every clip reads 0 mm. `WALK` and `ROAD` are walked in place, so their feet travel under the man. The pavise never goes into the ground between two poses.
- **No gear in the body, no spear in the pavise**: no frame of any clip.
- **Loops close**: the last frame is the first within half a degree on every deform bone.
- **Feet.** The standing loops and the thrusts slide under 0.3 mm a frame. A clip that steps keeps the shuffle of its capture, up to 43 mm in its worst frame (70 in a death); the reading counts an ankle that turns over a planted toe, so part of it is no slide.
- **No snap.** The largest turns of a bone in one frame are the drive of the two thrusts (the upper arm, 59 and 81 degrees: an arm straightened in two frames, and in `ATTACK_2` the forearm turned 75 degrees in one of them), the left forearm where the two captures of `CROUCH_IN` meet (44), and the head in `HIT_2` (31: the capture's head keeps 0.4 of its turn, its neck 0.6, since the blow folds the capture's head onto its shoulder).
- **The arms**, by the measures `clip(name, rows=[])` returns a frame: how far each wrist leans or bends, how far each forearm is turned, how far each elbow is bent. The loops, the thrusts' right hand and `KNEEL` stay within 7 degrees at the wrist.
- **An art review before a clip is shown** (`docs/design/ART_DIRECTION.md`, "How art is judged"): six views of the frames that matter (`strip()`), judged by a reviewer who sees only the pictures.

What is weak:

- The guard and the wall are the pack's stances, a wide lunge.
- With the wrist in line and the shaft slanted across the palm, a straight arm cannot lie along a level spear: at the reach of `ATTACK` the arm slants about 45 degrees down to a fist at the thigh. It reads as a hard low thrust, not as an arm punched out along the shaft; an arm along the shaft would lean the wrist about 25 degrees.
- The wall holds the spear low, as the guard does. An overarm hold (`shaft_over`, which no clip uses) puts the arm straight up over the helmet when the wrist is kept in line and the upper arm unwrung, and reads as broken.
- The left wrist leans 10 to 14 degrees on the pavise's bar in the wall, the blocks, the hits, the thrusts, `KNEEL` and the two crouch clips, and 19 in `CHEER`; the right wrist 17 for three frames of `HIT` and 12 in the wind-up of `ATTACK`. In the raising and lowering of the spear in `CHEER` the right forearm is turned over 80 degrees for three frames.
- In `CROUCH_IN` and `CROUCH_OUT` the left arm is nearly straight for about 0.4 s, and in `CROUCH_OUT` the left shoulder rises to the jaw: the pack's man holds a small shield before his face, and the pavise stands a metre ahead of him.
- The fingers of the slanted grip look loose round the shaft from the left side.
- The fist's turn about the shaft at the end of a thrust is not the guard's: the last frame's forearm is turned 17 degrees, the first's 3.
- `BRACE_R` turns less than `BRACE_L`: turned further, the spear's butt goes under the body.
- A death keys the socket bones away from the hands; the export carries their motion as it carries a bone's.
- The model, not the clips: the back plate's edge at the right arm-hole is ragged, and in `HIT_2` a sliver of cloth still shows at it; the mail sleeve is a spindle 12 cm thick at the elbow whose middle line lies 2 to 3 cm off the bone, so a straight forearm can read as bowed; the hose under a knee plate is pale in the map; the head has no neck under the collar, so a head thrown far back opens the collar; in the crouch the cuirass, one stiff sheet, sinks into the lap.
- `KNEEL` is a capture of a man looking at the ground: it reads as bowed low more than as prayer.

### Knocked down by horse, and up again

`falls.py` makes the twelve falls and rises of `tools/units3d/infantry_arp/README.md` ("Knocked down and up again") from
`STANDBY`, `DEFEND` and `BRACE`, for the spearman and the halberdier, on `spearman_rig_07_falls.blend` and
`halberdier_rig_03_falls.blend`. The pavise and the shaft stay in his hands. On his back he has the pavise over him, its
foot over the raised knee, and the shaft on the ground at his right; to get up he sets the pavise on its foot at his left
and leans on it. On his face the pavise lies under his left fist. The guards' grips differ, so in a clip from `DEFEND` or
`BRACE` the hands shift on the bar and the shaft to `STANDBY`'s and back.

## The gear

1. `python3 tools/units3d/spearman/gear_maps.py <pictures> <output>` writes the atlas: colour, normal and roughness-metal, 1024 each. The pictures are local, in `assets/3D/model_wip/comfy-out/units/spearman/`; `PICTURES` names them.
2. In the open Blender, run `gear.py` and call `build(<output>)`. It makes `spear` and `pavise` in the scene `spearman_gear` and replaces only those two.

The spear is 2.5 m long and the pavise 1.2 m high. The origin of each is where the hand holds it. The spear's point is up; the pavise's painted side faces -Y. `gear_maps.py` holds the atlas rectangles and the pavise's outline, and `gear.py` reads them from there, so the picture and the mesh cannot drift apart. The pavise's ridge, hollow, grip, strap and nails are geometry; the stitches and the joints of the boards are in the normal map.

The shaft and its iron shoe are `pole(m, top)`, the part of a polearm a hand holds, the same under any head: the halberdier's halberd is built on it (`tools/units3d/halberdier/README.md`).

## The game file

He is installed as the spearman arm's piece, `spearman`: `assets/3D/units/spearman/` (the file, one 2048 atlas in three maps, the realm's mask), `scenes/models/units/spearman.tscn`, and his rows in `army_models.tres`, `realm_tint.tres`, `unit_sounds.tres`, `settle_sounds.tres`, `army_art.csv`, `unit_locomotion.csv` and `units3d.json`. The arm stands beside the infantry.

```
/Applications/Blender.app/Contents/MacOS/Blender -b -y spearman_rig_07_falls.blend \
  --python tools/units3d/spearman/game_export.py -- ROOT [OUT.json]
/Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup \
  --python tools/units3d/spearman/check_glb.py -- ROOT/assets/3D/units/spearman/spearman.glb [OUT.json]
```

`game_export.py` is the foot soldiers' export (`tools/units3d/infantry_arp/game_export.py`) run with his names: armature `inf_rig`, 68 deform bones and the two sockets, one skinned mesh `spearman` of 19,996 triangles (the source's 19,942 and the 54 the pavise's face is cut into), one material. `check_glb.py` reads the written file back in and must print an empty `problems` before the file is installed: bones and triangles, every clip's keys, each loop's seam, the soles on the ground in every key of a standing clip, the planted sole's slide in the two walks, the gear in the fists except in the falls, and the shield hand behind the pavise's painted face with no long triangle before it. Then, as for the other foot (`tools/units3d/infantry_arp/README.md`): copy the five files in, one `--import` pass, `make_scene.gd -- spearman`, and the pivot pair baked onto the file (`tools/units3d/soldier_arp/README.md`, "Pivot clips"; `pivot_mapping.py --arm spearman`, whose `ARMS` row holds his frame and why). An export writes the file without the pair, so the pair is made again after every export.

What the export does that the infantry's does not:

- **The atlas.** The body's map fills the lower-left three quarters. The gear's one 1024 map is laid in pieces (`GEAR_TILES`): the pavise's two faces texel for texel down the right-hand strip, the spearhead at half size beside them, the shaft and the small parts in a row along the top. Each face moves with the piece its UV lies in.
- **The realm's colour.** The mask is the body's and the gear's masks laid where their maps are. The pavise's paint is scaled in linear light by 0.36 to the wool's level, so one tint material (`unit_realm_tint_spearman.tres`, `tunic_luminance` 0.04) dyes coat and pavise to one colour.
- **The two walks.** `ROAD` (the game's MARCH) and `WALK` get the contact lock with stances measured on these clips: MARCH's left sole stands from 11/35 to 29/35 of the clip and the right the rest; the planted sole travels back at 49.7 mm a key (a stride of 1.7408 m) and the skinned sole is set on the ground (`skin_ground`). In the file MARCH's planted sole slides 3 mm over a stance and WALK's 5 mm.
- **Standing on the ground as the game skins.** The source's armature preserves volume and the game's skin does not, so a bent knee is thinner in the game and a kneeling man exported as he is hovers. Every clip but the walks and the falls is set by its lowest skinned vertex (`SETTLE`): `KNEEL` by 18 mm, the others by under 0.3 mm.
- **The pavise's face.** A figure on the map is drawn with its depth pulled towards the camera (`scenes/map3d/materials/figure_front.gdshaderinc`), the pull is set a vertex at a time, and a triangle's inside is drawn straight between its corners: the middle of a long triangle is drawn behind its surface, by the pull times the square of half its length over twice the square of the camera's distance. The source's face is strips the height of the ridge, 0.95 m, with the grip behind their middle, which at the closest zoom fall back there by the boards' whole thickness, 12 mm: the hand and the grip's ends showed on the paint of every pavise. The export cuts the ridge's front across at three heights about the grip (`CUT_Z`) and draws the board beside it from those cuts, 54 triangles, so nothing over the hand is longer than 0.28 m and falls back more than a millimetre. Apart from that, three vertices of the hand's first knuckle stand 6 mm through the ridge's wall in the source, in every clip; the export sets them 3 mm inside the wood (`TUCK`). Both are for the map only: the source is as it was.
- **The rest pose** is `IDLE`'s first key, the spear upright: the rest box is 2.499 m high (the man is 1.79 m to the top of his hat). `army_art.csv` sizes a piece by that box, so his `size` 0.947 is the infantry's 0.62 times 2.4988 / 1.6357 and a metre of him is drawn as a metre of the infantry.

Which clips the game plays (`data/screens/map3d/map3d_animation.csv` names the clip of each situation, the same for every figure):

| Clip in the file | From | Played |
| --- | --- | --- |
| `MARCH` | `ROAD` | on the march, and a figure stepping to its place |
| `GARRISON` | `IDLE` | under a garrison order: at ease, the spear upright |
| `STANDBY` | `STANDBY` | standing otherwise (at the start, on arrival), and as his guard in a fight: holding a battle block, between the thrusts of a chain, between a duel's turns, held back on a late lane, as a turn ends. Every other figure's guard is its `GARRISON`; his is named by the rows of `data/screens/map3d/map3d_animation.csv` whose arm is `spearman` |
| `DEFEND` | `DEFEND` | under the Hold stance, and defending in a battle |
| `ATTACK`, `ATTACK_2` | the same | in the ranks, by turns (`chains`), and as the duel's strikes |
| `BLOCK`, `BLOCK_2`, `HIT`, `HIT_2` | the same | in the front rank's duel |
| `DEATH`, `DEATH_2` | the same | a fall |
| `CHEER` | the same | at a duel's fate |
| `PIVOT_LEFT`, `PIVOT_RIGHT` | made from `MARCH` (`tools/units3d/soldier_arp/README.md`, "Pivot clips") | turning on the spot |
| `WALK` | the same | his steps in a battle, at its own stride (`army_art.csv`, `step_stride_m`); where he turns on the spot there, the body above his legs is held as `WALK` holds it, so the spear stays level |
| `CROUCH_IN`, `BRACE`, `CROUCH_OUT` | the same | when horse charge him (`Map3DBattleBrace`): down behind the pavise, held, and up again |
| `WALL_HIT`, `TURTLE`, `BRACE_L`, `BRACE_R`, `KNEEL` | the same | not yet: nothing on the map asks for them |

A clip answers an action whose name its own ends with (`Map3DAnimator.clip_named`), so a new clip must not end with the name of one the map plays unless it sorts after it: `WALL_HIT` sorts after `HIT`.

The look check is `review.gd` (its header has the command): the installed figure dressed, sized and drawn as a piece on the map is, under the map's environment and sun, beside the installed infantryman, close on the arms, the shoulders and the hem, and close on the dye in two realms. On the map itself, `tools/screens/snapshot_screen.gd --figure spearman` has the infantry regiments wear him for the shot.

What is weak in the game file:

- The falls are not set on the ground as the game skins them: the dropped spear and pavise already lie on it, so the man is left as authored and parts of him are up to 19 mm off the ground in some keys of `DEATH_2`.
- A bent elbow and knee are thinner than in the source, as on every figure the game skins linearly.
- **Both blocks step.** His strikes, blocks and hits start on the footprints of his guard in a fight (`STANDBY`). A foot travels 0.5 m in each block and ends 0.05 of the head's height (about 8 cm) from where the guard has it, which the blend back into the guard slides.
- **His thrust is longer than the ground between two blocks.** Two blocks stand half of each one's longest blow from the middle (`Map3DBlock.hold_of`), so against a man with a short weapon the spear's tip ends about 0.1 m out behind him. `tests/map3d/duel/test_duel_reach.gd` measures his reach and keeps him out of its pairings for that reason; `tests/map3d/duel/test_map3d_duel_data.gd` holds his blocks to starting on the guard's footprints and ending by them, not to planted feet.
- **Red stays red under the hat.** A patch of red cloth behind the ear lies outside the realm's mask (761 faces of the file lie on red cloth outside it, 0.047 m2, most of them here and under the belt), and the collar's dye is patchy against the neck. The mask is `man_maps.py`'s (`TINTED`).
- A dark tear opens in the back of the right sleeve when the arm is raised (`CHEER`), and the mail hem under the skirt shows black gaps in a wide stance.
- Beside the installed infantryman his mail reads as a print on a tube; at the hem it reads as fur.
- Of the clips the map does not play, `TURTLE` holds the pavise overhead with the upright spear through it, and in `BRACE` the shaft runs under the crouched body.
- Stopping, starting and turning on the spot hold the frame of `MARCH` where the soles pass (204/420), thighs 17.5 degrees apart: the nearest to a stand his walk has that the held legs can reach.
- His thrusts are unseen on the map: a field battle staged with `--figure spearman` shows his blocks standing and stepping.
