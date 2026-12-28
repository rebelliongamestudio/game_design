# The Tripo knight (superseded)

The game's cavalry is built by `../cavalry_arp/`. This folder built the mesh of the one before it from a Tripo model.

**What still reads it**: `../cavalry_rig/common.py` reads `tripo_parts.csv`, the table of the model's parts (its role, its group, how it is weighted), and only to rig that same old knight again. The scripts (`tripo.py`, `animate.py`, `gen_refs.py`) have no reader. `export()` writes to `assets/3D/units`, over the game's cavalry: do not run it there.
