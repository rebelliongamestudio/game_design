# The axemen's new clips

The axeman in the game is the infantry's body with the hand axe and the round shield; `tools/units3d/infantry_arp/README.md`, "The axemen", says how his game file is built and what its 22 clips are. This folder makes the clips the battle design and the king's rite ask of him that the game file does not hold yet (#1876, under #1306). They are actions in a local work file. None is exported, none is in `assets/3D/units/axemen/`, and nothing in the game plays their names yet.

| Clip | What it is for |
| --- | --- |
| `WALL_HIT` | a blow taken on the raised shield by a man who holds the wall; without it he drops out of the wall, since `HIT` starts from the open guard |
| `WALL_CHOP` | the strike of a man who holds the wall: a chop from behind the shield (#908, package I) |
| `TURTLE` | the shield overhead, for the ranks behind the front in the turtle (#908, package I) |
| `KNEEL` | kneel and rise, for the king's rite before a battle (`docs/design/BATTLE_PARLEY.md`, §6 and §7) |

The other two clips #908 asks of the axemen are in the game file: the shield wall in front is `DEFEND`, and the walk with the shield up is `MARCH`, which carries the shield before the chest. Of what the game plays today the axemen lack nothing: their file holds the same 22 clips as the other foot, and `data/screens/map3d/map3d_animation.csv` and the axemen's row of `army_art.csv` ask for no other name. `DEFEND` plays for a regiment that stands under the Hold stance on the map; in a drawn battle every man who is not striking stands in `GARRISON` (`scripts/map3d/map3d_unit_action.gd`), so the wall clips are for a battle that draws the wall, which no code does yet.

This folder also holds the axeman's surface maps for the work file (`maps.py`, "The surfaces") and the fist that holds the axe (`grip()`, "The hand on the haft"); both are in the work file only, until an export.

## The clips

`clips.py`, in the open Blender on the axemen's rigged source (`assets/3D/model_wip/blender_output/infantry/infantry_handaxe_shield.blend`, local, saved under another name first: the source is not written to), a step a call; its header says how. Every clip is an action on the rig, 30 frames a second, from frame 1, beside the ones the source has. Nothing is generated: the bodies are the axeman's own clips and the motion captures the project has, and what the axe and the shield do is keyed here. The method is the spearman's (`tools/units3d/spearman/README.md`, "The clips"), and its helpers are read from his `clips.py` and from `tools/units3d/soldier_arp/hit_clips.py`.

1. `dress(folder)` points the body's and the axe's roughness and metal images at the maps of `maps.py`; `grip()` closes the axe hand on the haft in every clip the source has. Both come first: the new clips are copied from the source's.
2. `kneeling(folder)` retargets the kneeling actor from the local motion folder onto the rig, as `CAP_KNEEL`.
3. `wall_hit()`, `wall_chop()`, `turtle()`, `kneel()`: a call a clip. Each takes the values it was made with as its defaults.
4. `gates(names)`, `arms(names)` and `touches(name)` measure each clip; the spearman's `clips_view.py` draws it in the file's own materials, world and light (its world and `lookdev_sun`; `preview_sun` is hidden from the render), so the surfaces show as they are.

| Clip | Frames | The body | The axe and the shield |
| --- | --- | --- | --- |
| `WALL_HIT` | 22 | the wall of `DEFEND`'s first frame, with what the trunk and head of the pack's actor do as a blow lands on his shield (`impact`), eased out so that it ends on the wall | the shield driven 14 cm back to the chest on the fifth frame and pushed out again, the elbow bent throughout and the wrist keeping its face to the front; the axe cocked on the shoulder as in the wall |
| `WALL_CHOP` | 30 | the wall. As the axe goes back he sits back over the rear foot, the pelvis 13 cm back and 4 cm down, the trunk stretched back and the right shoulder back; as it comes down he presses in, the pelvis 12 cm forward of the wall and 5 cm down onto the front foot, with half of what the trunk of the axeman's `ATTACK` does in its drive | the axe arm is one chain, keyed joint by joint in the chest's own frame (`CHOP`): the elbow rises before him with the forearm upright and the axe laid back level over the shoulder; the upper arm starts down first and the elbow closes a little more behind it; the elbow opens as the upper arm arrives and the wrist lets go last, the blow on the eleventh frame, held four frames, drawn back by the folding elbow. The shield stays before him, goes 6 cm aside for the arm and out before the trunk as it presses in |
| `TURTLE`, loop | 76 | the guard of `STANDBY`, breath and all: the pelvis 10 cm lower, the left shoulder shrugged, the neck and head ducked | the shield flat over the helmet, the elbow out and forward; the axe low before the right thigh, its head forward. Both arms give a little once a loop |
| `KNEEL` | 93 | from `STANDBY`'s first frame down on the right knee, the left foot on its footprint, the head bowed; held from frame 30 to 64; up again, leaning over the front foot. Through the hold the trunk takes half of the kneeling actor's stir | the shield lowered to stand beside the raised knee; the axe arm hanging, the axe low and level beside the knee that is down |

How a clip is put together:

- **It starts where the game's clips stand.** The wall clips start and end on the first frame of `DEFEND`, the kneel on the first frame of `STANDBY`, to the last bone; the turtle is `STANDBY`'s loop. So the game can cut from the standing clip to the new one and back with no step.
- **A capture is laid on the axeman's own pose**, not played from its own (`lay()`): what the actor does after his first frame, on the pose the clip stands in. The actor's stance is not the axeman's, and his shield is not where the wall has it.
- **A striking arm is one chain, and the shoulder leads it.** The chop's arm is keyed as the chest sees it (`_chain()`): the upright plane it swings in, the upper arm's lift in that plane, the elbow, the forearm's turn and the wrist, a curve each. The trunk carries the whole arm, and each joint moves after the one above it: in the drive the upper arm turns fastest on the tenth frame (41 degrees), the forearm on the tenth and eleventh (48), the axe on the eleventh (73). The elbow is bent 78 degrees at the top, closes to 90 as the upper arm starts down, and opens to 63 and then 31 at the blow; it is never straight. The axe's head comes down from 1.8 m to 1.12 m over the ground, 1.1 m before him, and sinks to 0.93 m in the hold as the wrist lets go.
- **An arm that holds a pose is posed first.** Where no capture holds the pose (a shield overhead, a shield beside a knee, an axe hanging), the arm is posed first and the gear follows the hand (`pose_arm()`): the upper arm and the forearm each point where the pose says, the hand lies in line with the forearm, and the forearm's turn is counted from neutral. A hand that is only moved keeps its bend and its turn (`carry()`).
- **A strike is gathered by the whole body.** In the wind-up the trunk stretches back a little, the striking shoulder back and the weight on the back foot, the head left on the foe; in the drive it presses forward and down onto the front foot. The chop's waist leans 10 degrees forward in the wall, 4 at the top of the wind-up and 19 at the blow, and the chest goes further back than the waist; its shoulders turn 65 degrees between the two; the rear knee bends 24 degrees more as he sits back, the front knee 25 more as he presses in; the head travels 25 cm back and then 50 forward.
- **The feet of a standing clip stay on the footprints of its first frame** (`stand()`). The kneel's legs are placed: the right foot turns on the ball of the foot, which never moves, and the knee comes down ahead of it.

What the clips are held to, and what the checks read on the work file:

- **On the ground.** The wall clips' soles read 0 mm, the turtle's within 0.1 mm. In the kneel the lowest skin is 0 to 5 mm over the ground and never under it; the knee that is down is 3 mm over it.
- **No gear in the body, no axe in the shield**: no frame of any clip (`touches()`).
- **The ends.** `WALL_HIT`, `WALL_CHOP` and `KNEEL` start and end 0.0 degrees and 0.0 mm from the frame they stand on. `TURTLE`'s last frame is its first within 0.5 degrees.
- **Feet.** The three standing clips slide 0 mm. The kneel reads 10.5 mm in its worst frame: the right ankle turning over the ball of the foot, which moves 0.0 mm.
- **No snap.** The largest turn of a bone in one frame is the axe hand at the blow of the chop, 74 degrees; `WALL_HIT` 13, `KNEEL` 7, `TURTLE` 0.5.
- **Arms** (`arms()`). The arms posed here keep the hand in line with the forearm (0 degrees in the turtle and in the kneel's hold) and the forearm within 60 degrees of neutral. The shield arm's elbow is bent 93 degrees or more through both wall clips. The axe hand is bent at the wrist only in the chop: 34 degrees toward the little finger at the blow and after it, where `ATTACK` has 49.

What is weak:

- The wall is `DEFEND`'s, kept as it is so that the clips join it: its shield hand is bent 35 degrees off the forearm (37 at the most in `WALL_HIT`), and its axe arm's forearm is turned 110 degrees from neutral. Both wall clips carry that.
- The round shield, 62 cm across, covers the head and the left shoulder in the turtle and no more. In the kneel it cannot reach the ground at this arm's length; it stands beside the knee, in the hand.
- The model's mail skirt and belt break up over a raised thigh (the turtle's crouch, the kneel), and its sleeve bunches at the armpit under the raised shield arm. Those are the model's skin, not the clips'.
- In the chop's wind-up the chest stands almost side-on to the foe, the striking shoulder drawn back, so from the front the axe lies over the far side of the helmet and comes round with the trunk, not straight over the right shoulder.
- The turtle only breathes; a man hit under it has no clip. Its raised sleeve comes to the helmet's brim.
- In the kneel's hold the axe is level in a hand that hangs: the grip holds the haft square to the forearm.
- `WALL_HIT`'s name ends in `HIT`, and the game finds a clip by the end of its name (`Map3DAnimator.clip_named`). `HIT` itself comes first in the list today; the name is to be settled when the clip is installed.
- The export must carry the socket bones' keys: the source's clips hold the haft at two places, a third up it and at its butt, and `HIT_2` moves between them.

## The surfaces

`python3 tools/units3d/axemen/maps.py <the source's textures folder> <out folder>` (system Python with OpenCV) writes the axeman's roughness and metal maps anew, `body_mr.png` and `HandAxe_mr.png`, beside the work file; the source's own maps are the infantry's too and are not written to. The source's maps let one kind run into the next: the leather went down to a roughness of 0.37, an oiled sheen, within reach of the plate's 0.40, and the axe's iron was only 0.18 metal. Here each kind of surface gets one roughness and one metal of its own, with only its fine variation kept (`BODY`, `AXE` in the script):

| Surface | Roughness | Metal | Before (mean roughness) |
| --- | --- | --- | --- |
| cloth | 0.92 | 0 | 0.87 |
| leather, the green jerkin and the brown straps | 0.68, 0.66 | 0 | 0.58, 0.56 |
| mail | 0.50 | 1 | 0.42 |
| plate | 0.36 | 1 | 0.40 |
| the axe's iron | 0.46 | 1 | metal 0.18 |
| the axe's haft and its wrap | 0.76, 0.72 | 0 | 0.39, 0.58 |

The body's kinds come from the infantry's class map (`body_class.npy` in the source's textures); the axe has none and is classed by colour. The shield's map is kept. The game file is built from the source's maps by `tools/units3d/infantry_arp/game_export.py`, so the axeman in the game, and the infantry and heavy infantry who share the body, change only when an export takes these maps.

## The hand on the haft

`grip()` in `clips.py`. The source's clips hold the axe in one open fist, the same in every clip, with the haft through the knuckles and 23 mm inside the palm's skin. `grip()` lays the haft across the palm, turned as the clips have it and as near the palm as the skin lets it, and closes the four fingers and the thumb on it with the spearman's solver (`tools/units3d/spearman/grip.py`). It changes every clip of the source alike, 52 actions: the same fist and the same seat, so each still starts where another ends.

- **The flesh gives.** The haft is 40 mm thick, and the model's fingers are 73 mm long and 22 mm thick: fingers that only touch the wood come a third of the way round it and read as a hand laid on the haft. The palm and the pads press 7 mm into the wood (`GIVE`), which no camera sees, and the fingers come half round: the index finger bends 142 degrees over its three joints, the middle finger 158.
- **The thumb comes round the other way** and ends on the wood before the index and middle fingers' tips: it cannot lie over fingers that end on the far side of the haft.
- **Off the knob.** The clips hold the haft at two places, a third up it and at its butt. At the butt the source has the two last fingers on the swell of the knob; the hand goes 34 mm up the haft, so the little finger sits on the knob's shoulder, and a clip that moves between the two places (`HIT_2`) goes there by its share of the way. The fingers close on the thicker of the two places, so one fist serves every clip and no cut between clips moves a finger.

The axe lies 21 mm from where the source has it in the hand, so the turtle's and the kneel's axe arms stand a little further out, to keep the butt clear of the thigh. The shield hand is the source's: its thumb stands up behind the shield, and the game export folds it down (`tools/units3d/infantry_arp/game_export.py`, `thumb_tip`).

## The work files

Local, in `assets/3D/model_wip/blender_output/units/axemen/`: a copy of the source and a stage a step. The last one holds the four clips and `CAP_KNEEL`, the fist of `grip()` in every clip and the maps of `maps.py`, which lie in `textures/` beside it.
