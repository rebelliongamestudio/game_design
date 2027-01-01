# The scale soldier (鳞甲步兵): from the import to his clips

Issue #2468. A new man on the heavy infantry's skeleton, with the heavy infantry's short sword, round shield and 37 clips,
some of them mended for him. He is not in the game: no folder under `assets/3D/units/`, no scene, no row in `army_art.csv`.

Work files (git-ignored): `assets/3D/model_wip/blender_output/units/scale_soldier/`, of which
`scale_soldier_00_import.blend` is the import as it came, 53 parts in a T-pose, and `game/scale_soldier.glb` is the result.

## The steps

`build.py` to `bake.py`, `join.py` and `scene.py` are run in the Blender that holds the work file, the rest outside it. How
each is run stands in its head. They use the mail soldier's modules (`../mail_soldier/README.md`).

| Step | What it does |
| --- | --- |
| `build.py` | the game mesh, part by part: grids for what bends, the rest reduced to a budget a part and held to the decimation kit's audit |
| `unwrap.py`, `bake.py`, `maps.py` | the atlas; colour, relief and shadow from the import; metal and roughness by what a part is made of, and the mask of the cloth a realm may dye |
| `join.py` | one mesh, one material |
| `scene.py`, `rig.py` | he is set on the heavy infantry's skeleton (`gear/heavy_infantry.glb`, the game's file), and what each vertex follows |
| `export.py` | the `.glb`: the heavy infantry's own file with his body in it, without weapon and shield |
| `clips.py` | the clips that do not suit him, mended: once on each file `export.py` writes |
| `skirt.py`, `drape.py` | the bones of his skirt, and their motion: coat and tunic fall as cloth in every clip |
| `measure.py`, `angles.py` | the checks: layers, ground and soles clip by clip; wrist, forearm and elbow of both arms |

`../mail_soldier/gear.py` checks sword and shield against him (the third argument lends him the heavy infantry's), and
`../mail_soldier/side_by_side.gd` films him beside the heavy infantryman and takes close pictures of body and hands.

## What differs from the import

- The straps on the inner side of each greave are left out, and the outer buckles are on both legs. Behind each knee there
  is one strap.
- The tunic under the coat is drawn in by 16 mm, or a raised thigh brings it through the scales.
- The hands are 0.88 of their size, or the clips' fists close beside the grip.
- The import's metal and roughness are not used: it calls cloth half metal. Under each armhole it has a stray bar and blurred
  scales; the two rows below are laid over them (`PIT` in `maps.py`). The soles are dark leather; the import's are steel.

## What differs from the heavy infantry's clips

`clips.py` says how each is done; the settings stand at its head.

- The wrist stays within 37 degrees in every clip (it was up to 81 on the sword's side, 111 on the shield's).
- `DEFEND`, its falls and its rises have the militia's guard: the elbow down and the sword upright beside the shield.
- In the clips of `CLEAR` an arm is turned by 8 to 17 degrees at the shoulder, so that the shield's rim clears the raised
  visor and the sword the thigh. So `MARCH` and both pivots have the shield further out.
- He stands on the ground: in the strikes and deaths the heavy infantryman hangs up to 9 cm over it, and 17 in `DEATH_2`.
  Falls and rises keep their height. The dead are tipped by 5 to 12 degrees as they fall, and lie on the ground.
- In all clips: a limb's turn about itself is shared between two bones (the short sleeve was wrung in `CHEER`, and the
  hose came through the greave in `BLOCK`); the right thumb lies over the grip; the shield is 24 mm nearer the hand, its
  handle in the fist, and leans by 7 degrees.

## The skirt

Coat and tunic below the belt hang on 24 bones of their own under the pelvis, twelve round the hips in two rows, beside the
heavy infantry's seventy, whose names, parents and sockets stay. `drape.py` lets a net of points fall as cloth over his hips,
his legs and the ground, clip by clip, and fits the bones to it. Nothing is reckoned while the game runs.

- Behind, the skirt hangs free from the hips. In front its two flaps keep within 8 cm of where the thighs would take them
  (`LEASH`), or a quick lunge turns them inside out.
- It widens over spread thighs (`SOFT`), and from belt to edge it is stiff as scales on leather are (`STIFF`): it stands off the
  thighs as a cone and turns at the belt as on a hinge.
- A clip that starts or ends in `STANDBY`, `DEFEND` or `BRACE` has that stance's skirt there, and what goes round closes.
- After a change to the body, the clips or the weights, run `drape.py` again, last.

## What the checks read

Sword and shield do not touch him in `MARCH`, the pivots, `STANDBY`, `DEFEND` and `BRACE`. For single frames they still do in
quick blows (`SLASH`: the sword grazes the helmet once, the shield the skirt; the shield's rim the visor in `ATTACK_VAR1` and
`ATTACK_2`), and in
`DEATH_2` the shield lies against his arm, as it does on the heavy infantryman. His soles slide 0 to 3 mm. In the deepest
squats and the rises (`SLASH_3`, `BLOCK_3`, `BLOCK_4`) the layers of the front come through each other by up to 58 mm where the
skirt is slit: a flap shows its lining or the thigh a patch through the tunic, mostly behind the shield. In the rises
something of him goes 33 to 51 mm under the ground for a moment.

## Size

16,534 triangles; 19.8 thousand with the heavy infantry's sword and shield. One mesh, one material, 94 joints, an atlas of
4096 to work with and 2048 in the file.
