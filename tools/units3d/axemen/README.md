# The axemen's clips

The axeman in the game is the infantry's body with the hand axe and the round shield; `tools/units3d/infantry_arp/README.md`, "The axemen", says what he shares with the infantry. This folder makes the clips the battle design and the king's rite ask of him beyond the other foot's (#1876, under #1306), mends the arms of the clips he had, and builds his game file ("The game file"). The four clips below are in `assets/3D/units/axemen/axemen.glb`; nothing in the game plays their names yet.

| Clip | What it is for |
| --- | --- |
| `WALL_HIT` | a blow taken on the raised shield by a man who holds the wall; without it he drops out of the wall, since `HIT` starts from the open guard |
| `WALL_CHOP` | the strike of a man who holds the wall: a chop from behind the shield (#908, package I) |
| `TURTLE` | the shield overhead, for the ranks behind the front in the turtle (#908, package I) |
| `KNEEL` | kneel and rise, for the king's rite before a battle (`docs/design/BATTLE_PARLEY.md`, §6 and §7) |

The other two clips #908 asks of the axemen are in the game file: the shield wall in front is `DEFEND`, and the walk with the shield up is `MARCH`, which carries the shield before the chest. Of what the game plays today the axemen lack nothing: their file holds the 22 clips of the other foot, and `data/screens/map3d/map3d_animation.csv` and the axemen's row of `army_art.csv` ask for no other name. `DEFEND` plays for a regiment that stands under the Hold stance on the map; in a drawn battle every man who is not striking stands in `GARRISON` (`scripts/map3d/units/map3d_unit_action.gd`), so the wall clips are for a battle that draws the wall, which no code does yet.

This folder also holds the axeman's surface maps for the work file (`maps.py`, "The surfaces"), the fist that holds the axe (`grip()`, "The hand on the haft") and the arms of the game's clips, which a capture left wrung and a sword's cut left hooked at the wrist (`guard()`, `untwist()`, `strikes()`, "The arms of the game's clips"); the export takes all three into the game file.

## The clips

`clips.py`, in the open Blender on the axemen's rigged source (`assets/3D/model_wip/blender_output/infantry/infantry_handaxe_shield.blend`, local, saved under another name first: the source is not written to), a step a call; its header says how. Every clip is an action on the rig, 30 frames a second, from frame 1, beside the ones the source has. Nothing is generated: the bodies are the axeman's own clips and the motion captures the project has, and what the axe and the shield do is keyed here. The method is the spearman's (`tools/units3d/spearman/README.md`, "The clips"), and its helpers are read from his `clips.py` and from `tools/units3d/soldier_arp/hit_clips.py`.

1. `dress(folder)` points the body's and the axe's roughness and metal images at the maps of `maps.py`; `grip()` closes the axe hand on the haft in every clip the source has. Both come first: the new clips are copied from the source's.
2. `guard()` gives the wall of `DEFEND` its axe arm, and `untwist(clip, side)` takes the wring out of both arms of every clip the game file holds; `strikes()` then gives the axe arm of the six strikes an axeman's wrist. They come before the new clips too, which stand on `DEFEND` and `STANDBY`. `cheer()` gives `CHEER` its axe arm ("The arm that is lifted").
3. `kneeling(folder)` retargets the kneeling actor from the local motion folder onto the rig, as `CAP_KNEEL`.
4. `wall_hit()`, `wall_chop()`, `turtle()`, `kneel()`: a call a clip. Each takes the values it was made with as its defaults.
5. `gates(names)`, `arms(names)`, `wrung(names, side)` and `touches(name)` measure each clip; the spearman's `clips_view.py` draws it in the file's own materials, world and light (its world and `lookdev_sun`; `preview_sun` is hidden from the render), so the surfaces show as they are.
6. `plates()` of `tools/units3d/infantry_arp/shoulder.py` hinges the shoulder plates ("The shoulder plates"). It touches the skin's weights only, so it can come at any point.

| Clip | Frames | The body | The axe and the shield |
| --- | --- | --- | --- |
| `WALL_HIT` | 22 | the wall of `DEFEND`'s first frame, with what the trunk and head of the pack's actor do as a blow lands on his shield (`impact`), eased out so that it ends on the wall | the shield driven 14 cm back to the chest on the fifth frame and pushed out again, the elbow bent throughout and the wrist keeping its face to the front; the axe upright before the shoulder as in the wall |
| `WALL_CHOP` | 30 | the wall. As the axe goes back he sits back over the rear foot, the pelvis 13 cm back and 4 cm down, the trunk stretched back and the right shoulder back; as it comes down he presses in, the pelvis 12 cm forward of the wall and 5 cm down onto the front foot, with half of what the trunk of the axeman's `ATTACK` does in its drive | the axe arm is one chain, keyed joint by joint in the chest's own frame (`CHOP`): the fist rises beside the head, the forearm upright, and the axe is laid back over the right shoulder, away from the foe; the upper arm starts down first and the elbow closes a little more behind it; the elbow opens as the upper arm arrives and the wrist lets go last, the blow on the eleventh frame, held four frames, drawn back by the folding elbow. The shield stays before him, goes 6 cm aside for the arm and out before the trunk as it presses in |
| `TURTLE`, loop | 76 | the guard of `STANDBY`, breath and all: the pelvis 10 cm lower, the left shoulder shrugged, the neck and head ducked | the shield flat over the helmet, the elbow out and forward; the axe arm bent at his side, the thumb up, the axe ready at his right, its head forward and under the shield's rim. Both arms give a little once a loop |
| `KNEEL` | 93 | from `STANDBY`'s first frame down on the right knee, the left foot on its footprint, the head bowed; held from frame 30 to 64; up again, leaning over the front foot. Through the hold the trunk takes half of the kneeling actor's stir | the shield lowered to stand beside the raised knee; the axe arm lowered with the elbow bent and the thumb up, the axe low before him, clear of his thighs |

How a clip is put together:

- **It starts where the game's clips stand.** The wall clips start and end on the first frame of `DEFEND`, the kneel on the first frame of `STANDBY`, to the last bone; the turtle is `STANDBY`'s loop. So the game can cut from the standing clip to the new one and back with no step.
- **A capture is laid on the axeman's own pose**, not played from its own (`lay()`): what the actor does after his first frame, on the pose the clip stands in. The actor's stance is not the axeman's, and his shield is not where the wall has it.
- **A striking arm is one chain, and the shoulder leads it.** The chop's arm is keyed as the chest sees it (`_chain()`): the upright plane it swings in, the upper arm's lift in that plane, the elbow, the forearm's turn and the wrist, a curve each. The trunk carries the whole arm, and each joint moves faster than the one above it: in the drive, over the ninth, tenth and eleventh frames, the upper arm turns 29, 35 and 31 degrees, the forearm 31, 47 and 52, the axe hand 34, 58 and 76. The elbow is bent 76 degrees at the top, closes to 94 as the upper arm starts down, and opens to 73 and then 51 at the blow. The axe's head is laid back 0.31 m behind him at 1.61 m over the ground; it comes over at 1.83 m and down to 1.05 m, 1.15 m before him, and sinks to 0.88 m in the hold.
- **The shoulder goes up with the arm.** At the top of the wind-up the girdle is lifted 24 degrees, the elbow stands out at his right with the upper arm 20 degrees over the level, and the forearm is upright, turned 15 degrees from neutral at the most; the axe lies back over him, away from the foe, the wrist let go 20 degrees toward the thumb. See "The arm that is lifted" for why the arm goes no further across the chest.
- **An arm that holds a pose is posed first.** Where no capture holds the pose (a shield overhead, a shield beside a knee, an axe hanging), the arm is posed first and the gear follows the hand (`pose_arm()`): the upper arm and the forearm each point where the pose says, the hand lies in line with the forearm, and the forearm's turn is counted from neutral. A hand that is only moved keeps its bend and its turn (`carry()`).
- **A strike is gathered by the whole body.** In the wind-up the trunk stretches back a little, the striking shoulder back and the weight on the back foot, the head left on the foe; in the drive it presses forward and down onto the front foot. The chop's waist leans 10 degrees forward in the wall, 4 at the top of the wind-up and 19 at the blow, and the chest goes further back than the waist; its shoulders turn 65 degrees between the two; the rear knee bends 24 degrees more as he sits back, the front knee 25 more as he presses in; the head travels 25 cm back and then 50 forward.
- **The feet of a standing clip stay on the footprints of its first frame** (`stand()`). The kneel's legs are placed: the right foot turns on the ball of the foot, which never moves, and the knee comes down ahead of it.

What the clips are held to, and what the checks read on the work file:

- **On the ground.** The wall clips' soles read 0 mm, the turtle's within 0.1 mm. In the kneel the lowest skin is 0 to 5 mm over the ground and never under it; the knee that is down is 3 mm over it.
- **No gear in the body, no axe in the shield**: no frame of any clip (`touches()`).
- **The ends.** `WALL_HIT`, `WALL_CHOP` and `KNEEL` start and end 0.0 degrees and 0.0 mm from the frame they stand on. `TURTLE`'s last frame is its first within 0.5 degrees.
- **Feet.** The three standing clips slide 0 mm. The kneel reads 10.5 mm in its worst frame: the right ankle turning over the ball of the foot, which moves 0.0 mm.
- **No snap.** The largest turn of a bone in one frame is the axe hand at the blow of the chop, 76 degrees. `WALL_HIT` 13, `KNEEL` 7, `TURTLE` 0.5.
- **Arms** (`arms()`). The arms posed here keep the hand in line with the forearm (0 degrees in the turtle and in the kneel's hold) and the forearm within 40 degrees of neutral. The shield arm's elbow is bent 93 degrees or more through both wall clips. The axe hand is bent at the wrist in the wall's guard, 19 degrees toward the little finger, which stands the axe upright, in `CHEER`, 16 the same way, and in the chop: 20 degrees toward the thumb in the wind-up, 29 toward the little finger at the blow and 33 after it. The axe arm's elbow is bent 49 degrees or more through the chop.
- **No arm is wrung** (`wrung()`). From the rest pose's, the axe hand is turned about its forearm 49 degrees at the most (the top of the chop), the shield hand 71 (the turtle); no elbow is turned about itself more than 8 degrees, but the kneel's shield arm on its first frames, 41, which is `STANDBY`'s.

What is weak:

- The wall is `DEFEND`'s, and the clips join it: its shield hand is bent 35 degrees off the forearm (37 at the most in `WALL_HIT`). Both wall clips carry that.
- The round shield, 62 cm across, covers the head and the left shoulder in the turtle and no more. In the kneel it cannot reach the ground at this arm's length; it stands beside the knee, in the hand.
- The model's mail skirt and belt break up over a raised thigh (the turtle's crouch, the kneel), and its sleeve bunches at the armpit under the raised shield arm. Those are the model's skin, not the clips'.
- The body's shoulder does not bear a high arm: see "The arm that is lifted". The sleeve still bags at the armpit.
- At the top of the chop the haft passes close over the helmet's crown behind it; it touches it on no frame.
- The turtle only breathes; a man hit under it has no clip. Its raised sleeve comes to the helmet's brim.
- `WALL_HIT`'s name ends in `HIT`, and the game finds a clip by the end of its name (`Map3DAnimator.clip_named`). `HIT` comes before it in the file's list, so `HIT` still answers a hit and the name is kept; the spearman's file keeps the same names.
- The export carries the socket bones' keys: the source's clips hold the haft at two places, a third up it and at its butt, and `HIT_2` moves between them (47 mm in the written file).

## The arms of the game's clips

`guard()`, `untwist()` and `strikes()` in `clips.py` mend the arms of the clips the other foot shares with him, in the work file; the export takes them into the game file.

A capture laid on this rig leaves its turn about the arm's length where the retarget put it: at the elbow, where the forearm's control is turned about itself against the upper arm, up to 105 degrees in the axe arm (`ATTACK`, `SLASH`) and 124 in the shield arm (`ATTACK_VAR1`). An elbow is a hinge and does not turn, so the sleeve is wrung there. And `DEFEND` holds the axe upright by the helmet with the palm to his own face: the forearm is turned 146 degrees from the rest pose's, where a forearm turns some 80 either way.

- `guard()` gives the wall its axe arm (`GUARD`): the elbow down by the ribs, the forearm forward and up, the thumb up, the axe upright before the right shoulder with its bit to the front, the fist at chest height. The hand is turned 45 degrees about the forearm there. Every other frame keeps what its arm did since the first, so the wall breathes as it did and its loop closes.
- `untwist(clip, side)` keeps the shoulder, the wrist and the hand's turn in the world on every frame, so the axe and the shield do not move. The elbow's turn past 30 degrees is handed down the forearm to the wrist, where the rig's twist bone spreads it along the forearm as a forearm turns; an elbow is left with 45 at the most (`ROLL`). Where the hand would then be turned more than 70 degrees about the forearm (`WRING`), the whole arm is swung about the line from shoulder to wrist, the elbow lifted or dropped as a man does to turn his hand: the least that will do, changing little from frame to frame, none on a clip's first and last frame, and never bringing the elbow nearer the trunk. Only `ATTACK` needs a swing, up to 25 degrees. A frame that needs nothing keeps its keys, and so does a clip.

What `wrung(clips, side)` reads, degrees from the rest pose's, before and after; a clip that is not listed reads the same or within 10 degrees:

| Clip | Axe arm, at the elbow | Axe hand about the forearm | Shield arm, at the elbow | Shield hand about the forearm |
| --- | --- | --- | --- | --- |
| `DEFEND` | 0 | 146 to 45 | 0 | 64 |
| `ATTACK` | 105 to 41 | 94 to 48 | 89 to 45 | 8 to 45 |
| `SLASH` | 105 to 41 | 12 to 44 | 48 to 42 | 6 to 7 |
| `ATTACK_VAR1` | 88 to 41 | 44 to 48 | 124 to 45 | 44 to 64 |
| `ATTACK_2` | 32 | 27 | 85 to 45 | 13 to 40 |
| `SLASH_2` | 77 to 41 | 9 to 28 | 69 to 45 | 8 to 26 |
| `SLASH_3` | 102 to 41 | 17 to 47 | 50 to 43 | 22 |
| `BLOCK` | 24 | 3 | 118 to 45 | 4 to 68 |
| `BLOCK_2`, `BLOCK_3`, `BLOCK_4` | 24 or less | 4 or less | 96 to 99, to 45 | 4 or less, to 50 to 54 |
| `HIT_2` | 47 to 42 | 5 to 3 | 89 to 45 | 2 to 45 |
| `HIT_3` | 57 to 44 | 14 to 19 | 45 to 42 | 8 |
| `DEATH` | 78 to 45 | 5 to 37 | 69 to 45 | 4 to 28 |
| `DEATH_2` | 76 to 45 | 4 to 31 | 48 to 43 | 2 to 5 |

`guard()` and `untwist()` leave the axe and the shield 0.00 mm and 0.00 degrees from where the clip had them, in every frame; each clip's largest turn of a bone in one frame is as it was (`BLOCK_3` 16.2 to 16.9 degrees, the others the same); and `touches()` reads the same, but for `ATTACK_VAR1`, which no longer has the shield in the body on two frames.

### The strikes' wrist

The six strikes (`STRIKES`) are captures of a sword. At the end of a cut the arm is straight and the axe hand is bent off the forearm's line, toward its little finger, 59 to 80 degrees, twice what a wrist does, so that the haft lies along the forearm as a blade would: 1 to 20 degrees off it at the least. It reads as a forearm broken at the hand. `strikes()` mends the axe arm of each in two steps:

- `untwist(clip, ".r", SWING)` again, to 45 degrees instead of 70: a swing shows the sleeve all round, a guard does not.
- `unhook(clip)` brings the hand back until it is bent off the forearm's line 18 degrees at the most, and no more than 8 past that (`WRIST`), whichever way it bends. A third of the way (`TURN`) the axe turns, about its head, so the head stays where the cut has it; the rest of the way the forearm is brought round behind the hand, and the elbow folds to let it, which takes the wrist and the axe a little nearer the shoulder. The forearm keeps the turn it has at the elbow. Each frame is its own; the mend grows over a clip's first three frames and goes over its last three, so every strike starts and ends where it did.

A share of 0 keeps the axe's line exactly and folds the elbow up beside the shoulder; a share of 0.6 moves the head 8 to 14 cm and takes the axe through the shield in `SLASH`; at 0.35 the two cancel and the head hardly moves. Turning the hand alone, with the arm left as the capture has it, moves the head 24 to 38 cm: the axe stands up at the end of the cut, the blow does not land, and the axe goes through the shield and the body in `SLASH`, `SLASH_3` and `ATTACK_2`.

| Clip | Hand off the forearm, most | Haft off the forearm, least | Head moved, most | Haft turned, most | Largest turn of a bone in a frame |
| --- | --- | --- | --- | --- | --- |
| `ATTACK` | 59 to 26 | 20 to 50 | 31 mm | 12 | 51.6 to 52.3 |
| `ATTACK_2` | 71 to 26 | 13 to 50 | 35 mm | 16 | 75.8 |
| `ATTACK_VAR1` | 75 to 26 | 15 to 50 | 36 mm | 17 | 73.4 to 65.2 |
| `SLASH` | 80 to 26 | 3 to 50 | 26 mm | 19 | 87.5 |
| `SLASH_2` | 66 to 26 | 13 to 50 | 36 mm | 14 | 55.7 to 48.6 |
| `SLASH_3` | 75 to 26 | 1 to 50 | 33 mm | 17 | 63.7 to 54.1 |

`touches()` on the strikes, before and after: `ATTACK`, `ATTACK_VAR1` and `SLASH_2` the same; `SLASH` has the axe at the shield on frame 33 instead of 31; `SLASH_3` has it at the body on frame 23 instead of 25; `ATTACK_2` has it at the shield on frame 7 as well as on 6, 14 and 15.

What is left:

- An elbow may still be turned 45 degrees (41 in the strikes), and the axe hand 48 about its forearm (`ATTACK`, `ATTACK_VAR1`), the shield hand 68 (`BLOCK`).
- Where the strikes' arm is nearly straight, the fold `unhook()` gives the elbow is not the way the hand's turn would have it: in `ATTACK_VAR1` on frames 24 to 26 and in `SLASH_3` on frames 20 to 23 the elbow is bent 30 to 46 degrees in a plane that the forearm would have to turn 95 to 135 degrees from neutral to reach, and from the front the elbow of `ATTACK_VAR1` reads as bent in toward the body there. Swinging the forearm about the hand's line brings that to 106 to 127 degrees and no nearer, bends the elbow 50 degrees and moves the head 5 to 7 cm, so it is not done. To have these frames right, the cut wants making anew for an axe.
- At the limit the haft is 50 degrees off the forearm; seen along the arm it can still read as lying on the sleeve (`ATTACK_VAR1` 31 and 38, `SLASH_3` 21).
- The shield hand is the captures': bent off its forearm 48 degrees in `ATTACK`, 59 in `ATTACK_VAR1`, 72 in `ATTACK_2` and 70 in `TURN_180_2`. Bringing it back moves the shield.
- Outside the strikes the axe hand is bent 52 degrees to its little finger in `DEATH_2`, as he falls, and 40 in `HIT_3`.

## The arm that is lifted

The game skins a body linearly: a sleeve vertex goes to the average of where its bones would take it. The upper arm hangs on the shoulder girdle and on itself, so the further the arm is turned against the girdle, the thinner the sleeve; at 180 degrees the two cancel and it closes to a point. Blender's own skinning on this file keeps the volume and does not show it, so an arm is judged on the exported file. The least width left of the sleeve between shoulder and elbow, against the rest pose's (the thinnest slice, any frame), and the most the arm is turned against the girdle:

| Clip | Width before | Width now | Turned before | Turned now |
| --- | --- | --- | --- | --- |
| `CHEER` | 0.24 | 0.89 | 178 | 79 |
| `WALL_CHOP` | 0.49 | 0.68 | 127 | 97 |
| `TURTLE` | 0.70 | 0.90 | 109 | 71 |
| `KNEEL` | 0.77 | 0.90 | 65 | 51 |

So a raised arm here lifts the girdle with it (`shrug` in `_chain()`), keeps the elbow out at his right, and does not go up straight or across the chest. `cheer()` gives `CHEER` such an arm: the capture throws the arm up from the upper arm alone; here it goes from the clip's first frame to `CHEERS` and back, the forearm and the hand a frame and two behind the upper arm, and he throws the axe up twice in the hold. The trunk, the head, the legs and the shield arm are the capture's.

Helper bones between the girdle and the arm, new weights and another bind pose were each tried on the exported file and take a fifth of the fault away in `CHEER` and a third in the chop at the best; the pose is what mends it. The six strikes still have it for a few frames (`ATTACK` 0.36 of the width, `ATTACK_VAR1` 0.35), at the speed of the blow.

## The shoulder plates

`plates()` of `tools/units3d/infantry_arp/shoulder.py` (the body is the infantry's) weighs each shoulder plate as one piece hinged at the neck: the two fifths of it next to the neck still run from the shoulder girdle to the arm, and the rest takes half of the upper arm's swing, which is what its outer edge had. The plate so tilts down with a hanging arm as before and lifts with a raised one without folding. How far the stiff part of a plate leaves its own shape (the largest distance of a vertex from the best fit of the rest pose's plate), in millimetres:

| Pose | Before | After |
| --- | --- | --- |
| `GARRISON`, the axe arm down | 20.6 | 1.5 |
| `WALL_CHOP`, the top | 25.4 | 0.8 |
| `ATTACK`, the top | 10.5 | 1.3 |
| `CHEER`, the axe arm up | 29.9 | 0.9 |
| `TURTLE`, the shield arm | 14.7 | 0.7 |
| `DEFEND`, the shield arm | 25.1 | 0.7 |

It changes the weights of 39 vertices a side and nothing else; a plate vertex keeps four influences. A plate made wholly stiff (one set of weights for all of it) was tried and given up: with the arm down its edge stood off the sleeve and the skin between them showed as a tear, and its edge by the neck see-sawed and dragged the mail there into streaks.

The axemen's work file and game file have it. The infantry's and the heavy infantry's files, which share the body, do not yet.

## The rings of the mail

The body's map gives a mail ring some ten texels, and the source has no rings there but a black and white speckle. The rings are a small repeating tile instead, laid by the scene's material (`scenes/models/units/axemen.tscn`, the `detail_` fields) over the atlas:

- `tools/units3d/infantry_arp/mail_maps.py` draws the tile, linked rings woven four in one, 15.5 mm from ring to ring (half as large again as real mail, so that it is seen): `infantry_mail_rings.png`, what it does to the colour, and `infantry_mail_rings_n.png`, its relief, 512 texels a side; and `infantry_mail_mask.png`, where the body's classes say mail and the dark blots in it that they call cloth. They lie beside the infantry's tunic mask. The axemen's own, `axemen_tunic_mask.png`, is that one without the specks it has in the mail, where the realm's colour would show between the rings.
- `tools/units3d/infantry_arp/mail_uv.py` gives the body's mail a second UV map in metres: a tube an arm, a leg and the trunk, each opened where it is seen least and laid flat, its rows round the limb. The rings are 0.90 to 1.12 of their size over nine tenths of the mail; the rows are 8 degrees off round the limb in the middle case and 34 in the worst tenth. The mesh gains no triangle; 435 vertices are split by the seams.
- `game_export.py` leaves only light and dark in the atlas under the mail, no speckle and no relief, with one roughness and one share of metal.
- `figure_front.gdshader` lays the tile as the scene's material does, with the relief turned by the second map's own directions. A figure whose material has no detail pays nothing for it.

The tile has mipmaps: from far off the rings run together into an even grey, where a speckle would shimmer. The infantry and the heavy infantry share the body and could wear the same tile; their files and scenes are not changed.

## The surfaces

`python3 tools/units3d/axemen/maps.py <the source's textures folder> <out folder>` (system Python with OpenCV) writes the axeman's roughness and metal maps anew, `body_mr.png` and `HandAxe_mr.png`, beside the work file; the source's own maps are the infantry's too and are not written to. The source's maps let one kind run into the next: the leather went down to a roughness of 0.37, an oiled sheen, within reach of the plate's 0.40, and the axe's iron was only 0.18 metal. Here each kind of surface gets one roughness and one metal of its own, with only its fine variation kept (`BODY`, `AXE` in the script):

| Surface | Roughness | Metal | Before (mean roughness) |
| --- | --- | --- | --- |
| cloth | 0.92 | 0 | 0.87 |
| leather, the green jerkin and the brown straps | 0.68, 0.66 | 0 | 0.58, 0.56 |
| mail (the game file has its own: `game_export.py`) | 0.50 | 1 | 0.42 |
| plate | 0.36 | 1 | 0.40 |
| the axe's iron | 0.46 | 1 | metal 0.18 |
| the axe's haft and its wrap | 0.76, 0.72 | 0 | 0.39, 0.58 |

The body's kinds come from the infantry's class map (`body_class.npy` in the source's textures); the axe has none and is classed by colour. The shield's map is kept. The export builds the axeman's own atlas from these maps (`assets/3D/units/axemen/axemen_axemen_atlas*.jpg`); the infantry's and the heavy infantry's atlases are their own files, built from the infantry's source maps, and do not change with them.

## The hand on the haft

`grip()` in `clips.py`. The source's clips hold the axe in one open fist, the same in every clip, with the haft through the knuckles and 23 mm inside the palm's skin. `grip()` lays the haft across the palm, turned as the clips have it and as near the palm as the skin lets it, and closes the four fingers and the thumb on it with the spearman's solver (`tools/units3d/spearman/grip.py`). It changes every clip of the source alike, 52 actions: the same fist and the same seat, so each still starts where another ends.

- **The flesh gives.** The haft is 40 mm thick, and the model's fingers are 73 mm long and 22 mm thick: fingers that only touch the wood come a third of the way round it and read as a hand laid on the haft. The palm and the pads press 7 mm into the wood (`GIVE`), which no camera sees, and the fingers come half round: the index finger bends 142 degrees over its three joints, the middle finger 158.
- **The thumb comes round the other way** and ends on the wood before the index and middle fingers' tips: it cannot lie over fingers that end on the far side of the haft.
- **Off the knob.** The clips hold the haft at two places, a third up it and at its butt. At the butt the source has the two last fingers on the swell of the knob; the hand goes 34 mm up the haft, so the little finger sits on the knob's shoulder, and a clip that moves between the two places (`HIT_2`) goes there by its share of the way. The fingers close on the thicker of the two places, so one fist serves every clip and no cut between clips moves a finger.

The axe lies 21 mm from where the source has it in the hand, The shield hand is the source's: its thumb stands up behind the shield, and the game export folds it down (`tools/units3d/infantry_arp/game_export.py`, `thumb_tip`).

## The game file

`game_export.py` is the foot soldiers' export (`tools/units3d/infantry_arp/game_export.py`) with the axemen's values: the four clips above join the infantry's twenty under their own names, `TURTLE` loops, and the four are set on the ground as the game skins them (`SETTLE`; `KNEEL` stood 5 mm off it). It runs headless on the last stage of the work file (`axemen_clips_23_arms.blend`) and saves nothing:

```
Blender -b -y axemen_clips_23_arms.blend --python tools/units3d/axemen/game_export.py -- ROOT OUT.json
Blender -b --factory-startup --python tools/units3d/axemen/check_glb.py -- GLB OUT.json
```

The export looks for the body's classes beside the file it runs on, so the stage's `textures/` folder holds a copy of the infantry's `body_class.npy`. `check_glb.py` is the spearman's round trip of the written file with the axemen's clips; its `problems` are empty for the installed file. The strikes, the hits and the walk are captures that lunge or hop, so their lowest skin leaves the ground (`LEAPS`: 3.8 to 49.2 mm, in the file before this one as in this); every other clip stands within 2 mm of it.

Installing follows `tools/units3d/infantry_arp/README.md`: the pivot pair is appended from the committed solve (`tests/fixtures/axemen_pivot_mapping.json`, `tools/units3d/soldier_arp/pivot.py`), whose axe hand `regrip.py` first gives the clips' fist and seat (the solve was made over the source's open hand), the file and its three atlas maps are copied into `assets/3D/units/axemen/`, `TURTLE` has its loop in `axemen.glb.import`, and one import pass follows. The tunic mask is the infantry's and is not installed.

What the file holds: 24 clips and the pivot pair, 9,105 triangles, 70 bones, rest height 1.636 m. The walk's `stride_m` 1.4838 and `steps` 0.2121;0.9091 are the file's before it, so the axemen's row of `army_art.csv` stands; the keys of the twenty clips are as many as before, so the duel's `contact` shares stand. The duel's `reach` is measured off the installed strikes (`tests/map3d/duel/test_duel_reach.gd`), and with the hand in line with the forearm the axe's head lands 4 to 6 cm nearer: the longest blow reaches 1.69 m, where it reached 1.73. The axe passes the leg at 0.49 m in the walk (0.51 before `grip()` moved the axe in the hand). The three atlas maps are the infantry's body with `maps.py`'s surfaces and the plain mail under the rings.

`review.gd` draws the installed figure as the map draws him, in a realm's dye beside the infantryman, at each strike's contact share and in the four new clips (the spearman's look check with the axeman's rows).

## The work files

Local, in `assets/3D/model_wip/blender_output/units/axemen/`: a copy of the source and a stage a step. The last one holds the four clips and `CAP_KNEEL`, the fist of `grip()` in every clip, the shoulder plates and the maps of `maps.py`, which lie in `textures/` beside it.
