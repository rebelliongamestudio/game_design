# Field camp delivery checks

Final isolated Blender 5.2 build and round-trip validator passed on 2026-10-17. Python syntax compilation passed. No live editor or game code touched.

Camp: 5,472 triangles, five materials, all six facility audits pass. Each facility minimum local Blender Z is exactly zero; runtime positions them separately. No camp animation or royal marker.

Dimensions including ropes/protrusions (Blender XYZ, metres):
- CommandTent: 5.584 × 6.618 × 3.125
- TentA: 3.984 × 3.298 × 1.925
- TentB: 3.984 × 3.298 × 1.925
- SupplyCart: 2.000 × 3.683 × 1.460
- Stores: 2.130 × 1.780 × 1.230
- Watch: 2.200 × 0.335 × 3.000

Validation/source evidence (git-ignored; rebuild recreates):
- assets/3D/model_wip/blender_output/buildings/field_camp/field_camp.blend
- assets/3D/model_wip/blender_output/buildings/field_camp/overview.png and overview_side.png
- assets/3D/model_wip/blender_output/buildings/field_camp/build_report.json and roundtrip.json

Limits: Ground contact on slopes/water, Godot imports and an independent visual critic remain the root integrator’s real-window checks. No game suite or commit performed.

## Integration scope (2026-10-18)

These assets were designated placeholders and further review of generated art was explicitly waived; replacement Tripo assets are planned. Godot import/loop assertions and camp phase/grounding/selection logic are integration checks. No final visual or production-art acceptance is claimed.
