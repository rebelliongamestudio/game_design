# The armoured cavalryman

The royal household's figure (`royal` in `assets/3D/units/army_models.tres`): the Gothic infantryman's body, closed helm and plate, on the
cavalry's horse, with a kite shield and the cavalry's lance. Files: `assets/3D/units/armoured_cavalry/`.

`game_export.py` runs in Blender on his source, `assets/3D/model_wip/blender_output/units/armoured_cavalry/armoured_cavalry_03_gothic_body.blend` (local):

```
blender -b -y armoured_cavalry_03_gothic_body.blend --python tools/units3d/armoured_cavalry/game_export.py -- <repository> <report.json>
```

It loads `../cavalry_arp/game_export.py`, which does the skeleton, the clips, the locked canter and the installing; its own part is the
mesh and the atlas: 4096 x 2048, the knight on the left half, then the horse, the lance, the kite and the riding skirt. After it:

1. `python3 tools/units3d/helpers/cloth_mask.py` paints the realm tint's mask.
2. Godot's import. `armoured_cavalry.glb.import` holds the cavalry's settings (240 keys a second, the loops).
3. `tests/map3d/duel/test_duel_reach.gd` measures the reach of his blows against `army_art.csv`.

The clips have the cavalry's names, lengths and contacts. The pivot plan is the cavalry's, for it is the same horse and canter.
