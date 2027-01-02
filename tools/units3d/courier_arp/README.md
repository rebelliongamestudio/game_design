# The courier on the light horse

The herald of `tools/units3d/courier/` on the spy's horse, its Auto-Rig Pro skeleton and its clips (issue #2505). A trial: the
game still draws the model of `tools/units3d/courier_rig/`.

```
Blender -b -y assets/3D/model_wip/blender_output/units/spy/spy_rig_05_ride.blend \
  --python tools/units3d/courier_arp/build.py -- OUT.blend
```

| File | What it does |
| --- | --- |
| `build.py` | takes the man, his staff and his case off the old model, seats him on the light horse, and makes his `GALLOP` (13 frames) and `IDLE` (160) on the horse's own clips; his springs are `courier_rig/actions.py`'s, driven by this horse's footfalls |
| `coat.py` | repaints a copy of the horse's texture: white dapple, blue saddle cloth with a gold edge |

The horse is on the shared skeleton; the man keeps the bones of his own old rig. The source files are read only.
