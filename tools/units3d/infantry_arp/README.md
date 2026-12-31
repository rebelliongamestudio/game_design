# Infantry: ARP short-sword + round-shield soldier (installed 2026-11-16)

The game's infantry: `assets/3D/units/infantry/infantry.glb`, drawn by
`scenes/models/units/infantry.tscn`. It replaced the ARP knight (`tools/units3d/soldier_arp/`, spec
2026-10-19-infantry-arp-knight-design (in git history)). Spec of this one:
2026-11-16-infantry-arp-shortsword-design (in git history).

## Source (git-ignored)

`assets/3D/model_wip/blender_output/infantry/infantry_shortsword_shield.blend`: the Tripo
`infantry-no-rigging.glb` soldier rigged with Auto-Rig Pro (rig `rig`, mesh `Infantry_body`), the
short sword `Weapon` and round shield `Shield` bone-parented to the `cc_weapon.r / .l` sockets, the
Mixamo clips retargeted and hand-tuned there (stance widening, fist grip, carry offsets,
per-frame gear clearance, sole grounding, authored DEFEND loop, STANDBY = the pack's quiet idle). Body maps:
`textures/body_{base,mr,normal}.png` (4096, re-authored metal / leather / cloth classes), gear maps
`textures/ShortSword_*`, `RoundShield_*`. Every authoring step, script and gate number is in that
folder's `README.md` and `scripts/`; they stay beside their .blend files (git-ignored together).

Traps (from the authoring): ARP Smart scales the rig object; never `animation_data_clear()` an ARP
rig (it deletes the IK/FK drivers); never key `c_spine_03.x` (no retargeted clip keys it, so a key
leaks into every clip); a static base needs a key on every frame.

## Install

```
/Applications/Blender.app/Contents/MacOS/Blender -b -y SOURCE.blend \
  --python tools/units3d/infantry_arp/game_export.py -- ROOT [OUT.json]
```

`game_export.py` (nothing saved in the .blend) writes `infantry.glb` and the three
`infantry_infantry_atlas{,_mr,_n}.jpg` into `ROOT/assets/3D/units/infantry/`:

- armature `inf_rig` (68 deform bones + the two sockets, `head.x` renamed `head`), one skinned
  mesh `infantry` (body + gear merged, the gear rigid on its socket), ONE material on a 2048 atlas
  (body lower-left 3/4, sword and shield in the right strip; metallic x `GAME_METAL` 0.45, shield
  wood toned by `shield_tone`, below);
- rest = GARRISON frame 1 (the guard stance; the map sizes a piece from its rest mesh);
- clips WALK→MARCH, IDLE→GARRISON, STANDBY, DEFEND (loops closed by spreading the first/last
  residual over their last 6 frames — lerping those frames toward frame 1 dragged MARCH's planted
  right foot 88 mm), every clip keyed from frame 0 (keyed from 1, Godot held the first pose for a
  frame and each loop stalled), and WALK's ground contacts re-authored (`LOCK`, 2026-11-16,
  below),
  ATTACK, SLASH, ATTACK_VAR1, ATTACK_2, SLASH_2, SLASH_3; ATTACK_VAR1's and ATTACK_2's lunges
  taken out (in place); then the front-rank duel's clips,
  appended after the first ten: BLOCK, BLOCK_2, BLOCK_3, BLOCK_4 (stood on the guard's
  footprints in the source), HIT and HIT_2 (authored, not captured; both in
  `tools/units3d/soldier_arp/README.md`, "Hit reactions" and "Blocks"), HIT_3, DEATH,
  DEATH_2 (their fall kept: 1.13 / 0.92 m back). Their `contact` shares in `army_art.csv` are
  measured off these source clips. The other batch-2 clips (TURN_*, RUN*, ADVANCE*,
  GARRISON_2, DEFEND_2/3) are not shipped until their runtime hooks exist; helper actions
  (`*_retarget`, `*_raw`, `WALK_base`, `STANDBY_src`, `STANDBY_authored`, `ATTACK_swordcut`) never are;
