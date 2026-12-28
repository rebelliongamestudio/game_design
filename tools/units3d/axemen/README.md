# The axemen's new clips

The axeman in the game is the infantry's body with the hand axe and the round shield; `tools/units3d/infantry_arp/README.md`, "The axemen", says how his game file is built and what its 22 clips are. This folder makes the clips the battle design and the king's rite ask of him that the game file does not hold yet (#1876, under #1306). They are actions in a local work file. None is exported, none is in `assets/3D/units/axemen/`, and nothing in the game plays their names yet.

| Clip | What it is for |
| --- | --- |
| `WALL_HIT` | a blow taken on the raised shield by a man who holds the wall; without it he drops out of the wall, since `HIT` starts from the open guard |
| `WALL_CHOP` | the strike of a man who holds the wall: a chop from behind the shield (#908, package I) |
| `TURTLE` | the shield overhead, for the ranks behind the front in the turtle (#908, package I) |
| `KNEEL` | kneel and rise, for the king's rite before a battle (`docs/design/BATTLE_PARLEY.md`, §6 and §7) |

The other two clips #908 asks of the axemen are in the game file: the shield wall in front is `DEFEND`, and the walk with the shield up is `MARCH`, which carries the shield before the chest.

## The clips

`clips.py`, in the open Blender on the axemen's rigged source (`assets/3D/model_wip/blender_output/infantry/infantry_handaxe_shield.blend`, local, saved under another name first: the source is not written to), a step a call; its header says how. Every clip is an action on the rig, 30 frames a second, from frame 1, beside the ones the source has. Nothing is generated: the bodies are the axeman's own clips and the motion captures the project has, and what the axe and the shield do is keyed here. The method is the spearman's (`tools/units3d/spearman/README.md`, "The clips"), and its helpers are read from his `clips.py` and from `tools/units3d/soldier_arp/hit_clips.py`.

1. `kneeling(folder)` retargets the kneeling actor from the local motion folder onto the rig, as `CAP_KNEEL`.
2. `wall_hit()`, `wall_chop()`, `turtle()`, `kneel()`: a call a clip. Each takes the values it was made with as its defaults.
3. `gates(names)`, `arms(names)` and `touches(name)` measure each clip; the spearman's `clips_view.py` draws it.

| Clip | Frames | The body | The axe and the shield |
| --- | --- | --- | --- |
| `WALL_HIT` | 22 | the wall of `DEFEND`'s first frame, with what the trunk and head of the pack's actor do as a blow lands on his shield (`impact`), eased out so that it ends on the wall | the shield driven 14 cm back to the chest on the fifth frame and pushed out again, the elbow bent throughout and the wrist keeping its face to the front; the axe cocked on the shoulder as in the wall |
| `WALL_CHOP` | 30 | the wall. As the axe goes back he sits back over the rear foot, the pelvis 13 cm back and 4 cm down, the trunk stretched back and the right shoulder back; as it comes down he presses in, the pelvis 12 cm forward of the wall and 5 cm down onto the front foot, with half of what the trunk of the axeman's `ATTACK` does in its drive | the axe arm is `ATTACK`'s: back over the shoulder with the elbow bent and up before him (the actor's own swings wide of a man in a rank), the elbow kept bent over the top and straightened in the drive, down in four frames, the blow on the eleventh, held four frames, drawn back. The haft is turned at the wrist to point at the man before him. The shield stays before him, goes 6 cm aside for the arm and out before the trunk as it presses in |
| `TURTLE`, loop | 76 | the guard of `STANDBY`, breath and all: the pelvis 10 cm lower, the left shoulder shrugged, the neck and head ducked | the shield flat over the helmet, the elbow out and forward; the axe low before the right thigh, its head forward. Both arms give a little once a loop |
| `KNEEL` | 93 | from `STANDBY`'s first frame down on the right knee, the left foot on its footprint, the head bowed; held from frame 30 to 64; up again, leaning over the front foot. Through the hold the trunk takes half of the kneeling actor's stir | the shield lowered to stand beside the raised knee; the axe arm hanging, the axe low and level beside the knee that is down |

How a clip is put together:

- **It starts where the game's clips stand.** The wall clips start and end on the first frame of `DEFEND`, the kneel on the first frame of `STANDBY`, to the last bone; the turtle is `STANDBY`'s loop. So the game can cut from the standing clip to the new one and back with no step.
- **A capture is laid on the axeman's own pose**, not played from its own (`lay()`): what the actor does after his first frame, on the pose the clip stands in. The actor's stance is not the axeman's, and his shield is not where the wall has it.
- **An arm is an actor's where one exists**, led in and out (`lead()`): the chop is `ATTACK`'s arm. Where no capture holds the pose (a shield overhead, a shield beside a knee, an axe hanging), the arm is posed first and the gear follows the hand (`pose_arm()`): the upper arm and the forearm each point where the pose says, the hand lies in line with the forearm, and the forearm's turn is counted from neutral. A hand that is only moved keeps its bend and its turn (`carry()`).
- **A strike is gathered by the whole body.** In the wind-up the trunk stretches back a little, the striking shoulder back and the weight on the back foot, the head left on the foe; in the drive it presses forward and down onto the front foot. The chop's waist leans 10 degrees forward in the wall, 4 at the top of the wind-up and 19 at the blow, and the chest goes further back than the waist; its shoulders turn 71 degrees between the two; the rear knee bends 24 degrees more as he sits back, the front knee 25 more as he presses in; the head travels 25 cm back and then 50 forward.
- **The feet of a standing clip stay on the footprints of its first frame** (`stand()`). The kneel's legs are placed: the right foot turns on the ball of the foot, which never moves, and the knee comes down ahead of it.

What the clips are held to, and what the checks read on the work file:

- **On the ground.** The wall clips' soles read 0 mm, the turtle's within 0.1 mm. In the kneel the lowest skin is 0 to 5 mm over the ground and never under it; the knee that is down is 3 mm over it.
- **No gear in the body, no axe in the shield**: no frame of any clip (`touches()`).
- **The ends.** `WALL_HIT`, `WALL_CHOP` and `KNEEL` start and end 0.0 degrees and 0.0 mm from the frame they stand on. `TURTLE`'s last frame is its first within 0.5 degrees.
- **Feet.** The three standing clips slide 0 mm. The kneel reads 10.5 mm in its worst frame: the right ankle turning over the ball of the foot, which moves 0.0 mm.
- **No snap.** The largest turn of a bone in one frame is the axe hand coming over the top of the chop, 72 degrees; `WALL_HIT` 13, `KNEEL` 7, `TURTLE` 0.5.
- **Arms** (`arms()`). The arms posed here keep the hand in line with the forearm (0 degrees in the turtle and in the kneel's hold) and the forearm within 60 degrees of neutral. The shield arm's elbow is bent 93 degrees or more through both wall clips. The axe hand is bent at the wrist only in the chop: 54 degrees at the blow, as in `ATTACK`.

What is weak:

- The wall is `DEFEND`'s, kept as it is so that the clips join it: its shield hand is bent 35 degrees off the forearm (37 at the most in `WALL_HIT`), and its axe arm's forearm is turned 110 degrees from neutral. Both wall clips carry that.
- The chop ends on `ATTACK`'s arm: at the blow it is nearly straight, and the mail sleeve shows no corner at the elbow then.
- The round shield, 62 cm across, covers the head and the left shoulder in the turtle and no more. In the kneel it cannot reach the ground at this arm's length; it stands beside the knee, in the hand.
- The model's mail skirt and belt break up over a raised thigh (the turtle's crouch, the kneel), and its sleeve bunches at the armpit under the raised shield arm. Those are the model's skin, not the clips'.
- The turtle only breathes; a man hit under it has no clip. Its raised sleeve comes to the helmet's brim.
- In the kneel's hold the axe is level in a hand that hangs: the grip holds the haft square to the forearm.
- The export must carry the socket bones' keys: the chop moves the axe's grip along the haft as `ATTACK` does.

## The work files

Local, in `assets/3D/model_wip/blender_output/units/axemen/`: a copy of the source and a stage a step. The last one holds the four clips and `CAP_KNEEL`.
