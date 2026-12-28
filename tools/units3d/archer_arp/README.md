# What the units' imports share

The archers themselves are built by `../archer_parts/`. Three files of the older figure's folder are used by other arms and stay here:

- `pivot_import.gd`: the post-import script that the `.glb.import` of a unit with a PIVOT pair names. It keys the pair again exactly, because Godot's own import does not keep it so.
- `clip_import.gd`: does the same, then takes out of the clips every channel that stands at its bone's rest in all of them. The units exported with a key on every bone name it (`grep -l clip_import assets/3D/units/*/*.import`).
- `march_transplant.py`, with its test: puts the MARCH of one file into another without touching the rest. The exports of the cavalry and the commander load it, and so do the king's `march_transplant.py` and `death_transplant.py`.
