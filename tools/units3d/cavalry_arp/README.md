# Cavalry: the heavy cavalryman on the ARP armoured horse

THE game cavalry: `assets/3D/units/cavalry/cavalry.glb`, drawn by `scenes/models/units/cavalry.tscn`
(its material override lands on `cavalry_rig/Skeleton3D/cavalry` and reads the atlas by its file names). A heavy
cavalryman of about 1450: bascinet with a visor on its temple hinge, mail, a breastplate with its plackart strapped over a
coat of plates, a short steel fauld, a skirt of dyed cloth panels, gauntlets, leg harness; a heater shield on his left arm
and a 2.7 m lance. The horse's barding is of the same grey steel (Samuel, 29 December 2026); the commander's horse
(`assets/3D/units/commander/`) wears the same map, so a change of one goes to the other.

## Source (git-ignored)

`assets/3D/model_wip/blender_output/units/heavy_cavalryman/heavy_cavalryman_08_shield.blend`, scene `cavalry`: the man
(`Knight_body`) rigged with Auto-Rig Pro (`rig`), the `Spear` on its `cc_weapon.r` socket, the `Shield` on
`cc_shield`, riding the ARP armoured horse (`Horse_armored` on `horse_rig`); each rider clip is an action on `rig` with
its horse action named in `act["horse"]`. The scripts that build it lie beside it (`load5.py` loads them all; the poses
and timings are `r6_clips.py`, the charge's `r18_charge.py`, the rear's `r19_rear.py`, run after `load5.py`; `r12_kit.py` builds the plate and mail, `r15_bard.py` paints the barding, `r20_shield_maps.py` and `r20_shield.py` make the shield, `grips.json` holds
the right hand's hold on the shaft for each lean of it). `melee_clips.py` beside this README made the horse's actions of the hits, blocks and
strikes, on the source of the rider before this one. The file has a second scene, a bought horse whose gaits were
retargeted: it must never reach the repository, so the export takes the active scene alone and stops if the GLB holds
any mesh, skin or clip but its own.

## Install

```
/Applications/Blender.app/Contents/MacOS/Blender -b -y SOURCE.blend \
  --python tools/units3d/cavalry_arp/game_export.py -- ROOT [OUT.json]
```

writes `cavalry.glb` and the three `cavalry_cavalry_atlas{,_mr,_n}.jpg` into
`ROOT/assets/3D/units/cavalry/` and prints (or writes to OUT.json) the measured report. Then a Godot
import, then the pivot steps below.

`parts_export.py` beside it, called the same way, writes `cavalry_parts.glb`, the WAR ROOM's take-apart figure: the same mesh cut into the
pieces `war_equipment.csv` names. Run it whenever the man, his kit or his horse changes.

- **Skeleton** `cavalry_rig`, 127 bones: the man's deform bones (his skirt's side and back panels, shoulder and knee
  plates and the visor on bones of their own) plus `cc_weapon.r` and `cc_shield` under a bone
  `Saddle` (on the horse's `spine_02.x`), and the horse's 48 deform bones. The pivot solver binds the legs
  by name (`Map3DHorsePivot._CHAINS`), so the ARP horse legs are renamed: the front leg (ARP's
  `_dupli_001` leg) `c_thigh_b` / `thigh_twist` / `leg_stretch` / `foot` / `toes_01` →
  `FrontScapula` / `FrontUpperArm` / `FrontForearm` / `FrontCannon` / `FrontHoof` .L/.R, the hind leg
  `thigh_twist` / `leg_stretch` / `foot` / `toes_01` → `HindThigh` / `HindShin` / `HindCannon` /
  `HindHoof`. ARP cuts each long bone into two consecutive halves; the half whose origin is the joint is
  the chain bone, the other half rides it as a side child. The rider's `head.x` → `head` (the chip's
  bone, `Map3DUnitRig.head_m`), the horse's `head.x` → `head_h`, every other horse bone `h_<name>`.
  The stirrups (`h_stirrup.*`) ride the `Saddle` (they are the rider's, for the pivot's blend), the
  rein ends (`h_rein_hand.*`) the man's left hand. Parents are anatomical (ARP hangs many deform
  bones off controls): the pivot blends the rider by its locals, so every joint is its parent's child.
  ARP's bendy bones (5 segments on the horse's thighs, upper arms, lower legs, `spine_02.x`) are plain
  bones in glTF; the difference is the bend's curvature along those bones.
