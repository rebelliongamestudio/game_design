# Buildings

This page holds what may be built on a manor, how long it takes and what it brings; read it for any rule about a building. The buildings, their costs and their yields are rows of `data/economy/manor_buildings.csv`. Rows named here without a file are in `data/economy/balance.csv`.

## Where a building may stand

The crown builds on its own manors, in the provinces it controls ([manors.md](manors.md), "Who controls a province"). A building may be begun when all of this holds:

- **The ground takes it** (`land`). The column lists what will do, and one of them is enough: the coast, high ground, a peak, a town, a chief good the manor works, or a kind of land. A fishing quay needs the sea, a sawmill a forest or a manor that works timber, a loom house sheep or a town.
- **What it builds on stands** (`prereq`), all of it, on the same manor: a market needs a manor house, an armoury a smithy.
- **There is room.** A manor has `manor_slots_base` slots, and `manor_slots_burg_bonus` more with a town. A finished building and one being built each take one. A building stands once on a manor.
- **The king's own civil goods pay for it** (`civil_cost`). Buildings cost goods, not gold.

The card lists every building the ground takes; one that waits for another is shown with the reason.

## Time, hurry and demolition

- **A work takes days** (`build_days`), and gains one each day. In a province the crown controls the townsfolk speed it: more of them build faster, up to a cap (the `artisan_*` rows), and the better the master of works, the more of that help is felt.
- **Hurry** (`MANOR_RUSH`): gold from the king's own purse takes days off a work, at `build_rush_gold_per_day` a day. One press of the card's button buys `manor_rush_days_per_click`, and he pays only for the days that were left.
- **Demolition** (`MANOR_DEMOLISH`) pulls a building down or stops a work. The slot is free at once, and `manor_demolish_refund` of what it cost comes back as civil goods, never as gold.

The news bar tells of a work on its way and when it is finished.

## What a building brings

A building works from the day it stands. What it brings is its row's columns:

| Column | What it does |
|---|---|
| `tax_bonus`, `output_bonus` | more tax; more of the chief good and of the town's trades |
| `produce_good`, `produce_units` | goods of its own each month |
| `gold_per_tick`, `grain_per_tick` | gold and civil goods each month for the king's own purse and stores |
| `market_per_tick` | a wider trade for the factor, who then buys more at a better price ([trade.md](trade.md)) |
| `church_bonus`, `contentment_per_tick`, `unrest_per_tick` | what the church and the people think, each month |
| `defence_bonus` | the manor's defence |

The monthly gold, goods and moods, and the wider trade, count only while the crown's own house holds the manor. The rest works for whoever holds it.

In the prologue a mill or a granary on the crown's grain land also adds to the first harvest ([PROLOGUE_ACTS.md](../PROLOGUE_ACTS.md) §3.4).

## Buildings that need goods

Some buildings eat goods each month (`data/economy/building_inputs.csv`): a smithy needs iron, a brewery grain. They eat what their own manor makes first. At the month's end the king's own stores sell them the rest, at the good's price. A building whose whole bill the stores cannot pay stands **idle** the next month: it makes nothing, eats nothing and brings nothing, and the card says what it lacks. On another house's manor a building eats what the manor makes, buys nothing and never stands idle.

## The war workshop

A war workshop turns the king's own civil goods into strategic ones, which feed the army. It takes up to `workshop_capacity_gold` a month and makes `workshop_ratio_permille` of that, less what a poor or dishonest governor loses on the way. The king sets it to run in full, at half or not at all (`WORKSHOP_RATE`, `data/economy/workshop_rates.csv`), and it works only while his own house holds the manor.
