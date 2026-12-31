# The mouth of the besiegers' mine

The way into the mine a besieger digs under a town's wall, on the 3D map (`docs/design/ART_DIRECTION.md`, "The mouth of the mine"). `Map3DSiegeEngines` sets it among the engines.

`build_mine.py` builds it with the functions of `../soldier_camp/build_camp.py` and `../siege_ladders/build_ladders.py` and writes it to `assets/3D/buildings/siege_mine/`. It wears the camps' wood and the terrain's cut earth, and has no pictures of its own. Without a window, `R` being the checkout:

```bash
Blender -b --factory-startup --python-expr "exec(compile(open('$R/tools/map3d/siege_mine/build_mine.py').read(), 'build_mine.py', 'exec'), {'ROOT': '$R', '__name__': 'mine'})"
```
