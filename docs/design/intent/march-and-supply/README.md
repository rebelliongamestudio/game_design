# Marching and supply

How an army gets somewhere and what it eats on the way: roads, loads, supply lines, hunger, living off the land, and hunger as a weapon. What the enemy wants is [the enemy](../enemy/README.md); camps are [armies](../armies/README.md); who gets the harvest is [the economy](../economy/README.md).

**As built:** [GAME_RULES.md](../../GAME_RULES.md), "The march" and "Supply, hunger and conduct". **Data:** `data/army/`, and the enemy's side in `data/battle/`.

## Why it is there

- **A war can be won by hunger alone**, more slowly and with more harm to one's own land than by a battle. *Said, [#1757](https://github.com/rebelliongamestudio/game_design/issues/1757), "Decided by Samuel". What "won" means: **SUP-2**.*

## What the player should feel

> *Not said yet: **SUP-1**.*

## Once, from beginning to end

> *Not said yet: **SUP-2**. The answer begins `play.md`.*

## Wanted, and not wanted

**Marching**

- **The player asks for the place first, then for the load.** Once the end of the march is set, the game asks how much food to take and says how many days it lasts. He can add points on the way and bend the line with the mouse. *Said early, [the design of the waypoints](https://github.com/rebelliongamestudio/game_design/blob/5eda242017156bea5af03e9de4a2341a9adb2040/docs/superpowers/specs/2026-10-07-march-waypoints-design.md), items 7, 9 and 10.*
- **An army goes round a slope that is too steep, by the shortest way.** *Said early, [the design of the slopes](https://github.com/rebelliongamestudio/game_design/blob/5eda242017156bea5af03e9de4a2341a9adb2040/docs/superpowers/specs/2026-10-10-march-slope-detour-design.md): 「如果山坡斜度超过一定限制，军队必须走最近的绕道」*
- **The ground sets the pace**: with a road or without one, faster or slower. *Said early, [the design of the places](https://github.com/rebelliongamestudio/game_design/blob/5eda242017156bea5af03e9de4a2341a9adb2040/docs/superpowers/specs/2026-10-06-army-location-and-town-defence-design.md): 「根据地形/有路没路区分快慢加成」*

**Feeding the crown's men**

- **An army carries at most 30 days of food, and the player decides how much before it leaves.** *Said early, [the design of supply](https://github.com/rebelliongamestudio/game_design/blob/5eda242017156bea5af03e9de4a2341a9adb2040/docs/superpowers/specs/2026-10-07-army-supply-lines-design.md), item 1.*
- **A town he names feeds it by the roads**, day by day and for gold; a faint line shows it, until an enemy army cuts it. *Said early, the design of supply, items 2 and 3.*
- **Under five days of food, men lose heart.** *Said early, item 7: 「军队补给低于5天则会影响士气」. Later: a regiment that ate its fill that day does not. Agreed, [#1730](https://github.com/rebelliongamestudio/game_design/pull/1730): 「都按建议」*
- **The load he orders is what arrives.** *Agreed with it, #1730.*
- **In its own land an army draws food from the towns it passes, by itself, and the map shows it.** *Said, [#1782](https://github.com/rebelliongamestudio/game_design/issues/1782): 「自动领粮，相应动画逻辑要有」*
- **News of supply matters and belongs in the letters.** *Said early, the design of supply, item 6: 「军队补给信息很重要，要反映在missive上」. How much of it: **SUP-6**.*

**Hungry men**

- **In enemy land they take food, and in need they do so without the king's leave**; it feeds and cheers them, and it has a price. **At home they desert.** *Said early, [the design of foraging](https://github.com/rebelliongamestudio/game_design/blob/5eda242017156bea5af03e9de4a2341a9adb2040/docs/superpowers/specs/2026-10-10-foraging-and-desertion-design.md); the price was chosen there from a proposal: training, stripped land, men hurt, the king's name.*

**Hunger as a weapon**

- **Supplies travel in trains seen on the map, for both sides**, which can be escorted, taken and burned. The enemy's road came first; the trains are next and not built. *Said, #1757.*
- **One kind of goods, no second kind of food.** *Said, #1757.*
- **The enemy lives by a road from his camp, and starves by steps when it is cut; the player can burn the camp or lay a province of his own waste.** *Agreed, [#1777](https://github.com/rebelliongamestudio/game_design/issues/1777).*

## How to tell it is done well

> *Not said yet: **SUP-1**, **SUP-2**. Measured so far: a host whose road stays cut went home after 50 to 55 days in 10 of 12 played games ([#1777](https://github.com/rebelliongamestudio/game_design/issues/1777), "Status").*

## Pages

All the pages this module should have in the end, in the order to write them. Next is `trains.md`: it is the next thing to be built, and has no "what if" yet.

| Page | The question it answers | Now |
|---|---|---|
| `trains.md` | A wagon train is on the road: what can the player do for it, and what can happen to it? | not yet; begins with SUP-3 |
| `play.md` | What is a war won by hunger like, from the first cut road to the enemy's going home? | not yet; begins with SUP-2 |
| `feeding.md` | What must the player think of to keep an army fed, and what happens by itself? | not yet; what is said above is enough to begin |
| `hungry-men.md` | What do the player's own men do when the food runs out, and whose fault is it? | not yet; begins with SUP-4 |
| `scorched-land.md` | When would a king burn his own land, and who never forgives him? | not yet; begins with SUP-5 |
| `marching.md` | What makes a road worth choosing over another? | not yet; what is said above is enough to begin |
| `food-news.md` | What must a player be told about food, and when? | not yet; begins with SUP-6 |

## Questions

Most important first. A letter is enough for an answer; so are "I don't mind" and "choose for me and show me".

1. **SUP-1** What should food be to the player for most of a war?
   A: a plan he makes before he marches, and then forgets if it was good. B: a front he watches and guards all the time. C: mainly a weapon against the enemy; his own men should seldom need his care.
   *Each answer builds the trains differently. In the trial of the king's sieges his men were hungry on 58 days of 100, after the load had been mended ([#1724](https://github.com/rebelliongamestudio/game_design/issues/1724#issuecomment-8110185839)).*
2. **SUP-2** A war is won by hunger. What has happened at the moment it is won?
   A: the host has gone home, and comes again after a season, as today. B: it is starved out and does not come again. C: its king asks for peace.
   *You decided that hunger alone can win. Today a starved host counts as a beaten one: it comes again, at most twice ([#1562](https://github.com/rebelliongamestudio/game_design/issues/1562)).*
3. **SUP-3** Wagon trains on the map: how much of it is the player's hand?
   A: he sends a regiment with a train and picks which enemy train to strike. B: he guards or cuts a stretch of road, and the trains take care of themselves. C: he only sees them; how his regiments stand decides.
   *This is the next step of #1757. The first adds orders for every train, the last adds none.*
4. **SUP-4** An army is cut off in the enemy's land and the food is gone. What should its king still be able to do?
   A: nothing but fight his way out; he was warned. B: live off that land at a price, long enough to finish what he came for. C: take a town and live from its stores.
   *Today it is A with a little of B. A town he takes gives his army nothing to eat until it is his for good, while a town the enemy takes feeds the enemy ([GAME_RULES.md](../../GAME_RULES.md), "A siege" and "A town the enemy has taken").*
5. **SUP-5** Burning one's own land: how heavy a step is it?
   A: a last resort, once in a reign, that people speak of for years. B: a hard but ordinary move of war. C: I don't mind, as long as it works.
   *Today it costs some goodwill at once, and the land is whole again in ten months. Whether it wins a war sooner has not been measured (#1777).*
6. **SUP-6** When should food stop the clock?
   A: never; letters are enough. B: when a regiment has nothing left. C: some days before, while something can still be done.
   *You asked for this news in the letters. At one time 17 of the first 32 letters were about supply ([#1268](https://github.com/rebelliongamestudio/game_design/issues/1268)); since then they are gathered. The clock does not stop when the first men desert, and at the fastest speed an army was lost before its letter was opened ([#1789](https://github.com/rebelliongamestudio/game_design/issues/1789)).*
