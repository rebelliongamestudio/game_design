# Intelligence

What the king knows and how he comes to know it: sight, the last known place of an enemy, spies, rumours, and letters as news. What a character at court knows is [people and talk](../people-and-talk/README.md), and setting the Spymaster on one of them is [the council](../council/README.md); what the enemy means to do is [the enemy](../enemy/README.md).

**As built:** [GAME_RULES.md](../../GAME_RULES.md), "Sight, intelligence and the fog of knowledge". **Data:** `data/intel/`, `data/army/army_scouting.csv`.

## Why it is there, and what the player should feel

> *Not said yet: **INTEL-1**.*

## Once, from beginning to end

> *Not said yet: **INTEL-1**. The answer begins `play.md`.*

## Wanted, and not wanted

**Seeing**

- **An enemy is on the map while the crown's men or towns see him; after that a ghost stays**, at the place where he was last known. *Chosen early, [the design of sight](https://github.com/rebelliongamestudio/game_design/blob/5eda242017156bea5af03e9de4a2341a9adb2040/docs/superpowers/specs/2026-10-10-player-sight-and-ghosts-design.md): "sight + scouting ghosts".*
- **An army on the march looks ahead**, horse the farthest. What it finds is on the map and comes as a letter. *Said early, [the design of scouting](https://github.com/rebelliongamestudio/game_design/blob/5eda242017156bea5af03e9de4a2341a9adb2040/docs/superpowers/specs/2026-10-14-unit-clearance-and-scouting-design.md).*
- **His place, his arm and what he does are exact; his number is always an estimate**, even close by. *Said early, there.*
- **The map, the menus and the forecasts must not give away an enemy whom the king has not seen.** *Agreed early, [the design of the battle system](https://github.com/rebelliongamestudio/game_design/blob/5eda242017156bea5af03e9de4a2341a9adb2040/docs/superpowers/specs/2026-10-16-battle-system-design.md) §4.1.*

**Spies**

- **A spy can be sent to any place, from the ground or from a card.** *Said early, [the design of the letters](https://github.com/rebelliongamestudio/game_design/blob/5eda242017156bea5af03e9de4a2341a9adb2040/docs/superpowers/specs/2026-09-28-missive-board-and-spies-design.md).*
- **How good his report is hangs on the place**: worse abroad, behind walls and in bad weather. It decides how wide and how wrong the figures are. *Said early, there.*
- **When he arrives, the clock stops and his report opens.** *Said early, there.*

**Letters**

- **Four columns by how far a letter can be believed**: certain, very credible, worth considering, rumour. What the crown did itself is always certain. *Said early, there: 「补给出发，信使送到信息让军队出发，行动什么的，都是ground truth」*
- **Receipts and monthly reports never interrupt.** *Said early, there.*
- **A letter that has been seen is no longer new.** *Said early, there: 「玩家看过了信息就不算新的了」*
- **The Marshal says when the enemy is in the land**, without stopping the clock. *Chosen, [#1518](https://github.com/rebelliongamestudio/game_design/pull/1518): 「用这段」*

**Couriers**

- **One courier carries all that goes to the same place.** *Said early, [the design of the couriers](https://github.com/rebelliongamestudio/game_design/blob/5eda242017156bea5af03e9de4a2341a9adb2040/docs/superpowers/specs/2026-09-27-courier-core-design.md): 「如果信息传递的target是同一个object，只需要一个信使即可以传达多个信息」*
- **Couriers never run out.** They follow the roads; weather makes them slower and nothing else. *Said early, there.*

**Not wanted**

- **The page of a siege does not say how much food the town has.** *Agreed, [#1336](https://github.com/rebelliongamestudio/game_design/issues/1336#issuecomment-8173025700): 「照旧」*

## How to tell it is done well

> *Not said yet: **INTEL-1**, **INTEL-2**.*

## Pages

All the pages this module should have in the end, in the order to write them. Next is `spies.md`: its rules were said, and what is missing is the risk.

| Page | The question it answers | Now |
|---|---|---|
| `spies.md` | What does the player risk when he sends a spy, and what does he win? | not yet; begins with INTEL-2 |
| `play.md` | How does a king find out what is coming, from the first rumour to the first sight? | not yet; begins with INTEL-1, INTEL-4 |
| `sight.md` | What may the player know of an enemy, near, far and gone? | not yet; what is said above is enough to begin |
| `letters.md` | Which news must reach the player at once, and which may wait until he looks? | not yet; begins with SCR-5 in [screens](../screens/README.md#questions) |
| `couriers.md` | What can happen to a message on the road? | not yet; begins with INTEL-3 |

## Questions

Most important first. A letter is enough for an answer; so are "I don't mind" and "choose for me and show me".

1. **INTEL-1** Tell one time when the king did not know something, and it was good for the game. What should not knowing feel like?
   A: a threat; something is out there. B: a riddle; the pieces are there for him who puts them together. C: a price; whoever wants to know pays for it.
   *Everything here is about how much is hidden. Nothing says what hiding it is for.*
2. **INTEL-2** What can go wrong with a spy?
   A: his figures are off, and nothing worse, as today. B: he can be caught, and the other side learns that you are looking. C: he can be turned, and lie to you.
   *Today nobody can catch him or stop him; only his figures can be wide or wrong. So sending one costs a little gold and no thought.*
3. **INTEL-3** Letters and orders can be caught on the road: is it still wanted?
   A: yes, on both sides, by chance. B: yes, but only where an enemy army stands on the road. C: no.
   *You put it off until there was an enemy who acts, and now there is one (the design of the couriers, part C). A column of the letter board, "Worth consulting", and a secret courier have been waiting for it; the column is always empty. With C, both go.*
4. **INTEL-4** How early should a player who does nothing special learn that the great invasion comes, and where?
   A: months before that it comes; where, only if he scouts. B: both, a week before. C: nothing certain until they are over the border.
   *Today the council hears of a muster about half a year before, and the rumour that names the danger comes 7 days before the hosts cross. The king who did well in the trials knew of their camp from the day they stood in it ([#1562](https://github.com/rebelliongamestudio/game_design/issues/1562)).*
5. **INTEL-5** The enemy sees 40 km round him, the crown's men 12, and up to 30 ahead on the march. Is he meant to see more?
   A: yes; he came prepared. B: no, both the same. C: I don't mind.
   *Fog for both sides was agreed; the two figures came with the building of it ([the design of the enemy](https://github.com/rebelliongamestudio/game_design/blob/5eda242017156bea5af03e9de4a2341a9adb2040/docs/superpowers/specs/2026-10-07-enemy-ai-and-battle-design.md) §2). The raider's sight you left as it is ([#1780](https://github.com/rebelliongamestudio/game_design/issues/1780)).*
