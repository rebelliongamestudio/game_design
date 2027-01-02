# The map

The realm in three dimensions: what it must tell, and how land, towns, men, camps, weather and names look from far and near. How a battle is drawn is [battles](../battle/README.md); what the king knows of an enemy is [intelligence](../intelligence/README.md); what a click opens is [screens](../screens/README.md).

**As built:** [GAME_RULES.md](../../GAME_RULES.md), "Armies on the map", "Weather", "Height and the land"; [how_to_play.md](../../how_to_play.md), "The map"; [MAP3D.md](../../../architecture/MAP3D.md). **What looks right:** [ART_DIRECTION.md](../../ART_DIRECTION.md). Its rulings are not repeated here. **Data:** `data/screens/map3d/`, `data/world/`, `data/maps/`.

## Why it is there

> *Not said yet: **MAP-1**.*

## What the player should feel

> *Not said yet: **MAP-1**.*

## Once, from beginning to end

> *Not said yet. The answers to **MAP-1** and **MAP-2** begin `play.md`.*

## Wanted, and not wanted

- **The whole map first**, before any column. *Said early, [#403](https://github.com/rebelliongamestudio/game_design/pull/403): 「要显示出整个一个大地图」.*
- **From far away the king's capital and realm stand out**: the capital's name more strongly, a faint bright rim round the realm. *Said early, [#47](https://github.com/rebelliongamestudio/game_design/pull/47): 「远景时让国都名字更突出，王国疆域加一圈淡淡的亮边」.*
- **Men come before houses and trees.** Where they overlap, the man is seen whole. *Said early, [#454](https://github.com/rebelliongamestudio/game_design/pull/454): 「人物和建筑重叠时，人物应该完全覆盖建筑之上，同理，人物遇上植被也是，显示人物优先」.*
- **A unit always has the same number of men**, in a battle and outside it; only the camp below has fewer. *Said, [#1520](https://github.com/rebelliongamestudio/game_design/issues/1520): 「我的意思是一直保持原有的兵人数量。战斗和非战斗的兵人数量一致，不要压缩」.*
- **A camp is a sign, not a place in true proportion**: three sizes, three to six small men who rest and train, a moving mark while it is built or taken down. *Said, [#1896](https://github.com/rebelliongamestudio/game_design/issues/1896): 「兵营同样只是一个概念，不需要真实比例。」*
- **A siege and life in camp are seen**: the army round the town ([how it stands](../siege/README.md)), ladders and engines, the breach, the mine's mouth, men at their fires, smoke, winter quarters. All of it for the prologue. *Said, [#1896](https://github.com/rebelliongamestudio/game_design/issues/1896#issuecomment-8173025172): 「全都做」. Not built yet ([#1336](https://github.com/rebelliongamestudio/game_design/issues/1336)).*
- **From far away an army's mark says which arm it is and whose**, and looks finished. *Asked for by him, as reported in [#2050](https://github.com/rebelliongamestudio/game_design/issues/2050); in the game since [#2052](https://github.com/rebelliongamestudio/game_design/pull/2052).*
- **A town the enemy has occupied flies the occupier's flag**, from the day it falls until it is won back. *Said, [#2130](https://github.com/rebelliongamestudio/game_design/issues/2130#issuecomment-8202437750): 「挂占领者的旗」.*
- **Town walls catch the eye.** *Said early, [#69](https://github.com/rebelliongamestudio/game_design/pull/69): 「城墙加厚一倍，并加高一点，更加显眼」.*
- **No name or note that gives away the machine that made the map.** *Said, as reported in [#1599](https://github.com/rebelliongamestudio/game_design/issues/1599).*
- **Shade and coats as they are now.** *Agreed, [#1743](https://github.com/rebelliongamestudio/game_design/issues/1743#issuecomment-8113406660): 「都合并」, to the shade of #1723 and deeper coats for every realm.*

## How to tell it is done well

- Marching men do not float over a slope, and do not slide. *Said early, as faults he met, [#41](https://github.com/rebelliongamestudio/game_design/pull/41): 「走在斜坡上飘」; [#451](https://github.com/rebelliongamestudio/game_design/pull/451): 「有的时候有兵人滑步平移的问题」.*

> *What a player must be able to read off the map is not said yet: **MAP-2**.*

## Pages

All the pages this module should have in the end, in the order to write them. First is `at-a-glance.md`: a drawing can only be judged by what it has to tell.

| Page | The question it answers | Now |
|---|---|---|
| `at-a-glance.md` | What must the player read off the map at each height, without a click? | not yet; begins with MAP-1, MAP-2 |
| `camps-and-sieges.md` | How does the player see that men live here, or that a town is being taken? | not yet; what is said above is enough to begin |
| `names.md` | What is written on the map, from which height, and in which manner are places named? | not yet; begins with MAP-3, MAP-4 |
| `the-land-remembers.md` | Which deeds of the king and of the war can be seen in the land afterwards? | not yet; begins with MAP-5 |
| `seasons-and-weather.md` | What do a winter, a wet spring and a blizzard change for the eye and for the plan? | not yet; begins with MAP-6 |
| `towns.md` | How does the player tell a rich town from a poor one, a strong from a weak? | not yet; the look is begun in [ART_DIRECTION.md](../../ART_DIRECTION.md), "Towns and buildings" |
| `play.md` | What does a player do on the map in one evening, from the far view to a single gate? | not yet; begins with MAP-1 |

## Questions

Most important first. A letter is enough for an answer; so are "I don't mind" and "choose for me and show me".

1. **MAP-1** What is the map for, above all?
   A: a table to plan on; reading it quickly beats beauty. B: a living country one likes to look at. C: proof that his deeds matter: he sees his realm change.
   *When a mark, a name or a house stands in the way of another, this says which one gives way.*
2. **MAP-2** The player looks at the map for ten seconds and clicks nothing. What must he know then? Choose as many as you like.
   A: where every army stands, and whose. B: which land is whose. C: which towns are in trouble: besieged, hungry, in unrest. D: what has changed since he last looked.
   *Whatever is not on the list may stay in the cards.*
3. **MAP-3** Should the names of towns be written on the map?
   A: yes, all of them from a certain height on. B: only those that matter now: chosen, threatened, in a letter. C: no, only on the cards, as today.
   *Today only the kingdoms and the king's capital are lettered, and only from far away. Letters and orders name towns that the player then has to find.*
4. **MAP-4** Every people now names its places in its own manner: English for the player's realm, French, German, Norse, Dutch, Slavic and steppe names for the others. The Chinese game shows them in Latin letters too. Should that change?
   A: no. B: the manner stays, but Chinese characters in the Chinese game. C: another manner; say which.
   *The plan said that the manner needs your word first ([#1599](https://github.com/rebelliongamestudio/game_design/issues/1599)). It was built, and no answer of yours is written there.*
5. **MAP-5** The king builds a granary, or a town goes hungry. Is it seen on the map?
   A: yes, whatever he pays for or suffers should be seen. B: only the great things: walls, fires, land laid waste. C: no, the cards tell it.
   *A wall he pays for grows before his eyes; a granary he pays for changes nothing on the map.*
6. **MAP-6** What should seasons and weather be for?
   A: they change plans, and the player looks before he marches. B: they are mood. C: the seasons should be seen in the land itself, green, golden, bare, whatever the weather does.
   *Today weather slows marches and riders and makes spying harder. Snow and mud come with the weather of the day; the land has no look of its own for a season.*
