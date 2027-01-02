# Sound

Music, the sounds of the map and its battles, and the sounds of the interface. What a battle must show and let hear in each phase belongs to [battles](../battle/README.md).

**As built:** [UI.md](../../../architecture/UI.md), "The score". **Data:** `data/screens/ui/music_cues.csv` and `music_pieces.csv`; the files and where they come from are in `assets/audio/`.

## Why it is there

> *Not said yet: **SND-1**.*

## What the player should feel

> *Not said yet: **SND-1**.*

## Once, from beginning to end

> *Not said yet: **SND-1**, **SND-2**.*

## Wanted, and not wanted

- **The player hears what he touches**: a unit, a person, a button, a scroll. *Asked for by him, as reported in [#2049](https://github.com/rebelliongamestudio/game_design/issues/2049). In the game since [#2056](https://github.com/rebelliongamestudio/game_design/pull/2056); he has not judged it by ear yet.*
- **Many men fighting sound like many men.** *Said early, [#456](https://github.com/rebelliongamestudio/game_design/pull/456): 「为什么一堆兵人战斗我听到的声音就像两个人战斗」.*
- **A blow is heard when it is seen to land.** *Said, #456: 「击中的音效要和人物动作配合」.*
- **Horse, foot, strikes, bows and hits each have their sound.** *Said early, [#437](https://github.com/rebelliongamestudio/game_design/pull/437): 「包括骑兵，步兵，攻击，射箭，被击中等的声音，请应用到游戏中去」; [#438](https://github.com/rebelliongamestudio/game_design/pull/438): 「射箭和箭命中的声音也接进去」.*
- **No echo of a hall on men who march in the open.** *Said early, [#463](https://github.com/rebelliongamestudio/game_design/pull/463): 「有很大很明显回音，请抹去」.*

## How to tell it is done well

> *Not said yet. The answers to **SND-1** and **SND-2** give the measure.*

## Pages

All the pages this module should have in the end, in the order to write them. First is `touch.md`: those sounds are in the game and wait to be judged.

| Page | The question it answers | Now |
|---|---|---|
| `touch.md` | What answers the player's hand with a sound, and what stays silent? | not yet; what is said above is enough to begin |
| `music.md` | When does music play, what does it say that the picture does not, and when is it silent? | not yet; begins with SND-1, SND-2 |
| `world.md` | What does the realm sound like when nobody fights: towns, weather, people? | not yet; begins with SND-3 |

## Questions

Most important first. A letter is enough for an answer; so are "I don't mind" and "choose for me and show me".

1. **SND-1** What should the sound do for the game?
   A: carry the feeling of the story: grief, hunger, dread. B: tell the player what is happening before he sees it. C: stay in the background, so that one can play for hours.
   *It decides how loud, how often and how noticeable everything is.*
2. **SND-2** The player governs in peace. How much music does he hear?
   A: nearly always, softly. B: a piece now and then, with long silence between. C: almost none; music comes when something happens.
   *Today a piece of two and a half minutes is followed by one to one and a half minutes of silence. The table calls the length of the rest a first guess.*
3. **SND-3** Should the land have sounds of its own: wind, rain, a market, bells?
   A: yes, when the camera is near. B: yes, softly at every height. C: no, music and men are enough.
   *Today only soldiers and battles are heard on the map. No document says whether the quiet of the towns is meant.*
4. **SND-4** Do the pieces of music now in the game stand?
   A: yes, all. B: some; you name them. C: you want to hear them once more in play.
   *They are "picked" in [#1933](https://github.com/rebelliongamestudio/game_design/issues/1933), and it does not say by whom. More pieces are to be made in the same manner.*
