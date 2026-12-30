# Land

Manors, provinces, buildings, roads and walls; how land is bought, sold, taken by arms, lost for good and laid waste. Where its tax and goods go is [economy](../economy/README.md); how a town is besieged is [sieges](../siege/README.md).

**As built:** [MANOR_SYSTEM.md](../../MANOR_SYSTEM.md); [ECONOMY_SYSTEM.md](../../ECONOMY_SYSTEM.md) §3, "Land taken by arms"; [GAME_RULES.md](../../GAME_RULES.md), "Laying land waste" and "Walling an open town". **Data:** `data/economy/`, `data/realm/held_land_shares.csv`.

## Why it is there

War is about land. A game about taking land, in which the land brings its taker nothing and never becomes his, has no point to it. *Said, passed on in English, [#1944](https://github.com/rebelliongamestudio/game_design/issues/1944).*

> *Why the player should care for land in peace is not said yet: **LAND-1**.*

## What the player should feel

> *Not said yet: **LAND-1**.*

## Once, from beginning to end

> *Not said yet: **LAND-2**. The answer becomes `play.md`, by [the template](../templates/play.md).*

## Wanted, and not wanted

**Land taken by arms.** The same for the king and for his enemies.

- **It pays its holder more the longer he holds it.** *Said, [#1944](https://github.com/rebelliongamestudio/game_design/issues/1944): 「前2个月30%， 3-4 个月60%，5-6个月80%，之后100%」.*
- **Who lost it gets nothing from it.** That the crown still had goods from a manor the enemy held: *said, [#1912](https://github.com/rebelliongamestudio/game_design/issues/1912#issuecomment-8154339561): 「不合理」; the rule, [#1944](https://github.com/rebelliongamestudio/game_design/issues/1944).*
- **After six months it is his for good.** *Said, [#1944](https://github.com/rebelliongamestudio/game_design/issues/1944): 「6个月完全易主ok」.*
- **It goes town by town**: the town and the country round it (「城和周边乡下」), and no other town with it. *Said, [#1944](https://github.com/rebelliongamestudio/game_design/issues/1944#issuecomment-8173102461).*
- **Only where it touches the taker's own land.** Until then he holds the town and it waits; the border has no islands. *Agreed, [#1944](https://github.com/rebelliongamestudio/game_design/issues/1944#issuecomment-8173102461).*
- **A province's last town takes the whole province with it.** *Said, [#1944](https://github.com/rebelliongamestudio/game_design/issues/1944#issuecomment-8179044424): 「整个省换主」.*
- **A house's town that was lost for good and is won back later is the king's** (「归国王」). Won back before the six months are full, it is the house's again. *Said, [#1944](https://github.com/rebelliongamestudio/game_design/issues/1944#issuecomment-8173102461).*

**What the king builds**

- **A road makes the manors of its province yield more gold.** *Chosen, [#1656](https://github.com/rebelliongamestudio/game_design/issues/1656): 「该省庄园多产金」. It pays for itself in a year, and his own purse pays it: agreed, [「两个默认值都可以」](https://github.com/rebelliongamestudio/game_design/issues/1656#issuecomment-8092599481).*
- **A building widens the market**, so that the factor buys more. *Chosen, [#1566](https://github.com/rebelliongamestudio/game_design/issues/1566): "Widen the market".*
- **A granary really saves grain**, and there is one kind of granary in the game, the manor's building. *Agreed, [#1868](https://github.com/rebelliongamestudio/game_design/issues/1868#issuecomment-8149883203): 「都按建议」.* In a lean year its manor still brings in half a harvest. *Said, [#1868](https://github.com/rebelliongamestudio/game_design/issues/1868#issuecomment-8151958294): 「行」.*
- **Gold can wall an open town.** The king has to choose which towns he saves, and has not the gold for all. *Chosen, [#1634](https://github.com/rebelliongamestudio/game_design/issues/1634).*

**Laying waste**

- **Hunger alone can win a war, but more slowly, and with more harm to one's own land than a battle.** *Said, [#1757](https://github.com/rebelliongamestudio/game_design/issues/1757).*
- **A house that defies the king may leave the order undone**, and he is told so before he gives it. *Said, [#1777](https://github.com/rebelliongamestudio/game_design/issues/1777#issuecomment-8174782048): 「可以不理」.*

## How to tell it is done well

> *Not said yet: **LAND-1**, **LAND-3**.*

## Pages

All the pages this module should have in the end, in the order to write them. The next is `taken-land.md`: nearly everything in it has been said, and only the scattered answers need putting together.

| Page | The question it answers | Now |
|---|---|---|
| `taken-land.md` | A town falls: what happens to it, its people and its lords, from that day to the day it changes realm? | not yet; what is said above is enough to begin; LAND-6 fills the gap |
| `play.md` | One manor of the king's, from the first look at it to the day it has paid off: what is that like? | not yet; begins with LAND-1, LAND-2 |
| `buildings.md` | Which building does a player want, where, and what does he see change? | not yet; begins with LAND-3 |
| `buying-land.md` | Why does a king buy a manor, and why will a house not sell him one? | not yet; begins with LAND-4 |
| `seizing-land.md` | May a king take a subject's land, and what happens to him if he does? | not yet; begins with LAND-5 |
| `roads-and-walls.md` | What does the king spend on for good, and when is it too late to begin? | not yet; what is said above is enough to begin |
| `waste.md` | When is it right to burn one's own land, and how long does one see it? | not yet; what is said above is enough to begin; the look is in the game ([#2020](https://github.com/rebelliongamestudio/game_design/issues/2020)) |

## Questions

Most important first. A letter is enough for an answer; so are "I don't mind" and "choose for me and show me".

1. **LAND-1** In peace, what is the pleasure of land?
   A: my own estate grows, and I did it. B: who holds what: every manor is a move against or for a house. C: neither much; land is what wars are fought over.
   *It decides whether the work goes into the manor's card, the houses, or the border.*
2. **LAND-2** How often does the player come back to his land? If you like, tell one thing he does with a manor and is glad of.
   A: every month. B: a few times a year, when there is something to spend. C: now and then; it runs by itself.
   *There are 23 buildings and a chief good to set for every manor. How much of that he should have to look at is written nowhere.*
3. **LAND-3** Must every building be felt?
   A: yes; one that changes nothing the player notices comes out. B: a few should matter, the others may be for flavour. C: fewer buildings, each a real choice.
   *Twenty-four buildings once changed nothing a king could feel ([#1566](https://github.com/rebelliongamestudio/game_design/issues/1566)). Since then granary, market and harbour widen the market. A castle or a palisade raises a manor's defence, the card calls that "how hard the manor is to take", and no rule reads it.*
4. **LAND-4** Soldiers belong to whoever controls their province. May a king buy his way to an army, manor by manor?
   A: yes, it is a peaceful road to power, and dear. B: he may try, and the houses see it and resist together. C: no; the houses' men should stay the houses'.
   *Today a house keeps back the manor that would cost it its province unless it thinks well of the king or is deep in his debt. The other houses do nothing about it.*
5. **LAND-5** May the king take a subject's manor by force?
   A: yes, whenever he dares, and every house remembers. B: only from one who rebelled or was found guilty. C: no.
   *The order stands in the game, switched off, with a guess at its price. It has waited since the land was built.*
6. **LAND-6** A foreign town the king has taken: do its people obey him at once?
   A: yes; the slow rise to 100% is the whole price. B: no; it is restless and wants a garrison or a gentle hand. C: it depends on how it was taken, by terms or by storm.
   *Your rule says what the land pays, not how its people take it. After six months it needs no garrison any more.*
