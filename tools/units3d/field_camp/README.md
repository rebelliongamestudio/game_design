# Field camp

The game does not wear this camp: its camps are `tools/map3d/soldier_camp/`'s, and no output of this tool is in the repository.

Rebuild in an isolated Blender 5.2 process; no live Blender session or editor is required or touched:

```sh
/Applications/Blender.app/Contents/MacOS/Blender --factory-startup -b -t 2 --python tools/units3d/field_camp/build.py
/Applications/Blender.app/Contents/MacOS/Blender --factory-startup -b -t 2 --python tools/units3d/field_camp/validate.py
```

The builder loads `tools/units3d/helpers/quadkit.py`. See `SPEC.md` for the asset specification. Builds are independent of any map pack.

The build writes `field_camp.glb` and its textures to `assets/3D/buildings/field_camp/`; the packed authoring blend, the audit and round-trip JSON and the renders go to the git-ignored `assets/3D/model_wip/blender_output/buildings/field_camp/`.

Camp has six top-level mesh facilities: `CommandTent`, `TentA`, `TentB`, `SupplyCart`, `Stores`, `Watch`. Each mesh has its own origin at ground contact, geometry minimum Z=0 in Blender (Y=0 after glTF import); facilities overlap intentionally in the resource because the map renderer positions and grounds them individually. `Watch` includes the ordinary pennon and lantern. No royal symbol is in camp. It has no animation and no unified base.

Validation requires all facilities to pass `audit_game`, a budget of 11k triangles and 5 materials, the intended nodes and ground-contact bounds. Open cloth boundaries are allowed notes.
