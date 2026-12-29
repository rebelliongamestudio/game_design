# Screens

What the player looks at besides the map: the top bar, the facts on the left and the people on the right, the letters, the LEDGER, the WAR ROOM, the books, the menus, and how all of it looks. The map itself is [the map](../map/README.md); what is said on the talk sheet is [people and talk](../people-and-talk/README.md); which page holds the clock is **TIME-3** in [time and controls](../time-and-controls/README.md#questions).

**As built:** [how_to_play.md](../../how_to_play.md), "The screen" and "The tabs"; [GAME_RULES.md](../../GAME_RULES.md), "The screens" and "Letters and the news bar"; [REFERENCE_BOOK.md](../../REFERENCE_BOOK.md). **What looks right:** [ART_DIRECTION.md](../../ART_DIRECTION.md), "The table and its objects" and "Words and information". **Data:** `data/screens/`.

## Why it is there

> *Not said yet: **SCR-1**.*

## What the player should feel

- **It must not read as made by a machine.** Real materials: paper that looks like paper, a talk box with a border, bookmarks of good cloth. *Said, as reported in [#1435](https://github.com/rebelliongamestudio/game_design/issues/1435) and [#760](https://github.com/rebelliongamestudio/game_design/issues/760). The rulings that came of it stand in ART_DIRECTION.md.*

> *What the desk as a whole should feel like is not said yet: **SCR-1**.*

## Once, from beginning to end

> *Not said yet: **SCR-2**. The answer becomes `play.md`.*

## Wanted, and not wanted

- **On entering the game the whole map is seen.** The column on the left is hidden and shows what the player clicks. *Said early, [#403](https://github.com/rebelliongamestudio/game_design/pull/403): 「进入游戏后，左边的信息栏隐藏不要显示，要显示出整个一个大地图。然后信息栏根据玩家点选的内容显示出来」.*
- **An army's card has the army's name as its title.** *Said early, [#411](https://github.com/rebelliongamestudio/game_design/pull/411): 「选中军团时把军团名做成卡片标题」.*
- **The person who speaks stands outside the text box, above it**, and changes face and pose with what happens. *Said, as reported in #760.* The box has a border of tooled leather and leaves the map in sight round it. *Chosen, #1435.*
- **A long scene shows that it goes on.** *Agreed, [#1829](https://github.com/rebelliongamestudio/game_design/pull/1829): 「都按建议」.*
- **What is not ready is not shown in the LEDGER**, not even as a hint. *Said, [#1621](https://github.com/rebelliongamestudio/game_design/issues/1621): 「没做好的卡片先隐藏」.*
- **A click in the LEDGER lights everything the thing comes from and goes to, but not its neighbours of the same kind.** *Said early, [#35](https://github.com/rebelliongamestudio/game_design/pull/35): 「点击node后还是应该完全显示所有上下游，但是如果上游node连接了其他同类node（siblings），则不应该显示siblings。」*
- **A book to look things up in.** An entry gives the rule in plain words first, then a line or two from a book of the game's world. *Chosen, [#1684](https://github.com/rebelliongamestudio/game_design/issues/1684); the tone agreed, [#1755](https://github.com/rebelliongamestudio/game_design/pull/1755): 「可以，写其余三十条」.*
- **Learning has its own bookmark beside LAWS**, drawn as one tree with two branches; later steps are not shown. *Agreed, [#1638](https://github.com/rebelliongamestudio/game_design/issues/1638#issuecomment-8116444274): 「按草图」.*
- **The chapter's cards are shown without a picture for now.** *Said, [#1767](https://github.com/rebelliongamestudio/game_design/issues/1767): 「先不带图显示」.*

## How to tell it is done well

> *Not said yet. The answers to **SCR-1** and **SCR-2** give the measure.*

## Pages

All the pages this module should have in the end, in the order to write them. First is `play.md`: there are a dozen screens, and nothing says how they belong together.

| Page | The question it answers | Now |
|---|---|---|
| `play.md` | What does the player open in one ordinary month, in which order, and why? | not yet; begins with SCR-1, SCR-2 |
| `at-a-glance.md` | What must the player know without opening anything? | not yet; begins with SCR-6 |
| `war-room.md` | What does the player do at this table that he cannot do on the map? | not yet; begins with SCR-3 |
| `ledger.md` | Which question does the player bring to the LEDGER, and how fast does it answer? | not yet; what is said above is enough to begin; then SCR-4 |
| `cards.md` | What does the card of a town, a manor, an army or a house say first, and what only when asked? | not yet; begins with SCR-6 |
| `books.md` | When does a player look a word up, and what does he find? | not yet; what is said above is enough to begin |
| `menus.md` | What does the player meet before the first page and after the last: title, settings, cards, the end? | not yet; the cards wait for their pictures ([#1767](https://github.com/rebelliongamestudio/game_design/issues/1767)) |

## Questions

Most important first. A letter is enough for an answer; so are "I don't mind" and "choose for me and show me".

1. **SCR-1** In an evening of play, what should the player look at most?
   A: the map; everything else is opened briefly. B: the people; the map is what they talk about. C: the desk: letters, books and plans, like a king at work.
   *It decides what lies open, what is folded away, and where new work goes. No line says it.*
2. **SCR-2** Tell one ordinary month of peace at the desk. What does the player open, and what does he leave shut?
   *There are eleven bookmarks, and two columns besides. A page that is not in your telling may be too many, or badly placed.*
3. **SCR-3** What is the WAR ROOM for?
   A: planning a whole campaign before anything is ordered. B: overview and beauty; orders are given on the map. C: it should go, or become part of the map.
   *A siege could once be ordered only there; since then the map offers it as well ([#1786](https://github.com/rebelliongamestudio/game_design/issues/1786), [#1886](https://github.com/rebelliongamestudio/game_design/pull/1886)). What only this room can do is not written down.*
4. **SCR-4** Who opens the LEDGER, and when?
   A: everybody, whenever a figure moves and he wants to know why. B: the curious, now and then. C: it is a showpiece; the cards explain enough.
   *It also decides whether factions and enemy armies get their stars there, which was left to you in [#1621](https://github.com/rebelliongamestudio/game_design/issues/1621#issuecomment-8094999290).*
5. **SCR-5** What should come as a letter?
   A: only what wants an answer. B: everything worth keeping; what wants an answer stands out. C: as little as possible; people come and say it.
   *One lost reign had some 160 letters, and the one that said the war was lost lay among them ([#1767](https://github.com/rebelliongamestudio/game_design/issues/1767#issuecomment-8121967665)).*
6. **SCR-6** What must always be in view, without a click?
   A: the date and what the king owns, as today. B: also how the people feel and whether the enemy is in the land. C: less than today; he asks when he wants to know.
   *The left column is hidden until something is chosen, as you wanted. So unrest, for one, is not seen until the player looks for it.*
