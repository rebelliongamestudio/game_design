# Economy

Where the crown's gold and goods come from, what they are spent on, and what the houses owe the king in money and men. The land itself is [land](../land/README.md); what a law does is [laws and learning](../laws-and-learning/README.md); how an army is fed is [march and supply](../march-and-supply/README.md).

**As built:** [ECONOMY_SYSTEM.md](../../ECONOMY_SYSTEM.md), §3 to §6 and §8 to §11; [GAME_RULES.md](../../GAME_RULES.md), "Economy". **Data:** `data/economy/`, `data/realm/`, `data/army/companies.csv`.

## Why it is there

The purpose as built is in [ECONOMY_SYSTEM.md](../../ECONOMY_SYSTEM.md) §1: a king short of money or men must bargain with his houses.

> *Whether that is what you want from it is not said yet: **ECO-1**.*

## What the player should feel

> *Not said yet: **ECO-1**.*

## Once, from beginning to end

> *Not said yet: **ECO-2**. The answer becomes `play.md`, by [the template](../templates/play.md).*

## Wanted, and not wanted

**What gold is for**

- **A rich crown has three things to spend on**: walls for open towns, a company of mercenaries, a relief for the people. *Chosen, all three of those put to him, [#1170](https://github.com/rebelliongamestudio/game_design/issues/1170).*
- **Mercenaries buy time.** They stand in the realm within ten days, are paid three times a common soldier's pay, and go when they are not paid. *Said, [#1635](https://github.com/rebelliongamestudio/game_design/issues/1635). The price was measured and stays: agreed, [「都按建议」](https://github.com/rebelliongamestudio/game_design/issues/1635#issuecomment-8140777381).*
- **A relief buys the people's goodwill**, about 3,000 gold, once a year. *Said, [#1636](https://github.com/rebelliongamestudio/game_design/issues/1636).*

**The two purses**

- **The king may give his own gold to the crown**, at any time, as much as he likes. It is a gift: there is no order to take it back. What it costs him is the land he could have bought. *Said, [#1637](https://github.com/rebelliongamestudio/game_design/issues/1637).*

**No endless purse**

- **Selling fills the market.** Each sale lowers the price, which recovers over the months; a little each month is good, everything at once is not. *Agreed, [#1565](https://github.com/rebelliongamestudio/game_design/issues/1565): 「都按建议」.*
- **A payment asked of the houses outside custom comes once a year**, and costs twice as much goodwill when it is asked again within three years. *Agreed, [#1564](https://github.com/rebelliongamestudio/game_design/issues/1564): 「都按建议」.*

**When the gold runs out**

- **The king is told why, and can climb out.** The marshal's letter names the regiments that stand in the field with no enemy near and what they cost there and at home. One order sends them home and costs no gold. *Agreed, [#1567](https://github.com/rebelliongamestudio/game_design/issues/1567): 「用 A，文字通过」.*

**Learning it**

- **The first month teaches the basic work of the economy and of war through the main story**, not by small matters added beside it. *Said, [#1991](https://github.com/rebelliongamestudio/game_design/issues/1991): 「不是简单加两个小事，而要加上主线教学流程事件，主要教玩家经济和军事的基本操作。」*

## How to tell it is done well

> *Not said yet: **ECO-1**, **ECO-2**.*

## Pages

All the pages this module should have in the end, in the order to write them. The next is `play.md`: one month told from the desk decides how much of the rest the player should have to touch.

| Page | The question it answers | Now |
|---|---|---|
| `play.md` | What does the player look at and decide about money in one ordinary month, and in a bad one? | not yet; begins with ECO-1, ECO-2 |
| `gold.md` | What is worth saving for, and what does a rich crown still not have? | not yet; what is said above is enough to begin |
| `two-purses.md` | When does it matter to the player that the king and the crown are paid apart? | not yet; begins with ECO-3 |
| `houses.md` | What do a house and the king owe each other, and how does he win a cold one back? | not yet; begins with ECO-4 |
| `summons.md` | He calls the houses to war: what may come back, and what can he do about a bad answer? | not yet; begins with ECO-4 |
| `empty-treasury.md` | The gold is gone: what happens first, what last, and who tells him? | not yet; begins with ECO-5 |
| `loans.md` | Who lends to a king, and what does he fear when the day comes? | not yet; begins with ECO-6 |
| `trade.md` | What does the player do about goods and trade, and what goes on without him? | not yet; begins with ECO-7 |

## Questions

Most important first. A letter is enough for an answer; so are "I don't mind" and "choose for me and show me".

1. **ECO-1** What should money be like for a king who rules well?
   A: always short; every spending means going without another. B: hard at first, comfortable later, and then there are larger things to want. C: he can be rich, but what he needs most cannot be bought.
   *A king who gives no order at all, played by the machine, has about 25,700 gold after a year and 32,700 after two ([#1343](https://github.com/rebelliongamestudio/game_design/issues/1343#issuecomment-8127561132)). It had to be asked once already what a rich crown should do with it ([#1170](https://github.com/rebelliongamestudio/game_design/issues/1170)).*
2. **ECO-2** Tell one ordinary month: what does the player do about money?
   A: he looks once, at the month's end, and mostly lets it run. B: one real decision a month. C: several small ones, every few days.
   *It decides how much settles by itself and how many letters come.*
3. **ECO-3** The crown's purse and the king's own: what is the split for?
   A: a real dilemma: my family's land, or the realm. B: true to the time, but moving gold should be easy and never stand in the way. C: one purse would do.
   *A king at −51 gold had every order refused while his own purse held 12,145; the refusal now shows him the way ([#1846](https://github.com/rebelliongamestudio/game_design/issues/1846)). Nothing says whether he should have been stuck.*
4. **ECO-4** The enemy is in the land and a house sends nobody. What should the player think?
   A: "I neglected them, this is my doing." B: "They want something; what is the price?" C: "They are traitors, and I shall remember it."
   *Today it is A and B: the answer is a sum of how the house has been treated, and he may make one offer. C has nothing of its own.*
5. **ECO-5** Can a king be ruined by money alone?
   A: no; it weakens him, and others finish him. B: yes, if he ignores every warning. C: only in debt, when a lender takes what was pledged.
   *Today A, by [ECONOMY_SYSTEM.md](../../ECONOMY_SYSTEM.md) §1. The words are not yours.*
6. **ECO-6** Who should borrow, and what for?
   A: a king in need, as a last way out. B: a bold king, to do a large thing early. C: hardly anybody; it need not be in the prologue.
   *Loans from houses, guilds and foreign realms are built with pledges and defaults, but the council never proposes one, and most kings the machine plays end with gold to spare ([#1343](https://github.com/rebelliongamestudio/game_design/issues/1343#issuecomment-8101438508)).*
7. **ECO-7** Trade: how much of it is the player's?
   A: it runs by itself, and he sees what it brings. B: he decides with whom the realm trades, and it costs him friends. C: more than that; it should be a way to rule.
   *Today he can only close a road of trade and open it again.*
