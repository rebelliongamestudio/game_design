# Sieges

A town and the men round it: closing it, breaking it, storming it, starving it, talking it open, on both sides. Feeding the besiegers is [marching and supply](../march-and-supply/README.md); where the enemy goes is [the enemy](../enemy/README.md); what taken land pays and when it changes hands is [land](../land/README.md).

**As built:** [GAME_RULES.md](../../GAME_RULES.md), "Sieges and raids". **Data:** `data/battle/` (the `siege_*` files and rows), `data/army/army_town_defence.csv`.

## Why it is there

- **The player's own armies besiege, storm and take enemy towns**, and do not only have it done to them. *Agreed early, [the design of the siege](https://github.com/rebelliongamestudio/game_design/blob/5eda242017156bea5af03e9de4a2341a9adb2040/docs/superpowers/specs/2026-11-18-player-siege-design.md) §1.*

## What the player should feel, and once from beginning to end

> *Not said yet: **SIEGE-1**. The answer becomes `play.md`.*

## Wanted, and not wanted

**The whole of it**

- **One siege for both sides**: the same rules for the enemy and for the player. *Said early, the design of the siege §1, ruling 2.*
- **Five ways into a town**: a mine, bombardment, ladders, terms and blockade, all of them working. *Said early, there, ruling 1. The part that can be played came first: said, [#1336](https://github.com/rebelliongamestudio/game_design/issues/1336), "The order of the steps".*
- **An empty town is not free.** Where no garrison stands, the townspeople take up arms, whoever holds the town. *Said early, there, ruling 3.*
- **Not won by a timer**: standing outside long enough does not take a town. *Agreed early, there, "Anti-goals".*
- **No storm that the commander begins on his own.** *Agreed early, there.*
- **No string of empty towns swept up by marching.** *Agreed early, there.*

**The storm**

- **Several columns go in together**, and a garrison camped outside is fought on the way. *Said, [#717](https://github.com/rebelliongamestudio/game_design/issues/717#issuecomment-7951200957).*
- **It costs men.** *Said, [#717](https://github.com/rebelliongamestudio/game_design/issues/717#issuecomment-7952643248).*
- **Hungry men do not storm**: the order is refused and says why, and a storm in preparation is called off on the day the food runs out. *Agreed, [#1852](https://github.com/rebelliongamestudio/game_design/issues/1852#issuecomment-8140749161): 「都按建议」*

**Walls, guns and the mine**

- **At most ten guns fire at a town at once, and only guns break a citadel.** *Agreed, [#1638](https://github.com/rebelliongamestudio/game_design/issues/1638#issuecomment-8115473989): 「都按建议」*
- **A garrison cannot mend everything under fire.** *Agreed, [#1871](https://github.com/rebelliongamestudio/game_design/issues/1871#issuecomment-8140749181): 「都按建议」*
- **A mine does nothing to a citadel, takes about 15 days and 150 gold, and may fall in.** *Agreed, [#1336](https://github.com/rebelliongamestudio/game_design/issues/1336#issuecomment-8119685760): 「都按建议」*
- **The crown can pay to wall an open town**: about 4,000 gold and three months, and not enough gold for all. *Chosen, [#1634](https://github.com/rebelliongamestudio/game_design/issues/1634).*

**Terms**

- **No town yields while its walls are whole and it has food.** Breached, or half starved with no help coming, it may leave under arms; it gives itself up as captives only when nearly starving. *Agreed, [#1336](https://github.com/rebelliongamestudio/game_design/issues/1336#issuecomment-8119685760): 「都按建议」*
- **The seven smaller rules of terms stay**, among them: the page does not say how much food the town has. *Agreed, [#1336](https://github.com/rebelliongamestudio/game_design/issues/1336#issuecomment-8173025700): 「照旧」*

**On the map**

- **All of it is to be seen**: the army round the town, ladders and engines, the breach, the mouth of the mine. Pictures come first. *Said, [#1336](https://github.com/rebelliongamestudio/game_design/issues/1336#issuecomment-8173025700): 「全都做」. In work.*
- **The army stands before the town in separate blocks, on every side, at a distance, facing it; tents and engines behind. No palisade, and not too even.** Nobody stands where the sea is. *Said, [#1896](https://github.com/rebelliongamestudio/game_design/issues/1896): 「围城图不对，去掉木栅栏。军队排成一个个方阵集结在城堡下方，四面八方都有，且保持一定距离，面对城堡，军队后方是帐篷，攻城器械。」; of the first pictures 「不对，太整齐了」; the trial on the map 「就这样定」. In work.*

## How to tell it is done well

- It is wrong if a town falls because days have passed, or if the player collects towns by walking through them. *Agreed early, the design of the siege, "Anti-goals".*

> *How often a town should be taken, and held, is not said yet: **SIEGE-2**, **SIEGE-3**.*

## Pages

All the pages this module should have in the end, in the order to write them. Next is `play.md`: every rule is there, and nothing says how they should feel together.

| Page | The question it answers | Now |
|---|---|---|
| `play.md` | What is one good siege like, from the first camp to the open gate? | not yet; begins with SIEGE-1 |
| `ways-in.md` | Five ways into a town: when is each the clever one? | not yet; begins with SIEGE-2 |
| `under-siege.md` | My town is shut in: what can I do, and what can I only watch? | not yet; begins with SIEGE-3 |
| `terms.md` | When is it wiser to talk a town open than to take it? | not yet; what is said above is enough to begin |
| `after-the-fall.md` | The gate is open: what happens to the people, the garrison and my name? | not yet; begins with SIEGE-4 |
| `raids.md` | May the king's men burn and rob without taking a town, and why would they? | not yet; begins with SIEGE-5 |

## Questions

Most important first. A letter is enough for an answer; so are "I don't mind" and "choose for me and show me".

1. **SIEGE-1** In a good siege, what fills the weeks while the army lies there?
   A: a puzzle; which way in suits this town. B: a race; will they starve before I do, or before help comes. C: waiting that a few hard moments break: a letter, an offer, a mine that gives way.
   *It decides whether the work goes into the ways in, into food and relief, or into scenes. Everything is built, and nobody has said how it should feel.*
2. **SIEGE-2** Should each of the five ways be the best one somewhere?
   A: yes, and none may be useless. B: no; one or two are the usual way, the rest are for rare cases. C: the slow ones should cost less, the quick ones more, and that is enough.
   *When it was played, ladders opened a town after about 7 days, engines after 10, hunger after 56 to 100. The king's guns took 26, most of it on the road ([#1336](https://github.com/rebelliongamestudio/game_design/issues/1336#issuecomment-8110206110)), and the bombard costs 3,000 gold to learn. The mine came later and is not in that trial.*
3. **SIEGE-3** Four regiments behind walls, the main host before them, food enough on both sides. How often should the town hold?
   A: about every second time. B: nearly always; walls are for that. C: seldom; walls only buy time for help to come.
   *Measured: 8 times in 20 behind walls, 10 in a citadel, never in an open town ([#717](https://github.com/rebelliongamestudio/game_design/issues/717#issuecomment-7997827589)). The strength of walls was set by whoever built it, and left for you to overturn.*
4. **SIEGE-4** A town has been stormed. Who decides what is done inside?
   A: the king is asked each time. B: his standing law on plunder decides, as today. C: the commander does what his character tells him, and the king lives with it.
   *Today a sack is half a month's yield in goods and nothing more: no scene, and nobody in the town remembers it.*
5. **SIEGE-5** Should the player be able to send men to raid or destroy, without taking a town?
   A: both, as designed once. B: raid only. C: neither; that is what the enemy does.
   *You agreed to a design with both orders ([the design of the battle system](https://github.com/rebelliongamestudio/game_design/blob/5eda242017156bea5af03e9de4a2341a9adb2040/docs/superpowers/specs/2026-10-16-battle-system-design.md), §13.3 and §13.4). They were never built; the game refuses them, and no document says whether they are still wanted.*
