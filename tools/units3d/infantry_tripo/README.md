# The Tripo man-at-arms (superseded)

The game's infantry is built by `../infantry_arp/`. This folder built the one before it, from a Tripo model, on the skeleton and the walk of `../infantry_blueprint/`.

**Nothing reads this folder.** The infantry row of `data/screens/map3d/unit_models.csv` names `tripo.py` as the script that built that figure; the table is read by `../legacy/unit_common.py` alone, for its numbers. `tripo.py` and `guard.py` can go, together with `../infantry_blueprint/`, whose only reader they are.
