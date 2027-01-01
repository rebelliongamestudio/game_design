# The militiaman: the archers' man with sword and shield

`assets/3D/units/militia/`, scene `scenes/models/units/militia.tscn`. He is the militia arm's piece, and the figure a
town's own militia wears (`TownMilitia._FIGURE`). His body is the longbowman's (`../archer_parts/README.md`) without bow,
arrow, quiver and helmet, in a kettle hat; skeleton, sword, shield and all 37 clips are the infantry's (`../infantry_arp/README.md`), but for the
sword arm in eleven clips, which is mended (`clips.py`). 18,389 triangles, 3,330 of them sword and shield; 70 bones; one
mesh, one material.

## The steps

Work files (git-ignored): `assets/3D/model_wip/blender_output/units/militia/`.

| Step | What it does |
| --- | --- |
| `dump.py` | in Blender, on a source .blend: the body, its weights and the skeleton at rest. Once on `archer/arc_longbow.blend`, once on `infantry/infantry_shortsword_shield_passing_06.blend`, both with the body `Infantry_body` |
| `fit.py` | the body moved onto the infantry's skeleton, and what each vertex follows |
| `hood.py` | in Blender: the mail hood's own map in metres, for the scene's tile of rings |
| `hat.py` | the kettle hat out of the old militia's file, and its texels packed into the atlas; `game_files.py` calls it |
| `clips.py` | the sword arm mended in the six strikes and in `DEFEND` with its falls and rises; `game_files.py` calls it |
| `game_files.py` | the `.glb`, the atlas and the masks of the realm's colour and of the mail |
| `measure.py` | the check, clip by clip: what comes through what lies over it, the ground, the soles |

How each is run stands in its head. They use the mail soldier's modules (`../mail_soldier/README.md`), the first man set
on this skeleton. `game_files.py` reads the installed archers, and the infantry's file and atlases as `../infantry_arp/`
exports them, which are kept in the work folder, `gear/`. It expects both atlases to have the body in the lower left and
the gear in the strip at the right, and stops where they do not. `gear/hat/` holds the figure the militia had before, as
`git show 85df77cb6^:assets/3D/units/militia/<file>` gives it: `militia.glb` and its three atlases.

The pivot pair comes with the clips, so `militia_pivot_plan.json` is the infantry's plan. If the infantry's clips change,
replace the file in `gear/`, run `fit.py` and `game_files.py` again and copy the plan.

## What differs from the archer

- The head of each sleeve goes with the coat it is set into, and has the cloth's colour: on the archer a black gap shows
  at the armhole when the arm comes down.
- The upper arm turns about itself close under the armhole. The archer's sleeve does it halfway to the elbow and is
  pinched thin there when the sword goes up.
- Seventeen fastenings each go as one piece with the coat, and both sides of a cuff or a hem follow the same bones.
- The belt's loose end goes with the skirt under it and stands 12 mm off it, or the front of the skirt cuts it in two.
- He wears the kettle hat of the figure before him, which tells him from the archers on the map. It goes with the head
  bone alone. The archer's helmet hid the sides of his head, so `hair` in `game_files.py` paints hair, beard and skin there.
- The hood's mail is drawn ring by ring: the scene's material lays the foot soldiers' tile of rings on it
  (`../infantry_arp/mail_maps.py`), as on the mail soldier, at the same size and with his steel under it. On the archers'
  atlas the hood is 130 texels wide and its painted rings are a blur.
- What the hood covers of coat and sleeves is left out, for a turned shoulder brought it through the mail. The hood's
  collar goes with the head, and the throat is skin.
- The coat's armholes are closed with a round shoulder of cloth, or a lifted arm grows out of a hole. It has the
  quilting of the coat's back. The quilting is deeper. `tunic_luminance` is the
  median of the cloth that is seen: with the atlas's black parts counted in, the realm's colour came out too light.
- The hood goes with what it lies on, and the coat below the belt with the leg under it. In the deepest squat
  (`SLASH_3`) a thigh still comes 15 mm through it.
- The boot is as long as the infantry's, bends where that one does and is rounded at the heel, since the clips set the
  infantry's boot on the ground. A heel goes 5 mm under it at a footfall of `MARCH`.

## What differs from the infantry's clips

A cloth sleeve and a bare wrist show what a mail sleeve hides. The infantry's strikes bend the wrist by up to 77 degrees
and its `DEFEND` turns the forearm by 167 from neutral (the thumb up), which wrings the sleeve to a thin neck. `clips.py`
keeps the wrist within 33 degrees and the forearm within 65; shoulder and elbow take over the rest, and the sword's point
is at most 3 cm off at the blow, so `army_art.csv` has the militia's own `reach`. In `DEFEND` he holds the sword upright
beside the shield.
