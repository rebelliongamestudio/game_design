# Economy

This is the index of the economy's pages: open it to find the one page that holds the rule you need.

Every piece of land is a manor, held by a house, and its tax goes to that house. The king has two purses: the crown's, filled by what the houses owe him, and his own, filled by his own land. The other houses keep the rest of the tax, and most of the soldiers. So a king short of money or men must bargain with them, and one who bargains badly loses soldiers, land and friends. Running short hurts in steps, each told in advance, and never ends the reign by itself.

| Open this | When you need |
|---|---|
| [manors.md](manors.md) | a manor: its name, who holds it, who controls its province, its people, tax and goods, its chief good, its price, buying and selling land, roads |
| [buildings.md](buildings.md) | what may be built on a manor and where, how long it takes, what a building brings and what it eats |
| [houses_and_purses.md](houses_and_purses.md) | the king's two purses, a house's purse, the dues it owes, its regard for the crown, what the king knows of it |
| [house_men.md](house_men.md) | whose a regiment is, what a house's men do unasked, the summons, the free days, soldiers' pay, soldiers for hire |
| [credit_and_diplomacy.md](credit_and_diplomacy.md) | loans, aids asked of the houses, how a foreign realm stands toward the crown, gifts, tribute, plots |
| [trade.md](trade.md) | the two kinds of goods, what the factor and the markets pay, the king's own goods, trade routes and tolls |
| [empty_treasury.md](empty_treasury.md) | who is paid first at the month's end, and what happens step by step when the gold runs out |

## Rules that hold on every page

- The economy is whole gold. A manor's month is rounded once, at the manor; provinces and the realm are sums. Every payment is a whole number, rounded once, and what is left over stays with the payer.
- Nothing here rolls a die or asks a language model, and the model cannot move a purse, a regard, a loan or a standing.
- A name in `code type` with no file beside it is a row of `data/realm/balance.csv`. What an order costs besides its price is its row in `data/realm/order_costs.csv`; what the ministers think of it is its row in `data/realm/action_signatures.csv`.
- What each screen shows is in [GAME_RULES.md](../GAME_RULES.md), "The screens". How the state is kept and saved is in [DATA_ARCHITECTURE.md](../DATA_ARCHITECTURE.md).

## What the balance keeps

A change to the economy's numbers keeps these true of the default map. The runs `test_house_contract_run.gd`, `test_house_service_run.gd` and `test_credit_run.gd` in `tests/simulation/` hold them, and play only when asked for.

- **A quiet king is safe in his first year**: with no order given no house withholds more than a small part of its dues, the crown owes no pay, and no foreign realm plots against it before the first host crosses.
- **No hoards and no beggars**: no house's purse passes a year of its tax, but for one that sold land, was paid by a plot or had a loan repaid, and none is empty at home in peace.
- **War has to be paid for**: a king who summons every house and never sends the men home falls behind with their pay within a year, and the first house soon takes its men home.
- **Goodwill is an army**: with every house well disposed the king can bring most of the realm's men to the field; with every house hostile, only his own.
- **The story moves with it**: the gold that the prologue's bond asks for is what the treasury holds at the reckoning when no order was given, less what the chapter means the king to spend, rounded. Measure it again with `tools/balance/chapter0_numbers.gd` when the crown's income changes ([PROLOGUE_ACTS.md](../PROLOGUE_ACTS.md) §3.4).
