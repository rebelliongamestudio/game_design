# The militiaman: the archers' man with sword and shield

`assets/3D/units/militia/`, scene `scenes/models/units/militia.tscn`. He is the militia arm's piece, and the figure a
town's own militia wears (`TownMilitia._FIGURE`). His body is the longbowman's (`../archer_parts/README.md`) without bow,
arrow and quiver; skeleton, sword, shield and all 37 clips are the infantry's (`../infantry_arp/README.md`), the clips bit
for bit. 18,068 triangles, 3,299 of them sword and shield; 70 bones; one mesh, one material.

## The steps

Work files (git-ignored): `assets/3D/model_wip/blender_output/units/militia/`.

| Step | What it does |
| --- | --- |
| `dump.py` | in Blender, on a source .blend: the body, its weights and the skeleton at rest. Once on `archer/arc_longbow.blend`, once on `infantry/infantry_shortsword_shield_passing_06.blend`, both with the body `Infantry_body` |
| `fit.py` | the body moved onto the infantry's skeleton, and what each vertex follows |
| `game_files.py` | the `.glb`, the atlas and the mask of the realm's colour |
| `measure.py` | the check, clip by clip: what comes through what lies over it, the ground, the soles |

How each is run stands in its head. They use the mail soldier's modules (`../mail_soldier/README.md`), the first man set
on this skeleton. `game_files.py` reads the installed infantry and archers and expects both atlases to have the body in
the lower left and the gear in the strip at the right; it stops where they do not.

The pivot pair comes with the clips, so `militia_pivot_plan.json` is the infantry's plan. If the infantry's clips change,
run `game_files.py` again and copy the plan.

## What differs from the archer

- The head of each sleeve goes with the coat it is set into, and has the cloth's colour: on the archer a black gap shows
  at the armhole when the arm comes down.
- The upper arm turns about itself close under the armhole. The archer's sleeve does it halfway to the elbow and is
  pinched thin there when the sword goes up.
- The hood goes with what it lies on, and the coat below the belt with the leg under it. In the deepest squat
  (`SLASH_3`) a thigh still comes 15 mm through it.
- The boot is as long as the infantry's, bends where that one does and is rounded at the heel, since the clips set the
  infantry's boot on the ground. A heel goes 5 mm under it at a footfall of `MARCH`.
