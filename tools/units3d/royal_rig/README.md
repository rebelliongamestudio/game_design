# The king's first rig (superseded)

The game's king is built by `../royal_install/`, which takes nothing from here: the `royal_rig` in its `install.py` is only the name of the armature in the game's file.

What still reads this folder is `../courier_rig/`, which execs these files into one namespace, in this order, before its own (`../courier_rig/README.md`), and so does the old `../cavalry_rig/`:

| File | What the courier takes |
| --- | --- |
| `common.py` | the scene, the mesh's points and parts, and how an object is made active |
| `labels.py` | reading and writing a label on each vertex, and who its neighbours are |
| `weights.py` | the heat solve for one region, distance to a bone, rings of neighbours, writing the groups |
| `validate.py` | the checks of a rig, run by hand after it is weighed |
| `actions.py` | keying a clip from poses: turn, aim, reach with a limb, follow |

They work in the frame of that rig: the figure faces -Y, its left is +X. `armature.py`, `parts.csv`, `parts_sheet.py`, `sheet.py` and `grid_overlay.py` are the king's own and have no other reader.
