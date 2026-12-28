# Houses and purses

This page holds what a house owns, what it owes the crown and how it feels about it; read it for any rule about gold inside the realm. Rows named here are in `data/realm/balance.csv`.

## Who speaks for a house

A house is a family. Its voice is its member on the council; without one, its first member among the characters of the court, else any living member. A house with no voice at court counts as neither warm nor cold (an opinion of 0), but it still remembers what the crown did to it ("Regard").

A house wears the arms of its first province's capital town, on every card and in every list.

## The king's two purses

The king is king of the realm and lord of his own land, and the two are paid apart. The top bar marks the first with a crown and the second with the arms of his house.

| | The crown's | The king's own |
|---|---|---|
| **Gold** | the treasury: the dues of the other houses, the trade tolls | the tax of the manors his house holds, and what its buildings bring |
| **Goods** | the crown's part (`crown_share_permille`) of the goods of every province he does not control | all the goods of the provinces he controls, and the autumn harvest of their people |
| **Pays for** | the ministers, soldiers' pay, the court's table, what an order costs, land across the border | land inside the realm, roads, buildings, hurrying a work, a new chief good |

- With the Steward's seat empty, a part of the tax of both purses is never counted in (`vacancy_penalty` in `data/council/council_seats.csv`).
- At the start his own purse holds what the towns of his provinces hold, and the treasury the crown's part of what the realm's other towns hold. The stores hold some months of their own income (the `start_*_months` rows).
- He may give the treasury gold out of his own purse at any time, and never takes it back ([empty_treasury.md](empty_treasury.md), "The king's own gold"). What he does with his own goods is in [trade.md](trade.md), "The king's own goods".

## A house's purse

Every house of the realm but the king's has one purse, of gold alone. It opens with what the towns of its provinces hold. Each month, in this order:

```
+ the tax of the manors it holds
− the dues it pays the crown                    ("Dues")
− its household: a part of what is left, and a part of any hoard
− the pay of its soldiers                       (house_men.md, "Pay")
```

- **The household** spends `house_household_permille` of what is left of the month, and `house_hoard_permille` of whatever the purse holds above `house_hoard_months` of tax, so that no hoard grows without end.
- **A purse never falls below zero**, and a house owes its own soldiers nothing: when the purse is empty, they go short.
- **Its goods** stay goods. They feed its towns and its soldiers, and are not turned into gold, except where the crown buys them.

Gold also moves for these reasons:

| Into the purse | Out of it |
|---|---|
| a manor sold to the king | a manor bought back from him |
| what the crown buys of the goods in its towns to feed the army; the house that controls the town's province is paid | a raid on its manors: the crown loses its part of the take, the house the rest |
| a loan repaid, a counter-offer's gold, the price of a member who leaves a faction | a loan to the crown, a special payment, money in place of soldiers, unpaid dues the king presses for |
| a plot's gold from abroad | |

A house that has lost its last province keeps its purse. No tax fills it and it owes no dues, but it is still paid and still pays, its soldiers included, until the purse is empty.

**The king's own house** is not one of these. It owes no dues, has no household to pay, and its men are paid by the crown.

## Dues

A house owes the crown `crown_share_permille` of its tax. While its regard is 0 or better it pays in full.

- **A house that thinks ill of the crown withholds**: a part of its dues for each point of regard below 0 (`dues_withhold_permille_per_point`), up to `dues_withhold_max_permille`.
- **A house whose member stands openly in a faction** withholds at least what the faction's stage asks of it, whatever its regard ([COUNCIL_SYSTEM.md](../COUNCIL_SYSTEM.md), "Factions").

What it withholds is written down as **unpaid dues**, with the reason, and the Steward writes when a house begins. The king may:

- **press** (`DUES_PRESS`): the house pays at once what its purse can, the rest stays owed, and it remembers;
- **forgive** (`DUES_FORGIVE`): the debt is struck out, and the house remembers that too, in proportion to what it owed, so forgiving a small debt buys little;
- **do nothing**: the debt stands. This is the default, and asks nothing of the player.

## Regard

How a house feels about the crown, from −100 to 100:

```
regard = the opinion of its voice + its memory + what the realm has learned
```

What the realm has learned is 0 until it masters the college of arms ([GAME_RULES.md](../GAME_RULES.md), "Development axes").

**Memory** is the house's own, and outlives whoever speaks for it. Each change has its reason and its date, and the whole fades toward 0 by `house_memory_fade` a month.

| What the king does | Memory |
|---|---|
| presses for unpaid dues | falls, `house_memory_press` |
| forgives them | rises for each month's dues struck out, `house_memory_forgive`, up to `house_memory_forgive_max` |
| keeps its men past their free days | falls each month, `house_memory_kept_late` |
| leaves its men unpaid | falls each month, `house_memory_unpaid` |
| sends its men home with free days left | rises, once a summons, `house_memory_sent_early` |
| makes an offer for a better answer to a summons | rises with its worth ([house_men.md](house_men.md), "The king's counter-offer") |
| repays its loan, or defaults on it | rises, `loan_memory_repaid`; falls, `loan_memory_default` |
| asks a special payment outside custom | falls, for every house ([credit_and_diplomacy.md](credit_and_diplomacy.md), "Aids") |
| leaves an enemy in its province for `house_undefended_days` with no regiment of the realm there | falls, `house_memory_undefended` |

A foreign realm's plot lowers it too ([credit_and_diplomacy.md](credit_and_diplomacy.md), "Plots").

For an enemy left in its land, any living, free regiment of the realm counts as a defender; a town's own militia does not. A province whose manors the enemy has taken still counts, for the house it belongs to by name.

**What regard decides**: the dues withheld, the answer to a summons, whether the house lends and for what gift, whether it sells the manor that holds its province, whether the crown may recruit in its land, and whom a foreign plotter pays.

## What the king knows of a house

- Its dues, what it owes him, what he owes it and its men are exact. So are his own purses.
- Its purse is a word: poor, sound or rich, by the months of tax it holds (`house_purse_poor_months`, `house_purse_rich_months`). The Steward's letter on a house that begins to withhold states it exactly, and a spy in its land brings an estimate. The page then shows the newest report, with its date and how far it is to be believed.
- What pressing finds, gold or an empty chest, the king learns even while the purse is only a word.

## The house's page

A click on a house's name opens its page in the left column: its voice, its regard and what makes it up, its purse, dues and debts, its people at court, its men, and the newest entries of its log with their reasons (`house_card_max_log`). What comes every month, pay and withheld dues, takes one row each. Every order to the house is a button there: press, forgive, summon, send home, borrow, repay, and buying one of its members away from a faction.

Dues, households and pay settle by themselves. A letter comes only when something needs the king.
