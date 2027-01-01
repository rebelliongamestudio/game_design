# The short sword's crossguard

The infantry, the militia, the heavy infantry and the scale infantry carry one sword, and the WAR ROOM's kit of the infantry
(`infantry_parts.glb`) holds it too. Its source, `Weapon` in the infantry's work files, has a guard of four points like a
star. In the game it is a plain straight iron bar, 17 cm across the blade, as such a sword had c. 1450. This folder makes
the bar once and puts it into each file. Blade, grip, pommel, length and the hand's seat are the source's, so clips,
`reach` and contact times do not know of it.

| Step | What it does |
| --- | --- |
| `swap.py --sword` | the sword out of an exported file, in its socket's frame |
| `guard.py` | in Blender: the bar (204 triangles) on that sword, and its surface: forged iron, pitted, bare on the edges |
| `swap.py` | in an exported file the star's 173 triangles out, the bar in, and the bar's surface where the star's two faces were in the atlas |

Work files (git-ignored): `assets/3D/model_wip/blender_output/units/short_sword/`: the bar with its maps, `short_sword.blend`
and the heavy infantry's file as it was.

`swap.py` runs on a file as `../infantry_arp/game_export.py` writes it, before anything is built from that file:

- **Infantry, axemen's shared atlas, kit**: the mail soldier's `gear/infantry.glb`, then `../mail_soldier/install.py`.
- **Militia**: the militia's `gear/infantry.glb` with its atlases, then `../militia_cloth/game_files.py`.
- **Heavy infantry**: the installed file itself.
- **Scale infantry**: the installed heavy infantry is his `gear/heavy_infantry.glb`, then `../scale_soldier/install.py`.

In each `gear/` folder the file whose name ends in `_star.glb` is the one before the swap.

## The shape

- At the blade the bar is 4.5 cm deep, which closes the grip; that part is no longer than the blade is wide. The arms are
  2 to 2.5 cm deep and run out straight.
- Its ends reach as far to the side as the star's points did, to the thousandth of a millimetre: at rest they are the
  farthest the infantryman and the militiaman reach, and the formation places the men by that reach
  (`Map3DUnits.stand_extent`). A bar 1.5 mm shorter there moved every man of a regiment.
- It brings nothing through body, forearm or shield that the star did not, but for a touch of 0.3 mm on the heavy
  infantry's left sleeve at one frame of `SLASH_2`. What else is left is the clips' own and was there with the star: at one
  frame of `ATTACK_VAR1` (the scale infantry: two, and one of `SLASH_2`) it passes through the shield's rim, and the heavy
  infantry's touches him in `BLOCK_3` and `BLOCK_4`. A shorter bar does not cure it.
- The forefinger of infantry and militia lies against its underside and presses 8 mm into it, as into the star's.
