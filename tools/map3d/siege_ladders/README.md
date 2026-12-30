# The besiegers' ladders

The scaling ladders of a siege on the 3D map (`docs/design/ART_DIRECTION.md`, "The besiegers' ladders"). `Map3DSiegeEngines` sets the trestle beside the regiments, `Map3DWallLadders` the ladders at the wall.

`build_ladders.py` builds the three models with the functions of `../soldier_camp/build_camp.py` and writes them to `assets/3D/buildings/siege_ladders/`. They wear the camps' wood and have no pictures of their own. Without a window, `R` being the checkout:

```bash
Blender -b --factory-startup --python-expr "exec(compile(open('$R/tools/map3d/siege_ladders/build_ladders.py').read(), 'build_ladders.py', 'exec'), {'ROOT': '$R', '__name__': 'ladders'})"
```
