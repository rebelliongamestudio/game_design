# Manor System

This document holds the land: what a manor is, who holds it, what it makes, what it costs and what may be built on it. What becomes of its tax and goods is in [ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md). Rows named here without a file are in `data/economy/balance.csv`.

| Section | Open it for |
|---|---|
| §1 | what a manor is, its name, its province |
| §2 | who holds a manor, at the start and after a town falls |
| §3 | people, tax and goods; the chief good; a province's road; the manor's card |
| §4 | who controls a province, and what that decides |
| §5 | price, buying and selling land |
| §6 | the MANORS view and the Manor Master |
| §7 | buildings: where, how long, what they bring, what they eat |

## 1. What a manor is

A manor is the smallest piece of land in the game: one land cell of the map. Lakes and sea are not manors. The map pack lists them in `political/manors.csv`, one row each, and a manor's id is its cell's id.

- **Its name.** Every manor has a name of its own, so that the player can say "buy Ashcombe". One with a town is named after the town; the others get a name in the manner of their people's own place names. What the player reads is laid over these from the pack's `place_names.csv` and `place_name_overrides.csv` (`tools/map_import/NEW_MAP.md`). An order may name a manor by its code, by its name with or without "Manor", or by its cell.
- **Its province** is the pack's, unless the manor joined another: one bought across the border (§5, "Buying land"), or the country of a town that a realm has held for six months ([ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §3). Its people go with it, and so does its town. A few lie in the wildlands, in no province: nobody holds them, and nobody can sell them.

## 2. Who holds a manor

