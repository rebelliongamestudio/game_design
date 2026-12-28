# The halberdier

The spearman with a halberd in place of his spear (#1901): the same man, the same pavise, the same rig, grips and 22 clips (`tools/units3d/spearman/README.md`). Two things are the halberdier's own: the mesh on `Weapon`, and one bone's keys in each clip, which turn the blade.

| Part | Made by | State |
| --- | --- | --- |
| the halberd, 272 triangles | `gear.py`, `head_maps.py` | built, its head baked |
| the blade's turn through the 22 clips | `clips.py` | keyed and measured on a copy of the spearman's clips' source |
| the man, the pavise, the rig, the clips | the spearman's tools | the spearman's, unchanged |

With the man (18,518) and the pavise (1,148) that is 19,938 triangles, inside the foot soldier's 15,000 to 20,000. He is installed as the figure of the `halberdier` arm, whose numbers are in `data/army/`.

Every step runs in the open Blender, a step a call; each file's header says how. Nothing is generated.

## The halberd

In the open Blender, on the spearman's gear file (`tools/units3d/spearman/README.md`, "The gear"), run `gear.py`, call `build()`, then `bake(<a folder for its maps>, <the folder of the spearman's gear maps>)`. `build()` makes `halberd`, the mesh the game shows, and `halberd_high`, its head in fine detail, and replaces only those two; `bake()` writes `halberd_{base,normal,orm}.png` and gives `halberd` its material. Every build lays the same map, but a mesh and its maps belong to one build: after a change to the shape, bake again and `arm()` again.

- **What is the spear's.** The ash shaft, its iron shoe and the hand's place 0.83 m from the butt. The shaft and the shoe are one function of the spearman's `gear.py`, `pole(m, top)`, which both polearms call, so a hand that holds the spear holds the halberd and no grip is solved again.
- **Its length is a halberd's, 2.2 m**, 0.3 m under the spear's. All of it is taken above the hand.
- **The head**, 0.59 m of iron: a socket with two collars, a leaf-shaped spike of 0.32 m, an axe blade that stands 0.21 m off the shaft to +X with drawn-in sides, a curved edge and a ground bevel, a straight fluke that reaches 0.2 m to -X, and two langets of 0.34 m down the shaft, one on each flat of the blade, three rivets each.
- **One description, two heads.** `head(m)` samples each curve in a few steps for the game's mesh; `head(m, fine=True)` in many, with the socket's corners cut, the collars, the rivets' heads, and every edge but a knife's rounded by 0.9 mm (11,732 triangles). The low head spends its triangles on the outline, which no map can round.
- **The bake** (`head_maps.py`). The fine head wears forged iron made of noise, no picture: dark scale, hammered, pitted, a little rust, the blade's bevel ground bright. Cycles draws it onto the low head at twice the map's size and it is brought down, so that a slanted edge has no steps. Where the baked normals turn outward there is an edge, a rivet or a collar, and the iron is rubbed bright there. The map is 1024, 1,440 pixels a metre on the head; its lowest rows are the spearman's own, where `pole()` finds the wood and the shoe's iron.
- **An edge is sharp where two pieces of the map meet**, and nowhere else on the head: a baked normal map needs both to agree.

## The blade's turn

A spear is round. The spearman's clips let the fist sit at any turn about the shaft, and the spear turns with the fist, since no eye can tell where a leaf's flat looks. With the same keys a blade on one side shows that turn: it stands up to 106 degrees from where a halberd is carried, and moves by up to 83 degrees inside one clip (`CHEER`).

`clips.py` therefore turns the halberd about its own shaft inside the fist, a key a frame on the socket bone `cc_weapon.r`. The shaft stays where it was. The body, the arms, the fingers and the pavise are the spearman's, key for key: the arms and wrists are not judged again here.

1. Copy the spearman's clips' source to a new stage file; `exec()` `clips.py` with `__file__` set to its path.
2. `arm(<the gear's .blend>)` puts the mesh `halberd`, with its own material, on `Weapon`. The object, its socket and its seat stay.
3. `face(name)` for each name of `CLIPS`.
4. The spearman's own `gates(names)`, and `head(names)` for what a spear never had to pass.

Where the blade goes is one value, `CARRY`: forward and down. So the blade looks forward on an upright shaft, down on a levelled one, and between them the nearest the shaft allows. A halberd that is let go in a death keeps the turn it left the hand with, comes round to the nearer flat by the frame it comes to rest, and lies on the ground on its flat.

What is measured, on all 22 clips:

- **The spearman's gates pass.** No frame has the halberd in the body or in the pavise. Soles, slide and the largest turn of a bone in one frame are the spearman's to the digit, since no key of the body changed: 10,340 curves compared with the spearman's source differ by 0.
- **The blade does not snap.** Its direction turns at most 9.1 degrees in one frame (the two deaths, on the way down), 8.7 in `CHEER`, 6.1 in `KNEEL`, under 4 elsewhere. In a loop the socket's last key is its first.
- **The rule always has a say.** `free` is how much of `CARRY` stands off the shaft; at 0 the shaft points along it and the turn would be arbitrary. Its least is 0.41 (`ROAD`).
- **The head clears the ground and the man.** While a hand holds it, the head's iron comes no lower than 534 mm over the ground (`HIT`, frame 14) and no nearer the middle of his head than 395 mm (`IDLE`, frame 8).
- **It clears the pavise and the body.** Over points 12 mm apart on the head and the langets, the nearest the head comes to the pavise is 39 mm (`TURTLE`), then 43 (`CROUCH_OUT`); in the wall 115, and 89 under a blow. The nearest it comes to the body is 168 mm (`IDLE`). The blade stands in front of the pavise in the wall, not at its edge.

What is weak:

- **A pavise and a halberd.** A halberd is a weapon for two hands. Held in one beside a pavise, it can only thrust with its spike, which is what every clip does; nothing chops or hooks.
- **Standing, his fist is on the langets.** In `IDLE` the shaft is held at chest height, 0.6 m over the spear's grip, and the langets of the shorter halberd reach down through the fist. The fingers close over the iron, which stands 1.7 mm proud of the shaft; `gates()` leaves the holding hand out, so this is seen, not measured there.
- **Standing, the blade is beside his helmet.** At the size a piece has in a battle, dark iron against a dark helmet hides the head, and the standing halberdier reads much like the spearman; on the march and levelled the head stands clear.

## The game file

`game_export.py` is the spearman's export (`tools/units3d/spearman/README.md`, "The game file") run with the halberdier's name and weapon, so the clips and their names in the game, the walks' contact lock, the pavise's cut face and the realm's colour are his. Its header has the command. It writes one skinned mesh `halberdier` of 19,992 triangles, 70 bones, 22 clips, one 2048 atlas in three maps and the realm's mask.

- **The atlas.** The body, the pavise and the row of small parts lie where the spearman's do, and the halberd's shaft and shoe read that row. The head's own map is laid at three quarters of its size, 1,080 pixels a metre, in two pieces side by side in the room between that row and the body (`_head_tiles()`).
- **The rest box** is 2.199 m high, the halberd's point (the spearman's is 2.499): `army_art.csv` sizes a piece by it, so his `size` is the infantry's 0.62 times 2.199 / 1.6357, which is 0.834.
- **Checked with the spearman's `check_glb.py`**: `problems` is empty. `MARCH` slides 3 mm over a stance and `WALK` 5, as the spearman's do. The halberd's vertices in the file, in every third key of every clip, lie where the source has them, within 5 mm; `KNEEL` 18, by which the export sets that clip on the ground. So the blade's turn, keyed on the socket bone, is carried through every clip.

Installed as the spearman is (`tools/units3d/spearman/README.md`, "The game file"), with these differences:

- **The realm's mask** the export writes is the spearman's, byte for byte, so it is not shipped twice: `unit_realm_tint_halberdier.tres` lays his own atlas under the spearman's mask.
- **The pivot pair** is solved on his own file with the spearman's values (`pivot_mapping.py --arm halberdier`): the body and `MARCH` are the same, the socket's keys are not. Plan `halberdier_pivot_plan.json`, fixture `tests/fixtures/halberdier_pivot_mapping.json`. An export writes the file without the pair.
- **His `army_art.csv` row** is the spearman's but for `size` and `reach`.
- **His clips are played as the spearman's**, by rows of his own in `map3d_animation.csv`: levelled in a fight, where he guards with `STANDBY` and steps with `WALK`; upright on the road, with `MARCH`.
- **Borrowed from the infantry**, as the spearman's are: the card's painting, the war room's piece, the icon and the map's glyph.
