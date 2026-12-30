# Time and controls

The running clock, its speeds, what stops it, mouse and keys, and saving. What the windows look like is [screens](../screens/README.md); how many battles stop to ask is **BAT-3** in [battles](../battle/README.md#questions).

**As built:** [GAME_RULES.md](../../GAME_RULES.md), "Time" and "The start of a battle"; [how_to_play.md](../../how_to_play.md), "Time", "The map", "Other keys". **Data:** the `time_*` rows of `data/screens/ui/balance.csv`.

## Why it is there

> *Not said yet: **TIME-1**.*

## What the player should feel

> *Not said yet: **TIME-1**. How long a reign should last at the desk: **GAME-3**.*

## Once, from beginning to end

> *Not said yet. The answers to **TIME-1** and **GAME-3** begin `play.md`.*

## Wanted, and not wanted

- **The great events of the main story open by themselves.** Nobody has to find them. *Said, [#1633](https://github.com/rebelliongamestudio/game_design/issues/1633): 「不再少，并且每一年的主线剧情大事要强行自动弹出。」*
- **That means every event of the main story**, not only the great ones. The clock stands until it is answered, then goes on as it was. *Chosen, #1633, "Decided by Samuel".*
- **Small events that are not the main story wait to be clicked.** *Chosen, #1633.* One that is still unheard makes room for the story's, and comes again later. *Agreed, #1633, "Status".*
- **What the last answer brought can be read first.** The next event of the story waits up to 20 seconds, or less when the player moves on. *Agreed, #1633, "Status".*
- **When a meeting with the enemy shows its window, a click on it does not leave the game paused.** Which meetings show it is the next line. *Said early, [#459](https://github.com/rebelliongamestudio/game_design/pull/459): 「对峙界面照常弹出，点击后不要暂停游戏」.*
- **Not every meeting stops the clock**: only the first of a struggle, or one with bad odds. The others go to the log. *Agreed, [#1796](https://github.com/rebelliongamestudio/game_design/issues/1796#issuecomment-8140749139): 「都按建议」.*
- **Every page that is open stops the clock**; closing it puts back what was. *Chosen, [#2066](https://github.com/rebelliongamestudio/game_design/issues/2066#issuecomment-8211557071), TIME-3. Not built yet for the laws, the letters, LEARNING, the CHRONICLE and THE BOOKS.*
- **After a scene of the story or a meeting with the enemy the clock runs on by itself. After bad news it stands until the player goes on.** *Chosen, [#2066](https://github.com/rebelliongamestudio/game_design/issues/2066#issuecomment-8211557071), TIME-4.*
- **A pause is seen.** Everything that moves on the map freezes, the wind and the idle soldiers too. A faint compass appears over the map, slows to a stop as it fades, and stays as a very faint layer with a pause sign in its middle. *Said, [#2066](https://github.com/rebelliongamestudio/game_design/issues/2066#issuecomment-8211557071): 「我希望游戏时间暂停的话，所有动画全部冻结，包括风，士兵待机全部冻结，整个游戏地图画面出现一个淡淡的逐步透明的罗盘缓缓暂停的动画，最后定格在非常淡的一层罗盘，中间是一个暂停的形状」. Built, [#2272](https://github.com/rebelliongamestudio/game_design/issues/2272).* The compass is a star of long, fine points. *Chosen, [#2291](https://github.com/rebelliongamestudio/game_design/pull/2291): 「用星芒」.*
- **A window does not open over a scene that is still open.** *Agreed, #1796.*
- **The word that the enemy has crossed the border does not stop the clock.** *Chosen, [#1359](https://github.com/rebelliongamestudio/game_design/issues/1359#issuecomment-8065811326).*

## How to tell it is done well

- The game does not freeze when many battles are fought at once. *Said early, as a fault he met, [#472](https://github.com/rebelliongamestudio/game_design/pull/472): 「玩游戏到第三十天混战一多怎么卡死了」.*

> *Whether today's stops are too many, he judges after playing a whole reign himself ([#1770](https://github.com/rebelliongamestudio/game_design/issues/1770): 「我先玩」; [#1988](https://github.com/rebelliongamestudio/game_design/issues/1988)).*

## Pages

All the pages this module should have in the end, in the order to write them. First is `stops.md`: most of what has been said is about it, and every new window needs it.

| Page | The question it answers | Now |
|---|---|---|
| `stops.md` | What may stop the clock, what may not, and does it run on by itself afterwards? | not yet; what is said above is enough to begin |
| `play.md` | What is one quiet month like at the desk, and what is one month of war? | not yet; begins with TIME-1, GAME-3 |
| `pace.md` | How long does a day, a month, a reign take, and what fills the days when nobody asks anything? | not yet; begins with GAME-3 |
| `hand.md` | What does each click, drag and key do, and what may the player do while time runs? | not yet; begins with TIME-2 |
| `saving.md` | What can a player undo by loading, and what does he lose when the game closes? | not yet; begins with TIME-5 |

## Questions

Most important first. A letter is enough for an answer; so are "I don't mind" and "choose for me and show me".

1. **TIME-1** The clock runs and nobody asks anything. What should the player be doing?
   A: watching the map live. B: reading and preparing the next step. C: there should hardly be such a time; something always comes.
   *It decides whether quiet days are filled, shortened or left alone. In one reign played by hand nothing was to be decided from day 5 to day 17 ([#1991](https://github.com/rebelliongamestudio/game_design/issues/1991)); a new story for the first month answers that month only.*
2. **TIME-2** Must the player pause before he can order a march?
   A: yes, as today. B: no, he may order at any time. C: he need not, the game pauses by itself while he plans.
   *Today the row is grey while the clock runs, yet a law can be decreed. No reason for the difference is written down.*
3. **TIME-5** What should saving be?
   A: one save, by the player's own hand, as today. B: several saves, and the game also saves by itself. C: one save that the game writes by itself, so that decisions stand.
   *It decides whether a player can try a choice again. With one save written by hand, whoever forgets loses the reign when the game closes unexpectedly.*
