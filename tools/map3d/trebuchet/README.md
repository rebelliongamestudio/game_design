# The besiegers' trebuchet

The engine that stands before a besieged town on the 3D map (`docs/design/ART_DIRECTION.md`, "A siege engine is drawn when it is built"). `Map3DSiegeEngine` draws it.

| Script | Makes |
|---|---|
| `build_trebuchet.py` | the engine as one mesh, drawn and ready. It builds with the helpers of `../soldier_camp/build_camp.py`, wears the camps' wood and is of their measure |
| `make_trim.py` | `siege_trim_*.jpg`: stone and iron, wicker, laid rope, computed from nothing |
| `export_game.py` | `trebuchet.glb`, its middle at the origin |

The pictures and the model lie in `assets/3D/buildings/trebuchet/`. In Blender's Python, `R` being the checkout:

```python
for name in ("build_trebuchet.py", "export_game.py"):
    exec(compile(open(R + "/tools/map3d/trebuchet/" + name).read(), name, "exec"), {"ROOT": R, "__name__": "trebuchet"})
```

The end that throws is the long one, 7.9 m from the axle; the box of earth, the weight, hangs from the short one, 1.9 m from it.
