# The longbowman (archers)

the parts Tripo archer (`assets/3D/model_wip/tripo_inbox/units/no-rigging/archers/archer.glb`,
2026-11-27) on the infantry's rig contract, driven by the supplied Mixamo clips
(`assets/3D/model_wip/Motion/arhcer`). Built in Blender (git-ignored work folder
`assets/3D/model_wip/blender_output/archer/`, its `README.md` and `scripts/`); installed by `game_export.py`
here, which runs the infantry's exporter (`tools/units3d/infantry_arp/game_export.py`) with the archer's names.

## Source

`arc_longbow.blend`: rig `rig` (Auto-Rig Pro, Smart markers at measured landmarks), body `Infantry_body`
whose faces carry the Tripo part id in the attribute `part`; gear `Bow` on `cc_weapon.l` (its string on the hook
bone `cc_bow_string`), `Arrow` on `cc_arrow` (scaled to 0 while not drawn), `Quiver` on `spine_02.x`.
`arc_longbow_hi71k.blend` keeps the 71k-triangle version the maps were baked from.

Decimated per Tripo part with decikit (`blender-decimate-quality`), body 70,967 to 14,777 tris (sub-2 cm parts
under 100 tris deleted, baked into the maps), bow 8,130 to 2,000, arrow 13,310 to 1,300, quiver 17,863 to
4,000; the body's maps baked from the 71k at 4096. Audit notes (the gate's three body failures, each a property
of the source): its 367 fins (edges of 3+ faces, eyes and straps glued on) are kept (370 after), the 25 deleted
rivets are the part count's drop (70 to 45), and the flipped share (1.07 %) is layered cloth found under another
part; measured against its own part it is 0.11 %. The arrow's and the quiver's shafts are slivers by nature
(21 % and 14 %, gate widened for them; shape, flips and parts still gated). Run headless with `--factory-startup`:
the ARP add-on's handlers made every operator rebuild the rig's depsgraph.

## Clips (source action -> game clip)

| Source | Game | Loop | Played by the map |
|---|---|---|---|
| WALK | MARCH | yes | marching, and the pivots' body |
| AIM | GARRISON | yes | garrison, hold (DEFEND falls back to it) |
| IDLE | STANDBY | yes | standby; its frame 1 is the rest the map sizes the piece by |
| SHOOT | ATTACK | yes | attack (draw, aim, release, reach back); a unit the engine has firing in battle (Map3DVolleys), each loosing a drawn arrow at its release (`contact` ATTACK 0.8088, frame 55 of 68) |
| DRAW | DRAW | no | — |
| RUN | SPRINT | yes | — |
| HIT, HIT_2, HIT_3 | same | no | struck, by a blow or an arrow; HIT and HIT_3 are authored (`tools/units3d/soldier_arp/README.md`, "Hit reactions") |
| DODGE, DODGE_L, DODGE_R | same | no | — |
| DEATH | DEATH | no | — |

`army_art.csv` `duel` names the HIT clips and DEATH; the dodges ship unplayed. PIVOT_RIGHT / PIVOT_LEFT are appended after the export (below).

### Knocked down by horse, and up again

`falls.py` makes `STANDBY_FALL_BACK`, `STANDBY_FALL_SIDE`, `STANDBY_RISE_BACK`, `STANDBY_RISE_SIDE` and the same four from
`DEFEND` (the aim) on `arc_longbow_falls_01.blend`; the lengths and the lying places are the infantry's
(`tools/units3d/infantry_arp/README.md`, "Knocked down and up again"). The bow stays in his left hand. A man struck in
the aim looses: the string is back and the arrow gone by the third frame; getting up into the aim he draws again over the
last nine.

## Install

    Blender -b -y --factory-startup arc_longbow.blend --python tools/units3d/archer_parts/game_export.py -- ROOT [OUT.json]

Writes `assets/3D/units/archers/`: `archers.glb` (armature `inf_rig`, one skinned mesh `archers`, bow, quiver and
arrow in its atlas), `archers_archers_atlas{,_mr,_n}.jpg` and `archers_tunic_mask.png` (the gambeson's faces,
parts 0, 10 and 12, coverage 7.8 %; `tunic_luminance` 0.069 in `unit_realm_tint_archers.tres`). The arrow is
kept at a scale of 0.001 while not drawn (a scale of 0 is singular, which the pivot solver refuses).

MARCH's foot lock: the retargeted walk's sole lifts 40 mm mid-stance (right) and drags forward on the ground
before it lifts (left), so the stances are authored from the soles' back-travel (`ARM_LOCK`: left 12-31, right
26-12 of 36 frames). Stride 1.2586 m (0.03496 m a frame over 36), footfalls 0.3333 and 0.7222.

Then the `.import` files (MARCH, GARRISON, STANDBY, ATTACK, SPRINT loop; the shared post-import
`archer_arp/pivot_import.gd`), an import pass, the scene by `tools/units3d/infantry_arp/make_scene.gd -- archers`
(its UIDs put back), and the pivot pair.

## Pivots and the locomotion policy

`pivot_native.gd … archers`, `pivot_mapping.py --arm archers` (`ARMS`: on a 420-phase scan of this MARCH, the thighs most nearly parallel at 400/420, right sole planted, are both the entry/exit and the held frame, and the held feet stand where that frame's soles do (`PLACE_NATIVE`); left foot shape from its flattest planted sole, 160/420. A pivot's step lifts in proportion to the turn but travels whatever the turn, so a mid-stride entry (359/420) slid the right sole 197 mm at a 1 µ° turn and feet held under the hips 118 mm; bounds 23325 / 1944 µm at k 25.7242), `pivot_solve.gd`, `audit` (skin introduced 0, penetration 12 µm, hover 7.7 mm (the left foot up at the entry), slide and seam 1 µm), `pivot.bake`,
`plan` (`archers_pivot_plan.json`), `fixture` (`tests/fixtures/archers_pivot_mapping.json`). Provider `Map3DFootPivot`, policy row
`data/army/unit_locomotion.csv`. A re-export writes the bare thirteen-clip GLB again: re-run all of it, and the collar's rings last.

## The rings of the mail collar

On the atlas the collar is 130 texels wide, too few for a ring, so its rings are not in the atlas: the scene's material lays
the foot soldiers' tile on it (`../infantry_arp/mail_maps.py`), at the militiaman's size and on his steel, for he is the same
man in the same collar. `rings.py` runs last on the installed files, with the militia's work files
(`../militia_cloth/README.md`; `M` is its work folder, `A` is `assets/3D/units`):

    python3 tools/units3d/archer_parts/rings.py M/kettle/fit.npz M/hood.npz A/mail_soldier A/archers

It gives the collar its map in metres as the second UV map (118 corners more, on that map's cuts), paints it plain in the
three atlases and writes `archers_mail_mask.png`; triangles, skeleton and clips stay, which it checks. It stops on a file
that has its rings already. The mask of the realm's colour has no texel of the collar.

## Known

The full draw's string passes through the cheek; the quiver hangs 26 cm off the spine; DODGE_L turns the bow
flat; the body atlas is a smart-UV pack with many small islands.
