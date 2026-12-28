# The old knight's rig (superseded)

The game's cavalry is built by `../cavalry_arp/`, which takes nothing from here: the `cavalry_rig` in its `game_export.py` is only the name of the armature in the game's file.

| File | Still read by |
| --- | --- |
| `weights.py` | `../courier_rig/`: `solve_welded` and `weld_reps`, which weigh a horse made of separate shells as one surface, so that a knee split between two parts bends as one. It is exec'd after `../royal_rig/`'s `common`, `labels` and `weights` (`../courier_rig/README.md`) |
| `march_transplant.py` | its own test, `test_march_transplant.py`, which CI runs |
| `common.py`, `armature.py`, `actions.py`, `pivot.py`, `march_reauthor.py`, `install.py` | nothing. `install.py` writes over the game's cavalry: do not run it |