- **Mesh** `cavalry`: man, `Kit` (plate and mail), `Gauntlets`, horse, lance and shield merged, 24,502 triangles, posed at rest = STANDBY's
  first frame (mounted, lance upright; the map sizes a piece from its rest mesh, 3.654 m). ONE material `cavalry_atlas`
  on a 4096 x 2048 atlas: man (0, 0)-(0.5, 1) 2048 px, horse (0.5, 0.25) 1536 px, lance (0.875, 0.75) 512 px, shield
  (0.5, 0) 512 px, kit and gauntlets (0.625, 0) 1024 x 512; metallic x `GAME_METAL` 0.45 as the infantry's (a near-pure metal mirrors the dark map). The
  realm's colour takes the skirt's cloth, the shield's field, the trapper and the crest's dye.
- **Mail**: the infantry's tile of rings (`../infantry_arp/README.md`, "The rings of the mail"), laid by the scene's
  material over the even grey the atlas holds there. The kit's own second UV map is in metres, its rows round the neck and the
  arms; `game_export.py` writes `cavalry_mail_mask.png`, where the tile lies.
- **Shield**: a heater of planks under painted linen, worn and cut, with a raised rawhide edge on iron nails and an iron boss; behind it
  a pad, a neck strap and two straps laid round his forearm and wrist as they lie in the guard. Its paint is as dark as the trapper's dye
  (linear luminance 0.041), as one `tunic_luminance` serves the whole figure.
- **Crest** `cavalry_crest`: the duel champion's (BATTLE_PARLEY.md §6), a second mesh on the same material and
  atlas, rigid on the rider's `head`. `crest.py` beside this file builds it on the source as object `Crest`: a torse of
  six links in two tinctures round the bascinet's point, above the raised visor, and a panache of five rigid ostrich plumes rising from inside it
  and sweeping back (1,368 tris), on its own 512 px image `crest_tex`, which the export lays into the atlas at
  (0.875, 0.25) - outside the horse's region, so `tunic_luminance` (cloth_mask.py's anchor) never reads it. The
  image's dye half is the trapper's red, so `tools/units3d/helpers/cloth_mask.py`'s cavalry recipe masks it and
  `Map3DUnitDress.paint` tints it in the realm's colour; the silver half is left bare. Re-run `cloth_mask.py` after
  an export (`test_the_cavalry_crest_is_masked` fails until it is). `scenes/models/units/cavalry.tscn` hides it on
  every figure, and it raises no figure's box (`test_the_hidden_crest_never_raises_the_cavalry_box`);
  `Map3DDuelShow` shows it on its two champions. `crest.gates()` measures it over every shipped clip: at least
  0.32 m from the lance and 0.14 m from the horse; in REST its only vertices sunk into the helm are the plumes' roots.
- **Decimation** (blender-decimate-quality skill, its `decikit`): the man (11,419 triangles), the shield (1,422) and the
  horse (10,653) come in at their budget. The lance is cut here: the head and butt cap COLLAPSE to 800 triangles, the
  shaft between them rebuilt as an 8-sided tube (the skill: never collapse a slender part) on one line of the source's
  own wood texels. The ends do not pass `audit_decimate` (they are 1,988 loose pieces in the source, and about a third
  of the triangles are slivers); they lie within 2 mm of the source, a hand's breadth of a lance on the map.
- **Clips** (all named as in the source but MARCH, which is its CANTER). Loops: MARCH, STANDBY and GARRISON (at ease,
  the visor up, the lance upright), DEFEND (the guard: visor down, shield up, lance levelled), MARCH_WALK (a captured
  man and his captor led to the winner's line at `map3d_duel_walk_stride_m`). Played once: the three thrusts (a lance only thrusts: Samuel, 29
  December 2026) ATTACK_THRUST, level, ATTACK_LOW, down at a man on foot by his right front, and ATTACK (the horse rears and
  he stabs down as it lands); BLOCK and BLOCK_2 on the shield, before his chest and raised before his face; HIT, HIT_2, HIT_3, struck from the front, his left and his right, horse and
  rider together; DEATH (both go down on the left side, the lance flung to his right front); SALUTE and CHEER for the
  duel of champions (BATTLE_PARLEY.md §6). PIVOT_LEFT / PIVOT_RIGHT are fixtures the pivot provider seeks, never plays.
  Keyed from frame 0; a loop ends on its first pose, any residual spread over its last 6 frames. In the source and not
  shipped: ATTACK_ARC, ATTACK_CLEAVE and ATTACK_CHOP (swings), MARCH (a trot), VISOR_DOWN, VISOR_UP, GRAZE, KICK, HEAD_BUT.
