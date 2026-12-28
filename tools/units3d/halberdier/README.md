# The halberdier

The spearman with a halberd in place of his spear (#1901): the same man, the same pavise, the same rig, grips and 22 clips (`tools/units3d/spearman/README.md`). Two things are the halberdier's own: the mesh on `Weapon`, and one bone's keys in each clip, which turn the blade.

| Part | Made by | State |
| --- | --- | --- |
| the halberd, 244 triangles | `gear.py` | built |
| the blade's turn through the 22 clips | `clips.py` | keyed and measured on a copy of the spearman's clips' source |
| the man, the pavise, the rig, the clips | the spearman's tools | the spearman's, unchanged |

With the man (18,518) and the pavise (1,148) that is 19,910 triangles, inside the foot soldier's 15,000 to 20,000. Still to do: the game file, by the tool that makes the spearman's (`tools/units3d/spearman/README.md`, "The game file"). The game holds no arm of this name: no row in `data/`, no rule. What the arm is in the game, and whether its look stands, are open in #1901.

Every step runs in the open Blender, a step a call; each file's header says how. Nothing is generated.

## The halberd

In the open Blender, on the spearman's gear file (`tools/units3d/spearman/README.md`, "The gear"), run `gear.py` and call `build(<the spearman's maps>)`. It makes `halberd` in the scene `spearman_gear` and replaces only itself.

- **What is the spear's.** The ash shaft, its iron shoe, the length of 2.5 m, the hand's place 0.83 m from the butt, the material and the atlas. The shaft and the shoe are one function of the spearman's `gear.py`, `pole(m, top)`, which both polearms call, so a hand that holds the spear holds the halberd and no grip is solved again.
- **What is new.** The head, 0.59 m of iron over the shaft: a socket, a leaf-shaped spike of 0.32 m over it, an axe blade that stands 0.21 m off the shaft to +X with a curved edge and a ground bevel, a straight fluke that reaches 0.2 m to -X, and under the socket two langets of 0.34 m down the shaft, one on each flat of the blade, two rivets each.
- **No new map.** The head's iron takes its texels from the spearhead's strip of the spearman's atlas (`gear_maps.py`, `HEAD`), laid flat over each plate; the langets and rivets from its iron. The halberd is steel of the same brightness as the spearhead it stands beside.
- **Forged iron meets in edges.** The head is a mesh of its own with every edge over 6 degrees sharp, joined to the pole, whose round keeps the spear's 50.

## The blade's turn

A spear is round. The spearman's clips let the fist sit at any turn about the shaft, and the spear turns with the fist, since no eye can tell where a leaf's flat looks. With the same keys a blade on one side shows that turn: it stands up to 106 degrees from where a halberd is carried, and moves by up to 83 degrees inside one clip (`CHEER`).

`clips.py` therefore turns the halberd about its own shaft inside the fist, a key a frame on the socket bone `cc_weapon.r`. The shaft stays where it was. The body, the arms, the fingers and the pavise are the spearman's, key for key: the arms and wrists are not judged again here.

1. Copy the spearman's clips' source to a new stage file; `exec()` `clips.py` with `__file__` set to its path.
2. `arm(<the gear's .blend>)` puts the mesh `halberd` on `Weapon`. The object, its socket and its seat stay.
3. `face(name)` for each name of `CLIPS`.
4. The spearman's own `gates(names)`, and `head(names)` for what a spear never had to pass.

Where the blade goes is one value, `CARRY`: forward and down. So the blade looks forward on an upright shaft, down on a levelled one, and between them the nearest the shaft allows. A halberd that is let go in a death keeps the turn it left the hand with, comes round to the nearer flat by the frame it comes to rest, and lies on the ground on its flat.

What is measured, on all 22 clips:

- **The spearman's gates pass.** No frame has the halberd in the body or in the pavise. Soles, slide and the largest turn of a bone in one frame are the spearman's to the digit, since no key of the body changed: 10,340 curves compared with the spearman's source differ by 0.
- **The blade does not snap.** Its direction turns at most 9.1 degrees in one frame (the two deaths, on the way down), 8.7 in `CHEER`, 6.1 in `KNEEL`, under 4 elsewhere. In a loop the socket's last key is its first.
- **The rule always has a say.** `free` is how much of `CARRY` stands off the shaft; at 0 the shaft points along it and the turn would be arbitrary. Its least is 0.41 (`ROAD`).
- **The head clears the ground and the man.** While a hand holds it, the head's iron comes no lower than 538 mm over the ground (`HIT`, frame 14) and no nearer the middle of his head than 482 mm (`IDLE`, frame 47).

What is weak, or decided here and open in #1901:

- **A pavise and a halberd.** A halberd is a weapon for two hands. Held in one beside a pavise, it can only thrust with its spike, which is what every clip does; nothing chops or hooks.
- **The length.** 2.5 m is the spear's. A halberd of the time is nearer 2.0 to 2.2 m; shorter, the blade of a halberd held in the wall comes beside the pavise's right edge.
- **The export.** Every clip now keys the socket bone a frame. The spearman's export keeps the two socket bones in the game's armature and hangs each piece of gear wholly on its own; that it carries a socket's keys through every clip, as it does through the deaths, is not tried with the halberd.
- Nothing is looked at in Godot: the pictures are Blender's, in the file's own materials.
