# The soldiers' camps

The three camps a regiment lives in on the 3D map (`docs/design/ART_DIRECTION.md`, "A camp is a sign") and the two marks over them. `Map3DCamp` draws them.

| Script | Makes |
|---|---|
| `build_camp.py` | one camp as a mesh, for the `SIZE` it is given: `large`, `medium` or `small`. `PLAN` says what stands where in each |
| `export_game.py` | the three `camp_<size>.glb`, with the places of the men and the hearth as empties, and the marks `mark_build.glb` and `mark_strike.glb` |
| `clean_wood.py` | `camp_wood_*.jpg` from Poly Haven's `rough_wood` (CC0), without the scars that repeat on every timber |
| `make_canvas.py` | `camp_canvas_*.jpg`, drawn from nothing |
| `make_earth.py` | `camp_earth.png`, the trodden ground, from the game's own dirt floor; and for the siege works `../siege_ground/siege_earth.png` and `siege_path.png` |

The pictures and the models lie in `assets/3D/buildings/soldier_camp/`. In Blender's Python, `R` being the checkout:

```python
for size in ("large", "medium", "small"):
    exec(compile(open(R + "/tools/map3d/soldier_camp/build_camp.py").read(), "build_camp.py", "exec"), {"ROOT": R, "SIZE": size, "__name__": "camp"})
exec(compile(open(R + "/tools/map3d/soldier_camp/export_game.py").read(), "export_game.py", "exec"), {"ROOT": R, "__name__": "camp"})
```

A new thing in the camp: every point needs its spot in the second UV map, which `add()` writes: its own place on the ground, or, for a thing that must stay level, the one `foot_of` holds while it is built.