- the .blend's WALK is a copy of the pack's combat walk `ADVANCE` (Pro Sword and Shield Pack
  "sword and shield walk", 34 frames, made in place in batch 2): the sword carried up on the right
  shoulder, the shield before the left side, short guarded steps. 2026-11-18, after seeing it
  beside Standard Walk and "walk (2)"; the Standard Walk (with its sword arm swung out at the
  shoulder, below) is kept as `WALK_standard`, never shipped;
- the .blend's STANDBY is a copy of the pack's quiet guard idle `GARRISON_2` (Pro Sword and Shield
  Pack "idle (4)", 76 frames, retargeted and gripped like the batch-2 clips; the earlier authored
  rest is kept beside it as `STANDBY_authored`; `holds.py standby` would rebuild that one, so never
  rerun it onto STANDBY): shield up before the chest, sword low,
  feet planted, a small breathing sway. 2026-11-17: the authored rest (a neutral stand,
  GARRISON's shield arm grafted on, the wrist tilting the shield up and the chest swaying ±10°)
  read wholly unnatural; take the pack's own. The pack's other idles: `idle` is GARRISON,
  `idle (2)` / `idle (3)` are long flourishes that read as attacks, `block idle` / `crouch block
  idle` are DEFEND_2 / DEFEND_3;
- it returns the MARCH measure for `army_art.csv`: `stride_m` 1.4838 (the locked sole speed x 33
  intervals), `steps` 0.2121;0.9091 (the authored stances' starts), and the rest height 1.636 m,
  8,604 tris.

MARCH contact lock (`LOCK`, `_lock_feet`): in a retargeted in-place walk a planted sole does not
travel back at one speed (the Standard Walk's right toe slid 48 mm through its push-off; the
contact bound is 23.2 mm). A foot is planted while its lowest point is within 4 mm of its
lowest in the clip AND its deepest sole points travel back at least half the walk's median planted
speed; then those points are made to travel straight back at that speed (0.0450 m a frame on the
pack walk), the foot moved by the accumulated difference (orientation kept), thigh and shin
following by two-bone IK in their own bend plane; the offset eases to zero through the swing
(largest 36 / 41 mm, left / right). A pinned point past the leg's reach is pulled back to it with
the knee bent at least `min_knee_deg` 2°: clamping the knee straight left the foot off the shin
and the leg on its singular pose, where the pivot helper's native endpoint check fails on float
rounding. The pack walk is a guarded shuffle: its soles rock 5-8 mm off the ground mid-stance and
the right boot taps down mid-swing, so a height test cut its stances into pieces and counted the
tap as planted (289 mm slide). Its stances are therefore authored (`stance`: left
0.20-0.86, right 0.90-0.35 of the loop), each planted sole is also set on the ground (z = 0), and
the whole swing but its last `land_frames` 2 is lifted until it clears `clear_m` 12 mm (eased
over 3 frames; largest 16 mm). The stride is then exactly the locked speed over the loop, which
the export reports (the ankle-based measure gave 1.40, 6 % under it).

Polish (`POLISH`, 2026-11-17, the first install's critic notes; each knob bracketed in
real-window and map shots, two critic rounds; overridable with the `INFANTRY_POLISH` environment
variable as JSON):

- shield wood: planks and rim drawn to `shield_contrast` 0.55 of their spread about the mean
  colour (a light ochre plank stood out), then
  `shield_tone` (1.25, 0.95) (saturation, value shares): the knight's (0.55, 0.8) left the raised
  shields near-black discs on the map, (0.9, 1.2) chalky discs brighter than the banner;
- shield hand: in every clip the thumb chain turns about its base until its tip rests at
  `thumb_tip` in the hand's frame (over the curled index), up to 38°: the retargeted grip laid
  the thumb along the handle (the guard's own grip too, so copying its fist changed nothing);
- MARCH blade: the pack walk carries the sword on the shoulder, 0.55 m from the leg axes at its
  closest (`march.blade_leg_gap`, reported by the export). On the Standard Walk the hanging blade
  passed the knee; `WALK_standard` keeps that walk with its FK sword arm `c_arm_fk.r` swung out at
  the shoulder (blade at least 30° out of the mid-plane; an earlier export-time fix turned the
  wrist alone, a kinked wrist, 2026-11-17). Backup of the source before these edits:
  `infantry_shortsword_shield_before_2026-11-17.blend` beside it;
- body value `body_lift` / `body_sat`: the colour of the authored classes multiplied
  (green leather x1.4 and its saturation x1.35, plate x1.15): on dark grass the dark tunic sank into
  the ground;
- mail: plain under the tile of rings the scene's material lays ("The rings of the mail", below);

- plate pieces (2026-11-26: the kettle hat's brim read as camouflage, and the helmet as painted
  cloth): the helmet, pauldrons and knee cops are classed plate by GEOMETRY, not colour
  (`scripts/uvmask_plate.py` beside the source, from `scripts/dump_mesh.py`'s mesh: the helmet is
  grown from the dome over joined faces that are not skin, hair or mail), their off-colour texels
  take the piece's mean plate colour with the old relief flattened, and plate is drawn 0.7 of the
  way to bare steel, value x0.80 (x1.05 clipped the knee cops on the map), roughness 0.40 (`PLATE_STEEL` / `PLATE_VALUE` / `PLATE_ROUGH` in
  `scripts/matmaps.py`; the olive paint and bare cold steel were the other two shown). Grey smooth
  texels anywhere else are mail, never plate. Each piece is one sheet of steel: it keeps only its fine
  detail (rivets, scratches) on its mean colour, since Tripo shaded every UV island on its own and
  left darker rectangles on the dome. The HELMET is plainer still: no UV-space mottle or scuff noise
  (it breaks at every island seam and reads as square patches on the helmet's large texels), a flat
  normal map, faint detail on the dome and none on the brim (the source paints a wavy rolled seam
  round the dome's foot).
  The brim's warped look had three causes, all fixed by `scripts/brim_normals.py` beside the source
  (run on both variant files; it always starts from `*_before_2026-11-26.blend`): the brim is two
  sheets hung from the dome's foot and the rim, and the top sheet sagged below the underside's
  straight span, so on this double-sided material the underside cut up through it all round the
  foot (a ragged band); the top sheet's own vertices are lifted until it lies just over the
  underside (three vertices under the front of the brim that are no part of its skin are left).
  The helmet's custom split normals, kept from the high mesh, pleated the decimated fan: every
  helmet loop takes the area-weighted mean of the helmet faces round its vertex that face within
  ~78 degrees of its own, so dome and brim top are one smooth skin and the rim stays a hard edge
  between top and underside (their plain mean pointed sideways and drew a pale band round the rim).
  The brim's faces are chosen by tilt (`uvmask_plate.py`), not by reach, so the set ends on one ring.
  This changes the helmet's POSITION and NORMAL and the export's vertex count; the pivot pair is
  re-baked from the committed solve (the pivot samples are joint tracks, not vertices).
  The tunic mask lost the brim's green patches with it.

A texture-only re-author needs no new pivot solve: export to a scratch ROOT, copy its three atlas
files and the tunic mask in, and `pivot.bake(ROOT's <ARM>.glb, the fixture's canonical-samples.json,
assets/3D/units/<ARM>/<ARM>.glb, 4.0)` re-appends the committed pair (every buffer view but the three
images comes out as it was). `pivot_mapping.py unpack` takes the samples out of the fixture.

The new clips' loop modes are the `.glb.import` settings (STANDBY / DEFEND loop). Then the pivot
pair is regenerated (below) and appended to the GLB.

## The rings of the mail

The body's map gives a mail ring some ten texels, and the source has no rings there but a black and white speckle. The rings are a small repeating tile instead, laid by the scene's material (`scenes/models/units/infantry.tscn` and `axemen.tscn`, the `detail_` fields) over the atlas:

- `tools/units3d/infantry_arp/mail_maps.py` draws the tile, linked rings woven four in one, 15.5 mm from ring to ring (half as large again as real mail, so that it is seen): `infantry_mail_rings.png`, what it does to the colour, and `infantry_mail_rings_n.png`, its relief, 512 texels a side; and `infantry_mail_mask.png`, where the body's classes say mail and the dark blots in it that they call cloth.
- `tools/units3d/infantry_arp/mail_uv.py` gives the body's mail a second UV map in metres: a tube an arm, a leg and the trunk, each opened where it is seen least and laid flat, its rows round the limb. The rings are 0.90 to 1.12 of their size over nine tenths of the mail; the rows are 8 degrees off round the limb in the middle case and 34 in the worst tenth. The mesh gains no triangle; some 435 vertices are split by the seams.
- `game_export.py` leaves only light and dark in the atlas under the mail, no speckle and no relief, with one roughness and one share of metal, and takes the class map's specks of tunic inside the mail out of the tunic mask: dyed, they would show between the rings.
- `figure_front.gdshader` lays the tile as the scene's material does, with the relief turned by the second map's own directions. A figure whose material has no detail pays nothing for it.

The tile has mipmaps: from far off the rings run together into an even grey, where a speckle would shimmer. A source with no class map wears no such tile: the heavy infantry's plate soldier has no mail.

## Pivot clips

PIVOT_RIGHT / PIVOT_LEFT are the coupled author mapping of `tools/units3d/soldier_arp/`
(`pivot_mapping.py`, its README "Pivot clips"), now read from the installed model, not the frozen
knight capture:

1. `pivot_native.gd` with `"baseline": true` captures the imported skin, mesh and MARCH
   (the 420-phase scan that chose the parameters below);
2. `pivot_mapping.py request BASELINE OUT [NATIVE...]` → `pivot_native.gd` until nothing is
   missing; `build` → `pivot_solve.gd` → `audit` (R-A / R-B) → `pivot.bake(bare GLB, solve, GLB, 4.0)`;
3. `plan` writes `assets/3D/units/infantry/infantry_pivot_plan.json`; `fixture` packs
   `tests/fixtures/infantry_pivot_mapping.json` (baseline, MARCH capture, solve).

Parameters measured on this MARCH (the pack walk): entry = exit 8/420 (the right sole flat at
0.2 mm, the left boot just lifted 8 mm, thighs 13.8° apart: the guarded shuffle never brings them
nearer on that side, the Standard Walk's frame was 5.9°); NEUTRAL 182/420 (thighs 7.1° apart, the
left sole planted); FOOT left 181/420, right 396/420 (flattest planted sole, spread 7.0 / 3.7 mm).
Bounds R-A at k 25.8437 world m per model m: contact 23217 µm, seam 1935 µm. Audit: skin flags
introduced 0, penetration 27 µm, hover / slide / seam 1 µm on both turns. Stop, start and hold
are admitted at MARCH 8/420 only.

The infantry and artillery policy rows are in `data/army/unit_locomotion.csv`.

## Knocked down and up again, and the kneeling guard

`falls.py` makes fifteen clips on the infantry's source: the fall under a horse and the rise from it, from each of his three guards, and the guard on one knee (issue #2256). They are in `assets/3D/units/infantry/infantry.glb`; on the map a man horse ride down plays them (`Map3DBattleFall`). The rest of the foot have them too; what differs is under the table.

| Clip | Frames | Seconds | From | To |
| --- | --- | --- | --- | --- |
| `CROUCH_IN` | 22 | 0.70 | `STANDBY`'s first pose | `BRACE`'s first pose |
| `BRACE` (a loop) | 76 | 2.50 | the kneeling guard: the right knee down, the left foot on the guard's footprint, the shield's rim under his eyes, the sword low at his right | itself |
| `CROUCH_OUT` | 26 | 0.83 | `BRACE`'s first pose | `STANDBY`'s first pose |
| `STANDBY_FALL_BACK`, `DEFEND_FALL_BACK` | 27 | 0.87 | the guard's first pose | on his back |
| `BRACE_FALL_BACK` | 22 | 0.70 | `BRACE`'s first pose | on his back |
| `STANDBY_FALL_SIDE`, `DEFEND_FALL_SIDE` | 27 | 0.87 | the guard's first pose | on his face |
| `BRACE_FALL_SIDE` | 22 | 0.70 | `BRACE`'s first pose | on his face |
| `STANDBY_RISE_BACK`, `DEFEND_RISE_BACK` | 54 | 1.77 | on his back | the guard's first pose |
| `BRACE_RISE_BACK` | 37 | 1.20 | on his back | `BRACE`'s first pose |
| `STANDBY_RISE_SIDE`, `DEFEND_RISE_SIDE` | 52 | 1.70 | on his face | the guard's first pose |
| `BRACE_RISE_SIDE` | 41 | 1.33 | on his face | `BRACE`'s first pose |

- **On his back**: the head away from the front, the pelvis 0.55 model metres behind the place he stands (0.25 when he fell from the knee, so a `BRACE` fall is followed by a `BRACE` rise), the left knee up, the shield drawn over his belly, the sword arm out on the ground.
- **On his face**: struck by the horse's shoulder and spun a quarter to his right, the pelvis 0.25 m to his right and 0.08 m behind, the head out to his right. The pose is the same for the three guards.
- **The map may hold a lying pose** as long as it needs: a fall's last key is its rise's first. Every clip begins and ends on the place he stands, so what moves a man over the ground (a throw) is the map's own.
- **The names** end so that no other action's lookup (`Map3DAnimator.clip_named`) takes one of them. `CROUCH_IN`, `BRACE` and `CROUCH_OUT` are the spearman's names for the same three steps.

| Arm | Clips | Work file (under `assets/3D/model_wip/blender_output/`) | What is its own |
| --- | --- | --- | --- |
| Heavy infantry | the fifteen | `heavy_infantry_parts/hip_shortsword_shield_falls_01.blend` | places by the length of his legs |
| Axemen | the fifteen | `units/axemen/axemen_clips_24_falls.blend` | nothing |
| Militia | the fifteen | `militia/militia_parts_14_horse_falls.blend` | the skirt (`tools/units3d/militia_arp/falls_cloth.py`) |
| Spearman, halberdier | the twelve falls and rises | `units/spearman/spearman_rig_07_falls.blend`, `units/halberdier/halberdier_rig_03_falls.blend` | `tools/units3d/spearman/falls.py`: the pavise and the shaft; they fall from their own `BRACE` |
| Archers | `STANDBY_` and `DEFEND_`, eight | `archer/arc_longbow_falls_01.blend` | `tools/units3d/archer_parts/falls.py`: the bow; `DEFEND_` starts and ends in the aim, his `GARRISON`, which the map plays for `DEFEND`; he does not kneel |

The names, the lengths and the lying places are the infantry's for all of them, but for the pavise arms: from `DEFEND` they lie 0.20 m further forward, since that guard stands so much further forward, and from `BRACE` the pelvis is 0.28 m behind.

How they are made is at the head of `falls.py`. The blow of a fall on the face, and where it ends, are from the captured death `DEATH_2`; the rest of both falls is posed by hand, on the heights a body falls through in that time. The rises and the kneel are posed by hand, since no capture gets up: a foot, a knee or the sword's fist that bears him stays where it is until the next one is down. A pass over the frames keeps the body, the sword and the shield out of the ground. `report()` measures each clip: ground, wrists, forearms, elbows, the largest turn in a frame, gear standing in the body. In the clips' own poses a wrist bends at most 20 degrees and a forearm is turned at most 65 from the thumb up; the first and last frames of the `DEFEND` clips are the installed shield wall, whose sword wrist is bent 50.

The work file is `assets/3D/model_wip/blender_output/infantry/infantry_shortsword_shield_falls_02.blend`, a copy of the source with these clips. `game_export.py` ships the clips for any source that holds them all, loops `BRACE` and sets the kneel on the ground as the game skins it (`SETTLE`). With them the export's other clips, mesh and atlases come out as they were. `BRACE`'s loop is set in `infantry.glb.import`. `falls_review.gd` draws the installed man in them as the map dresses him; `tests/map3d/units/test_foot_falls.gd` holds that each clip meets the next.

## Foot against foot

`passing.py` makes sixty clips on the infantry's source for two lines of foot that go through each other without stopping, and for the men who are run into (issue #2259). They are in `assets/3D/units/infantry/infantry.glb`; the other arms of the foot do not have them.

| Clips | Frames | What they are |
| --- | --- | --- |
| `CHARGE` (a loop), `CHARGE_STRIKE`, `_CHOP`, `_PARRY`, `_STRUCK` | 22 | the run with the sword up; a cut at the man on his left, one straight down before him, a blow taken on the shield, a blow taken on the body |
| `ADVANCE_STRIKE`, `_STAB`, `_PARRY`, `_STRUCK` | 34 | a cut, a thrust past the shield, a blow taken on the shield and one on the body, at the guarded walk, which is `MARCH` |
| `SIDE_RIGHT`, `SIDE_LEFT` (loops) | 35, 40 | the outer files: he faces out and goes to his own right or left |
| `LOW_WALK`, `LOW_WALK_BACK` (loops), each also `_L` and `_R` | 34 | the crouched walk behind the shield, forwards and backwards; `_L` and `_R` look out to his own left and right |
| `ROOF_WALK`, `ROOF_RIGHT`, `ROOF_LEFT` (loops) | 34, 35, 40 | the shield held over the men in front, at the walk and sideways |
| `_CUT`, `_STAB`, `_STRUCK` of each `LOW_WALK…`, `ROOF_…` and `SIDE_…` walk | its walk's | the closed formation, and the outer files, in the press: a cut (it lands on frame 16), a thrust past the shield (12), and being run into (10): the shield is driven in, he is thrown back and doubles up; none of them stops him |
| `LOW_HOLD`, `ROOF_HOLD` (loops), `LOW_HOLD_L`, `_R`, `ROOF_HOLD_LEFT`, `_RIGHT` | 76 | the closed formation stopped: the legs of its walk in the frame both feet are down (`stance`), the trunk breathing as in `STANDBY` |
| `CHARGE_CRASH` | 14 | out of the run into the other's shield, chopping: he crashes onto it and stays jammed on it |

- **One stride a clip.** Every clip of a walk or the run begins and ends on its gait's own pose, so any clip of a gait follows any other of it on the same footfall. A blow lands on frame 10 at the run and on frame 16 at the walk, a thrust on 12 (a man is run into on frame 10 in both), on the foe who goes by on his left, some 1.2 m ahead and 0.8 m to the side.
- **The ground goes by** at 0.126 m a frame under the run, 0.0458 under the walks, 0.0366 under `SIDE_RIGHT` and `ROOF_RIGHT`, 0.0329 under `SIDE_LEFT` and `ROOF_LEFT` (model metres, 30 frames a second).
- **No foot that is down goes over the ground.** A man goes just as far as his clip's planted foot goes back, so whatever slows him slows his feet with him; out of one clip into another a foot stays where it is until the new clip lifts it. The stage does it so (`tools/map3d/foot_road.gd`, `foot_legs.gd`), and `tools/map3d/foot_check.gd` measures it.
- **The names** do not end in `BLOCK` or `HIT`: `Map3DAnimator.clip_named` takes the first clip whose name ends in the action asked for.

The work file is `assets/3D/model_wip/blender_output/infantry/infantry_shortsword_shield_passing_06.blend`, a copy of the falls' work file with these clips; the export runs on it, and the clips it had, the mesh and the atlases come out as they were. The loops are set in `infantry.glb.import`. `tools/map3d/foot_review.gd` shows two units in them on the real map, any two of the three ways a unit goes; what each man does is made in `foot_clash.gd`, and how a side is drawn up, who runs through which gap and who is stopped are the tables of `foot_side.gd`. Samuel has approved the look of four pairs, and `foot_check.gd` prints a hash by which each is known to be unchanged (roads, events): `charge-turtle` d6b35174, 25f6b26c; `charge-charge` a5974fbd, dabdd877; `charge-flanks` f22c6497, 4c862ac9; `flanks-turtle` b363863, 5bbb7f35.

The map does not stage a clash: it plays films of the stage's, one for each pair of the three ways, in `assets/3D/units/infantry/foot_clash/` (`docs/architecture/MAP3D.md`; which film plays is `data/screens/map3d/foot_films.csv`). `tools/map3d/foot_bake.gd` makes them from `foot_clash.gd` and prints the same hashes; run it after any change to the stage or to these clips. `tests/map3d/battle/test_map3d_battle_foot.gd` holds that the four approved films carry the four pairs of hashes.

## Another body on the same contract: the heavy infantry (installed 2026-11-20)

`game_export.py -- ROOT [OUT.json] ARM` installs any source that keeps the contract above (rig
`rig`, body `Infantry_body`, gear `Weapon` / `Shield` on `cc_weapon.r / .l`, body maps
`textures/*_{base,mr,normal}.png`, the same action names) as `assets/3D/units/<ARM>/<ARM>.glb`:
mesh `<ARM>`, atlas files `<ARM>_<ARM>_atlas{,_mr,_n}.jpg`, the armature `inf_rig` for every arm.
With no ARM the infantry's files come out byte for byte as before. A source with no
`textures/body_class.npy` has no authored material classes: the class polish (mail, body lift) is
skipped, the rest (shield wood, thumb, MARCH lock, loops, in-place strikes) applies.

The heavy infantry (`heavy_infantry`, spec 2026-11-20-heavy-infantry-arm-design (in git history)) is the
Tripo plate soldier, `assets/3D/model_wip/blender_output/heavy_infantry_parts/hip_shortsword_shield.blend`
(README there: 79 parts joined, decimated per part 53,269 → 11,410 tris, maps baked from the high
mesh, the infantry's 30 clips retargeted): 14,709 tris with the gear, 70 bones, rest height
1.599 m, MARCH `stride_m` 1.473 (0.044636 m a frame × 33), `steps` 0.2121;0.9091, foot lock
offsets 73 / 55 mm, blade–leg gap 0.49 m.

Its MARCH lock adds one thing (`ARM_LOCK`, `approach_frames` 1; `INFANTRY_LOCK` overrides it as
JSON for a trial): the last swing frame before each touchdown is moved so the sole already travels
back with the ground to its landing place, its height kept, and the swing before it eases onto
that offset; the stance is not moved. This boot is skinned across the ankle, so its sole sinks
3 mm under the lock's ground and enters the planting band a sixth of a frame before
the touchdown key, the foot still closing on its landing place at 0.09 m a frame: 12.1 mm of
slide and an 11.6 mm margin against a 22.7 mm bound. With the approach the left foot's worst is
5.2 + 11.8 mm (a pinned approach point 9 mm past the leg's reach is pulled back to it, in the
air). Moving the whole stance back instead (integrating the lock from the approach frame) left
the leg 16 mm short at the end of its stance; two approach frames 36 mm short. To read MARCH's slide,
capture MARCH with `pivot_native.gd` (keys, quarter points and a 512 grid, `"baseline": true`).

Steps after the export:

1. `.import` files: copies of the infantry's (loops, `force_disable_compression`, the pivot
   post-import script) with the paths renamed and `uid` / `path` / `dest_files` removed; one
   `--import` pass fills them.
2. Pivot pair: the same pipeline with `pivot_native.gd … ARM` and `pivot_mapping.py --arm ARM`
   (its `ARMS` table holds what differs: this body keeps the infantry's phases, its bounds are
   22699 / 1892 µm at k 26.4330); `pivot.bake` onto the bare export; `plan` writes
   `assets/3D/units/heavy_infantry/heavy_infantry_pivot_plan.json`, `fixture`
   `tests/fixtures/heavy_infantry_pivot_mapping.json`.
3. Scene: `make_scene.gd -- ARM` writes `scenes/models/units/<ARM>.tscn` (an inherited scene
   wearing the infantry scene's material with this arm's atlas) and its `army_models.tres` row; a
   script run drops the ext_resource UIDs, put them back and read `git diff`.
4. Provider `scripts/map3d/figures/map3d_foot_pivot.gd` and this plan, both named in
   its `unit_locomotion.csv` row as above.

## The axemen (installed 2026-11-23)

The axemen's hand-axe soldier (`axemen`, spec 2026-11-18-axemen-arm-design (in git history) step 4) is this
infantry with the hand axe in place of the sword: `assets/3D/model_wip/blender_output/infantry/infantry_handaxe_shield.blend`
(README there: the axe grip a third up the haft in the walk and the holds, the authored chop as
ATTACK, the batch-2 clips with the axe grip). It keeps the contract and the authored body classes,
so the export is the infantry's with ARM `axemen`: 9,105 tris, 70 bones, rest height 1.636 m,
MARCH `stride_m` 1.4838 and `steps` 0.2121;0.9091 (the same walk: its legs match the infantry's to
2e-7 m over a 420-phase capture), foot-lock offsets 36 / 41 mm, axe–leg gap 0.51 m. Its tunic mask
is the infantry's byte for byte (not shipped twice); its realm tint is
`scenes/map3d/materials/unit_realm_tint_axemen.tres` (the overlay must read the figure's own atlas).
Pivots: `pivot_mapping.py --arm axemen` with every infantry value; plan `axemen_pivot_plan.json`,
fixture `tests/fixtures/axemen_pivot_mapping.json`. Scene `scenes/models/units/axemen.tscn` and the
`army_models.tres` / `realm_tint.tres` rows were made in the editor; provider
`Map3DFootPivot`. The duel's `contact` shares were measured off the source: ATTACK 0.58 is
the chop's impact (key 18 of 31, where the head stops), ATTACK_2 0.49, SLASH_2 0.53, SLASH_3 0.44;
the rest are the infantry's (the same motions). Its atlas carries the infantry's plate re-author
(2026-11-26, the same source maps), installed the texture-only way above.

His game file is built by `tools/units3d/axemen/game_export.py` from the axemen's own work file, which
holds this source's clips with the fist, the arms and the surface maps of `tools/units3d/axemen/`, and
four clips more (`tools/units3d/axemen/README.md`, "The game file"). The values above hold for it, but
the axe–leg gap, which is 0.49 m.

`shoulder.py` weighs the body's two shoulder plates as pieces hinged at the neck, so a lifted arm does not
fold them (`tools/units3d/axemen/README.md`, "The shoulder plates"). It is applied in the axemen's work
file; the infantry's source and game file do not have it.

## What another arm's export sets

An arm on this contract with its own source runs this export from a script of its own that sets the
module's values first (`militia_arp/game_export.py`, `archer_parts/game_export.py`,
`spearman/game_export.py`). Beside the clip table, the gear and the lock, five of them are about
sources that are not laid out like the infantry's:

- `SUFFIX`: the name endings of a part's three source maps (`_base`, `_mr` or `_orm`, `_normal`).
- `REGION`: where a part's map goes in the atlas. A rectangle `(u, v, du, dv)` takes the whole map;
  a list of `((u, v, du, dv) of the part's map, (u, v, du, dv) of the atlas)` lays the map in tiles,
  and each face moves with the tile its UV middle lies in, so a face must lie inside one tile.
- `SETTLE`: the source clips set on the ground as the game skins them. A source whose armature
  preserves volume stands a bent knee thicker than the game's linear skin does, so a kneeling man
  exported as he is hovers; each clip named here is lowered or raised whole by its lowest skinned
  vertex over its frames. A walk is set by its lock (`skin_ground`), a fall is left as authored.
- `GEAR_MESH`: a part's mesh as the game needs it, where the source's is right for Blender and not
  for the map: a function per part, run on the export's copy before it is joined (the spearman's
  pavise gets smaller triangles about its grip, `tools/units3d/spearman/README.md`, "The game file").
- `FIT`: a function run on the joined mesh in the rest pose, for where the body and its gear meet
  (the spearman's knuckle, which stands through the pavise's ridge in the source).
