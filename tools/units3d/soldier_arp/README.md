# What the foot soldiers share

The clips and tools that several foot arms are made with: the turn on the spot, the hit reactions, the planted blocks, the cheer. The knight this folder was written for is no longer in the game; the infantry is built by `../infantry_arp/`.

| Section | Open it for |
|---|---|
| [Pivot clips](#pivot-clips) | an arm's PIVOT pair, after its MARCH or its body has changed |
| [Hit reactions](#hit-reactions) | HIT, HIT_2, HIT_3 |
| [Blocks](#blocks) | BLOCK to BLOCK_4, the feet on the guard's footprints |
| [The cheer](#the-cheer) | CHEER, for a side's champion |

| Files | Used by |
|---|---|
| `pivot.py`, `pivot_mapping.py`, `pivot_native.gd`, `pivot_solve.gd` | the exports and pivots of every foot arm |
| `hit_clips.py` | the foot arms' own sources, `cheer_clip.py`, the clips of `../spearman/` and `../axemen/`, and the king's `../royal_install/hit_clip.py` |
| `cheer_clip.py` | the arms in its `ARMS` |
| `check_gear.py` | the clipping check of a source's sword and shield; `../spearman/clips.py` |
| `retarget.py` (with `ctx.py`) | `../spearman/clips.py`, to bring Mixamo captures onto an Auto-Rig Pro rig |
| `equip.py`, `export.py`, `metal.py`, `metal_map.py`, `preview.py`, `rebuild.py`, `skirt.py`, `solve_clear.py` | the old knight alone |

## Pivot clips

PIVOT_RIGHT and PIVOT_LEFT are two one-shot reference turns of 90°, appended to an arm's installed `.glb` (4 s; a
positive pack turn is RIGHT; the body's yaw stays in the engine). Built without Blender:

1. `pivot_native.gd` samples the imported MARCH at the phases `pivot_mapping.py request` lists
   (with `"baseline": true` it also writes the imported skin and mesh: the model the mapping reads).
2. `pivot_mapping.py build` writes the coupled author mapping (one shared native thigh frame, each
   held foot flat under it, last step from .88) as `Map3DInfantryPivot.sample_transition` cases.
3. `pivot_solve.gd` solves them; `pivot_mapping.py audit` applies the gates on the skin (R-B) and the
   contact with the ground (R-A); `pivot.bake` appends the pair. NEUTRAL_PHASE, FOOT_PHASES and the bounds
   are the installed MARCH's: re-derive them when it changes (`tools/units3d/infantry_arp/README.md`).

Another body on the rig contract (the heavy infantry, the axemen) runs the same three steps with
`pivot_native.gd … ARM` and `pivot_mapping.py --arm ARM` (`ARMS`: what its own MARCH and scale change).
The militiaman is another skeleton (`RIG` `mil_rig`) whose skirt holds the passing frame with the legs
(`HELD`, `NUDGE`; `tools/units3d/militia_arp/README.md`); `pivot.bake` takes his `rig`.
A body with its own walk (the longbowman, `tools/units3d/archer_parts/README.md`; the spearman,
`tools/units3d/spearman/README.md`) enters, leaves and holds on one frame of that walk, read off its own
420-phase scan, and keeps the held feet where that frame's soles stand (`PLACE_NATIVE`): the longbowman on
the frame of his most nearly parallel thighs (400/420), the spearman on the frame where his soles pass
(204/420), because the passing foot of his most nearly parallel thighs trails out of the held leg's reach.

`tests/map3d/figures/test_foot_pivot.gd` holds every arm's installed clips and plan to the runtime's own solve. `pivot_mapping.py unpack`
takes the committed captures and solve out of an arm's `tests/fixtures/<arm>_pivot_mapping.json`.

## Hit reactions

The map moves no struck figure: the HIT clip is the whole reaction, so each of an arm's three must read at the
battle's zoom and give ground only by stepping. One of the three is the Mixamo capture that snaps the trunk back
(HIT_3; the archers' HIT_2); the other two are authored by `hit_clips.py` on the arm's Auto-Rig Pro source:
**fold** (doubled over, two short steps back and forward again: HIT_2; the archers' HIT) and **wrench** (thrown
over to his right, the right foot out to catch him: HIT; the archers' HIT_3). The capture each replaces stays in the
source as `<clip>_mocap`. Clips run 37 frames with the blow on the second, so their `contact` share is 2/37.

`game_export.py` writes them with the rest. It leaves out the PIVOT pair, so export to a scratch ROOT and bake the
committed pair back on with `pivot.bake` (`tools/units3d/infantry_arp/README.md`).
`tests/map3d/duel/test_map3d_duel_data.gd` checks every arm that can be struck. The king's is `../royal_install/hit_clip.py`.

## Blocks

A blocking man stands where his guard stands: `plant(clip)` of `hit_clips.py` keeps the captured trunk, arms and
shield of BLOCK, BLOCK_2, BLOCK_3 and BLOCK_4 and sets both feet on the first pose of IDLE (the guard), soles on the
ground, for the whole clip. Run it for every clip of `BLOCKS` on each of the four sources; the capture stays as
`<clip>_mocap`. Two things would slide the feet, and the test in `tests/map3d/duel/test_map3d_duel_data.gd` checks both:

- taking a clip's travel out of the whole body at export (`IN_PLACE`): the captured feet stand while the body
  moves 0.20 to 0.27 m over them, so the feet slide back instead. `plant` takes the travel out of the pelvis alone;
- a clip that starts on other footprints than the guard's: the feet slide through the blend in and out.

Frames and timing are the capture's, so the `contact` shares in `army_art.csv` hold. The knee keeps the side it bends
to in the capture (the captured leg is swung whole onto the new ankle first); bending it in the capture's own plane
turned the rear knee 57 degrees away from its foot.

## The cheer

At a duel's fate the winner's line raises its weapons for its champion (`docs/design/BATTLE_PARLEY.md` §6):
CHEER, played once, named in each foot arm's `duel` column as `CHEER:CHEER` and played by `Map3DDuelShow`, each
figure from its own hashed share of `map3d_duel_cheer_spread_s` after the fate, then back to the clip it was playing.
`cheer_clip.py` authors it on the arm's Auto-Rig Pro source over the first pose of its guard (`ARMS[arm]["guard"]`:
IDLE for the four shield arms and for the archers, whose IDLE is the bow down with no arrow): 60 frames of a dip, the
weapon thrust up over the head as the trunk squares and the head goes back, a pump, the weapon shaken aloft, then
lowered to the guard. The feet stay on the guard's footprints, the trunk, neck and head lag one another, and the off
arm follows its own path two frames behind. The infantry, the axemen, the heavy infantry and the militiaman share
one path; the archer raises his bow across over his head and pumps the draw hand.

Gates, on each source: no gear through the body (`check_gear.py` beside the source), the clip's first and last frames
equal to the guard's first (0 mm on every deform bone: an arm carried round a closed path comes back twisted, and
`_carried` takes that twist out over the last `RETURN` frames), the guard's own feet. The militiaman's skirt is then
baked and repaired under the clip (`p6_skirt.py` `bake`, `repair`; `exposure` at no crossing). That bake leaves
values on the skirt bones' location and scale, which no clip keys and every clip's export samples: put back the
values the source held before (they are what the installed file was exported with), or every clip's skirt changes in
the last bits. Then export to a scratch ROOT, check that the export is the installed one's bytes plus CHEER, bake the
pivot pair on with `pivot.bake`.
