# The mail soldier (链甲兵): from the import to the game mesh

Made in issue #2442, installed in #2454. In the game he is the infantryman, with short sword and round shield, and the
axeman, with hand axe and round shield: one body on the skeleton both arms share, each on its own arm's clips. His own
model holds no weapon and no shield; `install.py` adds each arm's ("In the game").

Work files (git-ignored): `assets/3D/model_wip/blender_output/units/mail_soldier/`, of which
`mail_soldier_00_import.blend` is the import as it came: 44 parts, 880,000 faces, 0.98 high, in a T-pose.

## The steps

`trim.py` to `join.py` (but for `maps.py`) and `scene.py` are run in the Blender that holds the work file, the rest outside it.

| Step | What it does |
| --- | --- |
| `trim.py` | copies of the parts at the game's height (x 1.87: his joints then stand where the infantry's do), without the faces nobody can see |
| `build.py` | the game mesh, part by part. What bends (sleeves, hose, skirt, hem) and what the import cut up with grooves (greaves, forearm plates, straps, belt, the helmet's rim and nose bar) is laid anew as grids; the rest is reduced to a budget a part and held to the decimation kit's audit |
| `unwrap.py` | the atlas, and the mail's own map in metres for the scene's tile of rings (`infantry_arp/mail_maps.py`) |
| `bake.py` | colour and relief from the import, each part from its own, and the shadow in the folds |
| `maps.py` | the finished maps: metal and roughness by what a part is made of, evened colour, the masks of mail and tunic |
| `join.py` | one mesh `Mail_body`, one material; the face attribute `part` says which part a face is |
| `scene.py`, `rig.py` | he is set on the infantry's rig: his joints moved to where that skeleton has them, and what each vertex follows |
| `export.py` | the game's `.glb`: the infantry's own file, skeleton and 37 clips byte for byte, with his body in it |
| `arm.py` | the infantry's clips with the sword arm mended, for `install.py` and for the lamellar and the leather soldier |
| `install.py` | both arms' game files, the atlas they share and the WAR ROOM's take-apart kit |
| `measure.py`, `pose.py`, `side_by_side.gd` | the check of the body: layers, ground, soles and the belt's end in every clip beside the old infantryman's (or axeman's), and the pictures of any men on this skeleton for a film or a review |
| `gear.py`, `review.gd` | the check of the installed files: where weapon and shield cut the body in any clip, and pictures of both arms as the map draws them |

The lamellar and the leather soldier (`../lamellar_leather/`) are made with these same scripts.
`glb.py` reads a `.glb` for the last six. How each is run stands in its head.

## The rig

- The skeleton is the infantry's and does not move; the body moves onto it. He keeps 8 mm more at each knee and 14 mm at
  each ankle, since greaves and shoes are thicker than the infantry's boots; the heel is rounded as the infantry's is.
- A plate follows one bone as a whole: the forearm plate the roll of the hand, the greave the shin. Twist lies where it is
  not seen: the arm's under the armhole, the forearm's inside its plate, the thigh's under the hem.
- Skirt, hem and the top of the hose go over to the thighs by one rule of height, so none comes through another.
- The game's rest pose is the guard (`GARRISON`'s first frame), as the infantry's. Each vertex lies there where it comes
  nearest, over all clips, to being bent once from the straight pose.
- The belt's hanging end hangs from the buckle: for every pose of the clips it is laid straight down and out over the
  cloth before it, and each cross-cut gets the mix of pelvis and thighs that keeps nearest to that (`Tail`). Following
  the cloth itself, it sank into the fold at the hip. Low on one knee its last centimetres still lie under the hem.
- The file has no sword and no shield; the sockets `cc_weapon.r` and `cc_weapon.l` are the infantry's.

## What differs from the import

- The buckles of the greaves are on the outer side only; behind the knee there are two straps and no plate.
- The bar of the helmet follows the bridge of the nose 4 to 5 mm off it and ends at its tip.
- The import's metal and roughness are not used (it calls cloth half metal), nor its relief map (its patches look like
  stains on cloth); the relief is baked from its shape.
- The helmet's rim is one ring with 15 modelled rivets (the import has it in five pieces with torn joints).

## In the game

`install.py` takes skeleton, clips, weapon and shield of each arm from the file `tools/units3d/infantry_arp/` or
`tools/units3d/axemen/` exports, pivot pair included, and puts his body in place of the one in it. Those two files are
kept in the work folder, `gear/infantry.glb` (with the straight guard of `../short_sword/`) and `gear/axemen.glb`: a clip
that changes there is installed by exporting to a scratch folder, replacing the file in `gear/` and running `install.py`
again.

- `assets/3D/units/infantry/infantry.glb`: 16,927 triangles, 37 clips; `assets/3D/units/axemen/axemen.glb`: 17,397, 41
  clips. Both 70 joints. The clips are checked to be the source's, to the last bit, but for the next line.
- The infantry's sword arm is mended on the way in, by the militia's script (`arm.py`, `../militia_cloth/clips.py`), in
  the six strikes and in `DEFEND` with its falls and rises; in `SLASH_3` it is then lifted 8 degrees off the right knee. The source bends the wrist by up to 77 degrees at the end of a
  cut and turns the forearm by 167 in the guard; he has 33 and 61 at the most, and in `DEFEND` holds the sword upright
  beside the shield. The file in `gear/` stays the source's, for the militia is built from it too. The axe arm is mended
  in the axemen's own work file (`../axemen/README.md`).
- Both files keep the infantry's bind matrices, since his body is made for them; the axemen's gear is carried over.
- One atlas for both, `assets/3D/units/mail_soldier/`, 3072 x 2048: he has the left 2048 at the size he was made for,
  shield, sword and axe stand at the right with the pixels they had. The files name the maps beside them and hold none.
- One material, `scenes/models/units/mail_soldier.tres`, and one realm tint, `scenes/map3d/materials/unit_realm_tint.tres`,
  whose `tunic_luminance` is what `install.py` prints.
- His rest height is 1.665 m, the point of the helmet included, so his `size` in `data/screens/map3d/army_art.csv` is
  0.6312: a metre of him is drawn as long as a metre of the other foot.
- `infantry_parts.glb` is his kit for the WAR ROOM (`KIT`), a piece a row of `data/screens/war_room/war_equipment.csv`;
  face and hands are left out. The axemen have no such file, so no Take apart button.

What the checks read: no weapon or shield cuts the body deeper than 11 mm but in `ATTACK_VAR1` (the shield, 31 mm with
the sword and 37 with the axe, where the old man had 46; and for one frame, as the cut begins, the sword's point goes under
the left armpit), `SLASH_2` (19, before 34) and `HIT_2` (17, before 7). In
the axemen's clips his layers, his soles and the ground read as in the infantry's.

## Size

One mesh, one material; an atlas of 4096 to work with, 2048 in the game. The mail is drawn by the
scene's own tile of rings, where `mail_soldier_mail_mask.png` says so. The triangle count is what `join.py` prints.
