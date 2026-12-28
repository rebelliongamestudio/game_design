# Trade

This page holds what goods are worth, where the crown sells and buys them, and what trade with other realms brings; read it for the factor, the markets, the king's own goods and tolls. Rows named here without a file are in `data/economy/balance.csv`.

## Goods and their two kinds

`data/economy/goods_economy.csv` gives each good a price in whole gold and one of two pools. **Strategic** goods feed and arm the soldiers and lie in the towns' stores ([GAME_RULES.md](../GAME_RULES.md), "Supply, hunger and conduct"). **Civil** goods feed the court, are what buildings cost, and are what the king gives away. A pool is counted as its goods' worth in gold.

The crown and the king's own house each have both pools. Who gets what is in [houses_and_purses.md](houses_and_purses.md), "The king's two purses".

## The factor's price

What the crown and the king sell goes to one buyer, the factor, and the realm's markets sell through him too. He has barns for each pool.

- **With empty barns** he gives his full price, which is the goods' worth less his cut (`goods_trade_spread`).
- **What he was sold lies in his barns** until he has sold it on: `goods_factor_sells_on` of a pool each month. The more lies there, the less he gives, in a straight line down to `goods_factor_least_permille` of his full price with full barns (`goods_factor_room`). Then he buys nothing more.
- **A sale is paid along that line**, so it brings the same in one order as in many. A little each month keeps its price; a whole store thrown on the market at once does not.
- **The crown's buildings widen his trade**: a granary, a market and a harbour that work on the crown's land each let him sell on more a month (`market_per_tick` in `data/economy/manor_buildings.csv`), and his barns grow in the same measure. So a king who builds sells and gives more, at a better price.

The LEDGER shows the price, what lies in the barns and what the buildings add before he sells. The Steward proposes no more than the factor sells on in a month.

## Buying and selling

| Order | What it does |
|---|---|
| `GOODS_SELL` | sells goods of a pool out of the crown's stores, or the king's own (`from=lord`), into the treasury |
| `GOODS_BUY` | buys goods of a pool for the crown's stores, out of the treasury, at their worth and the factor's cut on top |

Either may name a **market** of the realm: one whose town the realm holds. There the price is the market's own, by the goods it holds. No purchase costs less than the factor pays, and no sale brings more than the cheapest purchase in the realm costs, so nobody gains by buying in one place and selling in another. What is sold at a market lies in the factor's barns as well.

## The king's own goods

What the king's own lands yield is not only for building. He may turn his civil goods to the realm in three ways. Each goes through the factor's hands: it is worth what he would pay that day, it fills his barns, and it is refused when they are full.

| Order | What it brings |
|---|---|
| `GOODS_SELL`, `from=lord` | gold for the treasury. His strategic goods can be sold so too |
| `GOODS_GIVE`, `to=people` | contentment, `goods_give_contentment_per_1000` for each 1,000 gold of worth |
| `GOODS_GIVE`, `to=town` | strategic goods in the crown's stores in one town of the realm that is not besieged |

So he chooses each month between the three, and with the crown's grain, which sells to the same factor. The LEDGER offers them with what each comes to today. The Steward proposes the sale when the treasury is low and the crown has no grain to spare, the Chaplain the gift when the people are discontented.

His own gold he may give to the treasury ([empty_treasury.md](empty_treasury.md), "The king's own gold").

## Trade routes and tolls

A trade route is all that the realm's markets sell to one foreign realm. The routes come from the map's trade and follow who holds each market's town now, so land won or lost moves them.

- **The crown's toll** on an open route is `trade_toll_permille` of its monthly worth. It is scaled by the buyer's stance (`toll_permille` in `data/realm/standing_bands.csv`: more from a Friendly realm, nothing from an Enemy) and by how well the Steward runs the trade, who may keep some of it.
- **The king may close a route and open it again** (`TRADE_ROUTE_SET`). A closed one pays nothing. Closing lowers that realm's standing and the guildmaster's opinion (`trade_close_opinion`); an open one raises the standing month by month ([credit_and_diplomacy.md](credit_and_diplomacy.md), "Standing").

## What the army buys from the houses

A town that feeds a regiment gives the crown's goods first, then the king's own, then the houses' own. These are bought at their worth and `supply_buy_markup_permille` (`data/army/balance.csv`) on top, as far as the treasury goes. The gold enters the purse of the house that controls the town's province.
