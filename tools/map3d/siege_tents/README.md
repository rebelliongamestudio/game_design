# The besiegers' tents

The tents behind the regiments before a besieged town on the 3D map (`docs/design/ART_DIRECTION.md`, "The army before a besieged town"). `Map3DSiegeTents` sets them.

`build_tents.py` builds the three, a long ridge tent, a short one and a round one, with the functions of `../soldier_camp/build_camp.py`, and writes them to `assets/3D/buildings/siege_tents/`. They wear the camps' materials and have no pictures of their own. In Blender's Python, `R` being the checkout:

```python
exec(compile(open(R + "/tools/map3d/siege_tents/build_tents.py").read(), "build_tents.py", "exec"), {"ROOT": R, "__name__": "tents"})
```
