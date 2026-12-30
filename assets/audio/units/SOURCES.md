# Unit sounds

## Freesound

All Freesound files are CC0 1.0 (public domain) from freesound.org; no attribution required.

| File | Use | Author | Source |
|---|---|---|---|
| 384890__ali_6868__knight-right-footstep-on-gravel-5-with-chainmail.wav | armoured footstep on gravel, chainmail | Ali_6868 | https://freesound.org/people/Ali_6868/sounds/384890/ |
| 868714..868718__benparamoreaudio__bodyhit_1..5.wav (pack "Body impacts", https://freesound.org/people/BenParamoreAudio/packs/46235/) | a duel blow that lands (HIT) | BenParamoreAudio | https://freesound.org/people/BenParamoreAudio/sounds/868714/ (…868718) |

## The game's loops (cut from the originals, which stay git-ignored in `source/`)

| Loop | Cut from | How |
|---|---|---|
| impact_hit_1..5.wav | the thud: 868714..868718 (BenParamoreAudio), in id order; over it a blade on armour, from Soundza's pack (below): `sword_slash_hit`, `metal_armor_clank`, `slam_1` | `python3 tools/audio/hit_mix.py assets/audio/units/source/body_impacts addons/soundza_game_sfx_starter assets/audio/units` (its `CUTS`): the layer high-passed at 500 Hz, so that a small speaker gives the blow back; mono 44.1 kHz, 0.26 s, peak -3 dBFS |

## Freesound: the one-shots and the gallop

CC0 1.0 (public domain) from freesound.org; no attribution required. Each is the sound page's public high-quality preview (`<id>_<user>-hq.mp3`, 128 kbps MP3, no login), which is not committed. `python3 tools/audio/unit_cuts.py SOURCE_DIR assets/audio/units` cuts all seven from a folder of those previews (its tables name each cut's place, length and level): mono 44.1 kHz.

| File | Cut from the preview | Author | Source |
|---|---|---|---|
| march_gallop.wav | several horses galloping: one repeat of the recording (12.7 s, seamless), its hiss and rumble taken down, -20 LUFS | craigsmith | https://freesound.org/people/craigsmith/sounds/437104/ |
| impact_clash_1.wav | a sword clash, 1.2 s | spycrah | https://freesound.org/people/spycrah/sounds/471095/ |
| impact_clash_2.wav | a blow caught on a shield, 0.38 s, peak -3 dBFS | nekoninja | https://freesound.org/people/nekoninja/sounds/370203/ |
| swing_whoosh.wav | a short swish of air, 0.24 s, peak -3 dBFS | Qvantor | https://freesound.org/people/Qvantor/sounds/877976/ |
| volley_shot.wav | a bow's release, 0.5 s | Ali_6868 | https://freesound.org/people/Ali_6868/sounds/384918/ |
| volley_arrow.wav | an arrow into wood, 0.4 s | JoeDinesSound | https://freesound.org/people/JoeDinesSound/sounds/534956/ |
| garrison_equip.wav | armour: two light clinks at 0.10 / 0.14 s and the clank at 0.25 s (balance `map3d_unit_settle_hit_s`), 0.76 s, -20 LUFS | lukabea | https://freesound.org/people/lukabea/sounds/707667/ |

## Soundza, *Game SFX Starter* (free for commercial use, no attribution, https://soundza.com/license; a game's repository may hold them, a public one too, beside the note `SOUNDZA-LICENSE.txt`; no one may use them apart from the game)

The pack stays git-ignored in `addons/soundza_game_sfx_starter/`; only mixes are committed: the bite in `impact_hit_1..5.wav` (above) and the march loops below. Each loop is many walkers laid over each other from the pack's single `footsteps/` steps by `tools/audio/march_loop.py` (its `LOOPS` names the clips and where each step is cut): mono 44.1 kHz, 13.3 s, seamless, -20 LUFS. Remake them with `python3 tools/audio/march_loop.py addons/soundza_game_sfx_starter/footsteps assets/audio/units`.

| Loop | Ground | Cut from |
|---|---|---|
| march_road.wav | a road or trail | footstep_on_dirt_and_gravel, hiking_boot_footsteps_on_gravel |
| march_grass.wav | meadow, the woods' floor | soft_footstep_on_grass, grass_footsteps, running_footsteps_on_grass |
| march_earth.wav | bare soil, sand, crops | soil_steps, soft_footsteps |
| march_rock.wav | rock, scree, ridges, upland, a stone bridge | hiking_boot_footsteps_on_stone |
| march_mud.wav | wet or muddy ground, a ford | mud_steps_5, wet_footstep_1 |
| march_snow.wav | lying snow | footstep_in_snow |

The loops play through their `.import` (`edit/loop_mode=2`, QOA); the settle sound does not loop. `unit_sounds.tres` maps each arm to its march loop: every arm on foot and the gun crews to `foot_sounds.tres`, a table of loops by the ground trodden (`Map3DDustGround.tread_at`), cavalry and the royal piece to the gallop. `settle_sounds.tres` maps an arm to the sound it settles into GARRISON with: the infantry's Equip. The chainmail single step (384890) is kept in `source/` unused. `impact_sounds.tres` maps a duel blow's kind to an `AudioStreamRandomizer` over its cuts (pitch ×1.08, ±1.5 dB): `BLOCK` the two clashes, `HIT` the five hits (Map3DUnitSound.play_impacts). `SWING` is the one whoosh (same spread), sounded on the striker before the blow (Map3DUnitSound.play_swings). `volley_sounds.tres` maps the arrow rain's `SHOT` (a release) and `ARROW` (a landing) to a randomizer over its cut (Map3DUnitSound.play_points).

The sounds of a charge are made by `python3 tools/audio/charge_mix.py assets/audio/units/march_gallop.wav SOUNDZA_DIR assets/audio/battle/duel_cheer.wav assets/audio/battle/parley_horn.wav assets/audio/units/impact_clash_2.wav assets/audio/units`: mono 44.1 kHz. Remake them when `march_gallop.wav` changes; `impact_sounds.tres` (`SHOCK`, `TRAMPLE`) and `charge_sounds.tres` hold them.

| File | Cut from |
|---|---|
| charge_gallop.wav | `march_gallop.wav` (above, craigsmith) laid over itself seven times round its own circle: a herd, 12.7 s, seamless, -18.3 LUFS |
| charge_trample_1.wav | deep_punch_impact, body_fall_impact, metal_armor_clank |
| charge_trample_2.wav | slam_1, thud_fall, short_metallic_impact_hit |
| charge_trample_3.wav | deep_punch_thud, body_fall_impact, break_crack_door |
| charge_trample_4.wav | dull_thud_impact, thud_fall, metal_armor_clank |
| charge_horn.wav | one long low note: a blast of `assets/audio/battle/parley_horn.wav` (Artiom_Constantinov, `assets/audio/battle/SOURCES.md`) played slower, driven a little, with the field's echo |
| charge_shock.wav | slam_1, deep_punch_impact, break_crack_door, body_fall_impact, and `impact_clash_2.wav` (above) |
| charge_roar.wav | the first 2.6 s of `assets/audio/battle/duel_cheer.wav` (WelvynZPorterSamples, `assets/audio/battle/SOURCES.md`), faded out |