- **A house holds it.** A house is a family, known by its name ([ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §4). The crown is the player's own family.
- **At the start** every manor belongs to the house of its province (the pack's `house_bindings.csv`, else a house named after the province's capital town). Only a manor that has changed hands is written down, and each change with its reason.
- **Kingdoms own provinces, houses own manors.** A manor that changes hands moves no border, and a province that changes kingdom keeps the houses that held its manors: houses outlive crowns.
- **A town taken by siege takes land with it**: its own manor and those near it pass to the ruling house of the side that took it, and go back to the houses they had when its own realm retakes the town. A manor near two towns that were both taken is the newest occupation's of those that stand; when none is left it goes to the house that had it before the first ([GAME_RULES.md](GAME_RULES.md), "Sieges and raids"). While an enemy holds a manor, its tax goes to nobody in the realm, and its strategic goods to him. After six months the town and its country are the holder's for good ([ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §3).

## 3. What a manor makes in a month

All of it is worked out afresh from the land, the people and the buildings; none of it is stored.

- **People.** A province's country folk are shared among its manors by area and land value, and its townsfolk among the manors with a town. The shares are whole people and add up to the province exactly, so what happens to a province's people reaches every manor in it.
- **Tax** grows with the people (`manor_tax_per_1000`), the tax law in force in the province, and the manor's buildings (`tax_bonus`). A manor with a town adds the town's tariff on its goods, by the tariff law in force. A road adds to the crown's own manors ("A province's road").
- **Goods** come from three places: the chief good, the buildings that make something, and the trades of the town. Each good's output grows slowly with the months (`growth_permille` in `data/economy/goods_economy.csv`).
- **Defence** is `manor_defence_base` and what the buildings add. It is shown on the card, and no rule reads it yet, so no text says that it makes the manor harder to take or to raid.

### The chief good

Every manor works one chief good. `data/economy/manor_focus.csv` lists them, and says on what ground each is allowed: by the kind of land, and for fish the sea next door.

- **By default it follows the ground.** The coast outranks a peak, a peak the high ground, and high ground the kind of land. A manor works whatever claims it first among the goods its land allows.
- **Its yield** is people × the good's yield × land value × the buildings' `output_bonus`, less what a hazard on the land takes from it.
- **The king may change it** on a manor of his in a province he controls (`MANOR_FOCUS`), for the good's `switch_cost_gold` from his own purse. In the first month the new work yields nothing; it then grows evenly to its full yield over the good's `transition_ticks` months.
- **Each choice says what it changes** before it is given: what all the manor's goods are worth a month now, what they would be worth, and when. One that throws away work which yields something asks for a second press.

The chief good adds nothing to the tax.

### A province's road

The king can build one road in each province of the realm (`BUILD_ECONOMIC` with `project=road`). With it the crown's own manors there pay more tax (`road_tax_bonus`); other houses' manors pay as before. It also carries more goods between the province's market and its neighbours' ([`ECONOMY_SYSTEM.md`](ECONOMY_SYSTEM.md) §13).

- It is paid from the king's own purse, where the tax of his manors goes, and costs a fixed number of months of what it will bring (`road_payback_months`), so it pays for itself as fast in a poor province as in a rich one.
- It is refused where it would bring nothing, and where a road stands.
- It stays with the province when that changes hands, and helps whatever manors there are the crown's at the time.
- The Steward proposes the one that brings most among those the king's purse can pay. The province's card says what a road would bring, or what it brings.

### The manor's card

A click on a manor opens its card: who holds it, its ground, people, tax, goods, chief good, building slots and price, and the orders the king could give there. What the manor, a building of it or a spy's word makes or uses up of one good is told in carts, by the good's pool: its units at the good's price ([ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §10). An order he cannot give says why. Outside the realm the card tells only what the crown knows of the land ([GAME_RULES.md](GAME_RULES.md), "Sight, intelligence and the fog of knowledge"); a border manor still offers its purchase. A province's card says how many of its manors each house holds, and who controls it.

## 4. Who controls a province

The house that holds the most manors of a province controls it. A tie goes to the province's own house.

- The player is king of the realm and lord of the provinces his own house controls. He starts with the capital's province alone, and gains or loses others manor by manor.
- Control decides who gets the province's goods ([ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §3), whose the regiments raised there are ([ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §5.1), and where the crown may build or change a chief good.
- The crown controls nothing outside its realm, however many manors it occupies there. What they pay it is in [ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §3.

## 5. Orders on land

### Price

```
base  = people / 1000 × manor_price_per_1000
      + units of goods a month × manor_price_per_unit
      + what its buildings cost to raise × manor_price_building_ratio
value = base × (1 + (land value − 0.5) × manor_price_land_swing)
ask   = value × (1 + manor_markup_max × (100 − opinion) / 200)
sale  = value × manor_sell_ratio
```

The house asks more the less it likes the king. `opinion`, from −100 to 100, is that of the one who speaks for the house ([ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §4): at 100 the house asks the value itself, at −100 the full markup, and a house with no voice at court counts as 0. The house's memory does not enter the price.

### Buying land

The king buys a manor from the house that holds it (`MANOR_BUY`), at its asking price.

| Where the manor lies | Paid from | What becomes of it |
|---|---|---|
| in a province the crown controls | the king's own purse | the crown's |
| in a province of the realm next to one the crown controls | the king's own purse | the crown's |
| across the border, touching the realm's land | the treasury | it joins the province of the realm it touches that pays the most tax, and that province's house holds it |
| anywhere else, and in the wildlands | — | refused, with the reason |

- **The seller** is paid into its purse when it is a house of the realm. Its people think better of the king (`manor_trade_goodwill`), and one of them on the council grows richer (`manor_trade_wealth`).
- **A house keeps the land its soldiers stand on.** Regiments follow the control of a province, so a house does not sell the manor whose loss would cost it that control, unless its regard is high (`house_sell_keep_regard` in `data/realm/balance.csv`) or its unpaid dues pass many months of its dues (`house_sell_keep_dues_months`, the same file). Without this a king could buy a province's regiments for the price of two manors.
- **A manor bought across the border moves the border**: it is the one way a manor does. The map's borders are redrawn from it. The foreign realm's standing toward the crown does not change.

### Selling land

The king sells a manor of his to the house of its province (`MANOR_SELL`), for a part of its value (`manor_sell_ratio`), into his own purse. The house pays from its purse and cannot buy what it cannot pay. A manor pledged for a loan is not for sale, nor is one in the crown's own home province: its house is the king's own.

Land also changes hands as an offer to a house that was slow to answer a summons ([ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §5.3) and when a loan is not repaid ([ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §6.1). Houses do not trade land among themselves.

### Seizing land

The order exists (`MANOR_SEIZE`) and is switched off by `manor_seize_enabled`: it is refused, and its button is hidden. How a seizure is resolved is not built.

## 6. The MANORS view

The MANORS button colours the map by holding house, and a click on land then picks the manor under it; without it a click on land picks the province.

- The crown's manors wear the realm's colour, deepened. Every other house has a colour drawn from its name, so it is always the same one. Land outside the realm is pale, and neighbouring provinces differ in shade. The values are the `map_manor_*` rows of `data/screens/map3d/balance.csv`.
- A manor without a town shows an estate, by its chief good and the number of its people (`data/economy/manor_estates.csv`).
- **The Manor Master**, in the left column while the view is on, lists the manors: name, house and value, in any of these orders, for the realm or the whole map, for one house or all. A click on a row shows the manor on the map; a double click opens its card. Of a manor whose books the king does not see, the list, like its card, tells neither its buildings nor what it works at.

## 7. Buildings

The buildings, their costs and their yields are rows of `data/economy/manor_buildings.csv`.

### Where a building may stand

The crown builds on its own manors, in the provinces it controls (§4). A building may be begun when all of this holds:

- **The ground takes it** (`land`). The column lists what will do, and one of them is enough: the coast, high ground, a peak, a town, a chief good the manor works, or a kind of land. A fishing quay needs the sea, a sawmill a forest or a manor that works timber, a loom house sheep or a town.
- **What it builds on stands** (`prereq`), all of it, on the same manor: a market needs a manor house, an armoury a smithy.
- **There is room.** A manor has `manor_slots_base` slots, and `manor_slots_burg_bonus` more with a town. A finished building and one being built each take one. A building stands once on a manor.
- **The king's own civil goods pay for it** (`civil_cost`, in units; the player reads carts, [ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §10). Buildings cost goods, not gold.

The card lists every building the ground takes; one that waits for another is shown with the reason.

### Time, hurry and demolition

- **A work takes days** (`build_days`), and gains one each day. In a province the crown controls the townsfolk speed it: more of them build faster, up to a cap (the `artisan_*` rows), and the better the master of works, the more of that help is felt. The days a card or an order names are the days at that pace.
- **Hurry** (`MANOR_RUSH`): gold from the king's own purse takes days off a work, at `build_rush_gold_per_day` a day. One press of the card's button buys `manor_rush_days_per_click`, and he pays only for the days that were left.
- **Demolition** (`MANOR_DEMOLISH`) pulls a building down or stops a work. The slot is free at once, and `manor_demolish_refund` of what it cost comes back as civil goods, never as gold.

The news bar tells of a work on its way and when it is finished.

### What a building brings

A building works from the day it stands. What it brings is its row's columns:

| Column | What it does |
|---|---|
| `tax_bonus`, `output_bonus` | more tax; more of the chief good and of the town's trades |
| `produce_good`, `produce_units` | goods of its own each month |
| `gold_per_tick`, `grain_per_tick` | gold and civil goods each month for the king's own purse and stores |
| `lean_yield_permille` | the least its manor brings in of its chief good, per mille of a common harvest, while a hazard such as a lean year lies on the land ([GAME_RULES.md](GAME_RULES.md)); a granary's half, whoever holds the manor |
| `market_per_tick` | a wider trade for the factor, who then buys more at a better price ([ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §10) |
| `church_bonus`, `contentment_per_tick`, `unrest_per_tick` | what the church and the people think, each month |
| `defence_bonus` | the manor's defence |

The monthly gold, goods and moods, and the wider trade, count only while the crown's own house holds the manor. The rest works for whoever holds it.

In the prologue a mill or a granary on the crown's grain land also adds to the first harvest ([PROLOGUE_ACTS.md](PROLOGUE_ACTS.md) §3.4).

### Where the king names no manor

`MANOR_BUILD` without a manor takes the crown's best for the building: its grain manor with the most people that can take it, in the province named if one is (`ManorBuildings.first_site`). The council's granary and the one on a province's card (`RealmOrders.granary`) are this order; where no manor can take one it is refused and says what a manor needs.

### Buildings that need goods

Some buildings eat goods each month (`data/economy/building_inputs.csv`): a smithy needs iron, a brewery grain. They eat what their own manor makes first. At the month's end the king's own stores sell them the rest, at the good's price. A building whose whole bill the stores cannot pay stands **idle** the next month: it makes nothing, eats nothing and brings nothing, and the card says what it lacks. On another house's manor a building eats what the manor makes, buys nothing and never stands idle.

### The war workshop

A war workshop turns the king's own civil goods into strategic ones, which feed the army. It takes up to `workshop_capacity_gold` a month and makes `workshop_ratio_permille` of that, less what a poor or dishonest governor loses on the way. The king sets it to run in full, at half or not at all (`WORKSHOP_RATE`, `data/economy/workshop_rates.csv`), and it works only while his own house holds the manor.