- **The charge** (`charge_lower`, `charge_run`, `charge_strike` of `map3d_animation.csv`, `Map3DBattleCharge`): CHARGE_LOWER brings
  the lance down over three strides of the gallop, CHARGE is one stride with it couched, a loop, and CHARGE_IMPACT the blow as
  the horse pulls up: eight frames of whole strides, sixteen in which they shorten evenly to a stand (the last whole and part
  strides add up to 16 frames of the gallop, so it stands with the hinds under it and the fore legs reaching), then the jolt and
  the guard. All three begin at the gallop's phase 0. `balance.csv` holds what the map rides them by: `map3d_charge_stride_m`
  (the gallop's 11.868 m/s over 14 frames), `map3d_charge_stands_s`, `map3d_charge_slows_s`; a change of the clips' timing changes
  them too. The lance lies under the arm, its point 7 degrees across toward the horse's neck and clear of its ears.
- **REAR**, played once, 52 frames (1.7 s): the gather before a charge, as the horn sounds. The horse sinks on its haunches (to frame 10), lifts its
  forehand to 45 degrees at the withers (24), paws once with each foreleg (to 36) and comes down, giving in the elbows (feet down at 43, still at 51);
  the lance goes from the guard's lean to upright. It starts in the guard, DEFEND's first pose, and ends standing, the rider in CHARGE_LOWER's first
  pose. The hind legs are solved from the hoofs up, so no hind hoof moves; the hoofs stand as in DEFEND.
- **The guard is DEFEND**: every blow, block and hit starts and ends in it, so `map3d_animation.csv` gives the cavalry
  its own rows for each situation of a fight, and GARRISON is for a town alone.
- **Where a blow lands**: near his right front, beside the horse's neck (the tip 0.6 to 1.1 model metres to the side and
  1.9 to 2.6 ahead). The files of two blocks stand opposite, and riders stand off by their blows' mean bearing
  (`Map3DBlock.shape_of`): a blow that lands farther out to the side leaves the end file without a foe
  (`test_duel_reach.gd`).
- **MARCH contacts** (`LOCK`, `_lock`): between its keys the source canter's hooves slide 5 to 18 mm and dip up to
  11 mm under the ground. It is resampled 8 keys a frame (each bone's local interpolated, as Godot would) and
  each hoof's stance is locked: the cyclic run of keys where its lowest sole point is within 25 mm of
  its own lowest (or of the ground), narrowed to the longest part whose hoof stays within 2 cm of a
  straight path at the canter's speed (the hinds set that speed); the hoof is held rigid at its
  mid-stance pose set down on the ground and carried straight back, the offset eases out over 16 keys
  either side, the leg follows by two-bone IK (upper arm / forearm, thigh / shin) with the pastern kept, the shoulder
  blade giving where a fore leg is at its full length, and no key leaves a hoof under the ground. The dense MARCH is
  exported alone at 240 fps and its channels moved into the shipped GLB (`_transplant`); `cavalry.glb.import` bakes at
  `animation/fps` 240 so Godot keeps them. The stride, 4.1602 m, is the locked speed over the loop's 144 keys.
- **The melee chain** (`army_art.csv` `chains`, `Map3DClipChain`): the three thrusts by turns, each ONCE, the guard
  between them, so all three are LOOP_NONE in the import (a looped clip never finishes and the chain would stand on
  it; `test_map3d_clip_chain.gd`). `cc_weapon.r` is exported as a bone, so a lance that turns or slides in the fist
  brings its keys along.
- **`cavalry.glb.import`**: MARCH, MARCH_WALK, STANDBY, GARRISON and DEFEND loop;
  `animation/remove_immutable_tracks=false` (a channel that stands still through one clip may move in another);
  the import script (`archer_arp/clip_import.gd`) re-keys the PIVOT pair exactly as `archer_arp/pivot_import.gd` does,
  then takes out of the clips every channel that stands at its bone's rest in all of them: 112 of 381 are left, and a
  horse on the map costs a frame that much less.

## Pivots

The cavalry pivot is `Map3DHorsePivot` on this rig's plan
(`assets/3D/units/cavalry/cavalry_pivot_plan.json`): it leaves, holds and rejoins MARCH at
`march_phase` 39/144 (the right hind and left fore planted). Its stand is the held MARCH pose with every
hoof seated (`stand_clip` MARCH), so a turn starts and ends in the very pose MARCH is left and rejoined at. The policy row is
`data/army/unit_locomotion.csv`'s `cavalry`.
