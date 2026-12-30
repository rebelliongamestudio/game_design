# The score

Every piece was generated for this game on Comfy Cloud (cloud.comfy.org, a paid subscription) on 2026-12-29 and 2026-12-30, then cut, joined and levelled. Which is heard when: `data/screens/ui/music_cues.csv` and `music_pieces.csv`.

| File | Use | Model | Seed | Job |
|---|---|---|---|---|
| title.mp3 | the title | MiniMax Music 3 | 1450 | 45c96f8f-478e-4670-917b-617d5834a6f4 |
| lament.mp3 | the verse Corvin sings (C0-31F, C0-31G, C0-31C) | MiniMax Music 3 | 1450 | f85f0313-8a7c-48bc-b6ec-648bc11b7490 |
| hungry_year.mp3 | the lean year | ACE-Step 1.5 XL SFT | 1451 | 4379ff37-5cc0-4f2b-bbe5-209e0f8c1663 |
| governing.mp3 | governing the realm (the map), and by turns with the pieces of the lean year, the later years, the winters and the harvests | Sonilo Text to Music, a partner node | 1450 | 425acb28-5ee8-4355-b367-7a4cc1b6a0d4 |
| wind_rising.mp3 | the second year of the reign, by turns with governing.mp3 | Sonilo Text to Music, a partner node | 1490 | ef4fee56-876e-4b11-9a48-8ee2549275bf |
| long_winter.mp3 | every winter, by turns with governing.mp3 | Sonilo Text to Music, a partner node | 1491 | ef4fee56-876e-4b11-9a48-8ee2549275bf |
| reckoning.mp3 | the third year of the reign, by turns with governing.mp3 | Sonilo Text to Music, a partner node | 1492 | 954cbbfa-9a40-40ed-a6d5-3a91b019f017 |
| days_of_grain.mp3 | after the first harvest, where it was a good one, and in the two later autumns, by turns with governing.mp3 | Sonilo Text to Music, a partner node | 1493 | 954cbbfa-9a40-40ed-a6d5-3a91b019f017 |
| last_night.mp3 | Malvern's death, once the king has answered (C0-30) | Sonilo Text to Music, a partner node | 1494 | 755ed0cb-ac85-4ee2-933d-ed40f6fb9aee |
| brothers_part.mp3 | Duke Tomas in open revolt, and the deposition (C0-34's openings, C0-35) | Sonilo Text to Music, a partner node | 1495 | 6b4a02d2-aa25-45bc-aaa7-8db2363f56b6 |
| one_candle.mp3 | the brothers' peace, and the Duke alone (C0-36, C0-37) | Sonilo Text to Music, a partner node | 1496 | 6b4a02d2-aa25-45bc-aaa7-8db2363f56b6 |
| act_end.mp3 | the cards that end the first act and the chapter | cut from title.mp3 | | |
| council.ogg | under the talk with the ministers, without an end | Sonilo Text to Music, a partner node | 1451 | 465f3778-8b30-491c-a076-8f18f345bb8a |
| standoff.mp3 | the lines face each other before a battle | ACE-Step 1.5 XL SFT | 1450 | 3276ff5b-aaba-4fe6-8d4d-d970c1999345 |
| battle_push.mp3 | the battle, from the first round on | Sonilo Text to Music, a partner node | 1480 | 09459ace-b7e1-47fa-9909-bc223c4af641 |
| battle_call.mp3 | the same, by turns with it | Sonilo Text to Music, a partner node | 1481 | 09459ace-b7e1-47fa-9909-bc223c4af641 |
| battle_won.mp3, battle_won_dearly.mp3, battle_lost.mp3, battle_drawn.mp3 | the result of a battle opens | cut from battle_call.mp3 | | |

## Licences

- **MiniMax Music 3**: the MiniMax-Music3 community licence, read on 2026-12-29. It allows commercial use, and asks a commercial product to display "MiniMax-Music3" prominently on its user interface. **The game has no credits page yet: it needs one with that line before it is sold.**
- **ACE-Step 1.5 XL SFT**: MIT. Its model card (https://huggingface.co/ACE-Step/acestep-v15-xl-sft, read on 2026-12-29) says "Generated music can be used for commercial purposes", and that it was trained on licensed, royalty-free or public domain, and synthetic music. The repository of the weights holds no licence file of its own.
- **Sonilo Text to Music**: its page on the API (https://sonilo.com/help/licensing/can-my-apps-users-use-sonilo-api-audio-commercially, read on 2026-12-29) says that audio made through the Sonilo API can be used commercially in one's own product. These were made through Comfy Cloud's node; Comfy's page on its providers (read the same day) marks Sonilo as licensed for commercial use on Cloud. Its licensing page (https://sonilo.com/licensing) counts a game as "indie" under US$200,000 of revenue and funding in 12 months and wants a higher plan above it; ask Sonilo which holds here before the game is sold. The audio carries an inaudible watermark that must stay. It must not be registered with Content ID, and a release on streaming services needs Sonilo's agreement first.
- No maker warrants that what its model makes infringes nobody's rights. Steam asks a game to declare content made by AI.

## The lyrics

The words of the title are a Latin rendering of the lament's verse (*Suis manibus coronam deposuit, quadraginta gladii lumen tenuerunt*), written for this game. The lament sings that verse in English.

## How each was made from its take

The MP3 files are 44.1 kHz stereo at 192 kbps and play once through; the score sets the silence after them. `council.ogg` loops, and `loop_from_s` in `music_pieces.csv` is where it comes back to. **Do not encode it again**: it is cut at the exact sample where it joins itself, and another encoding makes the join click.

| File | From the take | Length | Level |
|---|---|---|---|
| title.mp3 | lengthened by joining it on its own low strokes | 2:28 | -17.8 LUFS, peak -2.2 dBFS |
| lament.mp3 | the song twice, joined on a stroke of its drum at 0:45 | 1:31 | -18.7 LUFS, peak -2.0 dBFS |
| hungry_year.mp3 | less bass, more middle; faded in and out | 2:23 | -19.3 LUFS, peak -4.0 dBFS |
| standoff.mp3 | the same; the strings of the right side turned back into phase with the left | 1:57 | -18.8 LUFS, peak -3.6 dBFS |
| governing.mp3 | the loud middle levelled, its own ending kept | 2:30 | -18.8 LUFS, peak -6.6 dBFS |
| wind_rising.mp3 | the loud middle levelled, its own ending kept | 2:30 | -19.1 LUFS, peak -8.5 dBFS |
| long_winter.mp3 | the same | 2:30 | -19.1 LUFS, peak -6.0 dBFS |
| reckoning.mp3 | the same | 2:30 | -19.1 LUFS, peak -7.0 dBFS |
| days_of_grain.mp3 | the same | 2:30 | -19.1 LUFS, peak -7.0 dBFS |
| last_night.mp3 | the loud middle levelled; its opening, to 0:23, then 0.9 s of silence and its own ending from 1:16 | 0:38 | -20.3 LUFS, peak -5.9 dBFS |
| brothers_part.mp3 | the loud middle levelled, its own ending kept | 2:00 | -19.0 LUFS, peak -5.1 dBFS |
| one_candle.mp3 | the loud middle levelled; its opening, the harp alone, to 0:40, then its own last chord from 1:17 | 0:53 | -19.0 LUFS, peak -5.9 dBFS |
| act_end.mp3 | the title from the low stroke at 1:59 to its end | 0:29 | -19.2 LUFS, peak -3.9 dBFS |
| council.ogg | the loud middle levelled, then joined to itself by a 6 s cross-fade | 2:23 | -18.5 LUFS, peak -6.1 dBFS |
| battle_push.mp3 | the lowest octave and what lies above 5 kHz held back; the end let down | 1:59 | -18.8 LUFS, peak -7.7 dBFS |
| battle_call.mp3 | the same | 1:59 | -18.8 LUFS, peak -4.5 dBFS |
| battle_won.mp3 | the close of battle_call.mp3, from 1:50 | 0:09 | -18.7 LUFS, peak -8.1 dBFS |
| battle_won_dearly.mp3 | battle_call.mp3 from 0:54, a hall's tail over the cut, one drum stroke after it | 0:10 | -20.3 LUFS, peak -5.2 dBFS |
| battle_lost.mp3 | battle_call.mp3 from 0:41, slowed until it lies three semitones lower; the tail and the stroke as above | 0:10 | -21.2 LUFS, peak -6.1 dBFS |
| battle_drawn.mp3 | battle_call.mp3 from 0:02, war drums alone; then the light stroke twice more, later and softer each time | 0:10 | -25 LUFS, peak -6 dBFS |
