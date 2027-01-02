# Game Rules

This document holds how the game plays: time, the king's orders, laws, soldiers, supply, battles, sieges, the enemy, what the king knows, and the screens. Open it for a rule of play; the player's own guide to keys and buttons is [how_to_play.md](how_to_play.md).

| Section | Open it for |
|---|---|
| Rules that hold everywhere | how a value is named here, what holds in every section |
| Time | the clock, the date, the order of a day, how the story opens and what stops the clock |
| The king and his orders | how the king rules without a place on the map, how an order reaches a unit, which regiments obey |
| Weather | what it slows |
| Laws | how a decree reaches the land, what the LAWS page tells before it is given |
| Regiments and the march | units, pace, the march, attacks, camps, area tasks, the arms, recruitment |
| Drill | training: what raises it, what it is worth, how it wears off |
| Supply, hunger and conduct | what feeds a regiment, a supply line and what cuts it, foraging, desertion; the enemy's depot, road and hunger |
| Battles | when one begins, the lines, how a day is fought, how it ends, tactics, a small force, orders, reports and the result |
| Prisoners and ransom | captives, ransom, promises |
| The enemy | how a host chooses and answers, the two waves, the main host's return |
| Sieges and raids | the blockade, the king's siege, terms, walls, the mine, a storm, walling a town, raids |
| Sight, intelligence and the fog of knowledge | what the king sees, ghosts, spies, letters, hazards |
| Economy | the crown's name, a lean year, a royal relief; where the rest of the economy is |
| Development axes | Renaissance and Chivalry, and what the realm masters |
| Height and the land | mountains |
| The screens | what each screen shows |

The rites between two armies before they fight are in [BATTLE_PARLEY.md](BATTLE_PARLEY.md).

## Rules that hold everywhere

- **A value is named here, not given.** A name in `code type` with no file beside it is a row of `data/army/balance.csv` in "Regiments and the march", "Drill", "Supply, hunger and conduct" and "Sight, intelligence and the fog of knowledge", and a row of `data/battle/balance.csv` in "Battles", "The enemy" and "Sieges and raids". `battle_*`, `host_*` and `ai_*` rows are in the second wherever they are named. In every other section the file is named. A table named without a folder is in `data/army/` or `data/battle/`. A host's **doctrine** is its row of `data/battle/ai_doctrines.csv`.
- **What an order costs** is its row in `data/realm/order_costs.csv`. Every order that is refused says why.
- **The kernel decides, and the map shows it.** What the map draws of a march, a battle or a wagon changes no rule.

## Time

- **Days and months.** The clock runs in days. A month is 30 days and settles at its end: economy, morale, recovery, development, hazards. There are twelve months in a year.
- **A date is the day of its season and the year**: "Spring 32, Year 1", of the season's 90 days, on the disc of the top bar and in letters, reports, cards and hints alike. A whole month is told by its days, "Spring 31–60, Year 1". The month closes on the 30th, 60th and 90th day of a season, and the disc's hint says so. No line counts the days of the reign.
- **The clock runs at a chosen speed, and Space pauses it.** A pause holds the day where it stands, the marching columns, the couriers and the light with it, and play goes on from there. Everything on the map stands meanwhile, down to the wind and the idle soldiers, and a faint compass with a pause sign lies over it ([ART_DIRECTION.md](ART_DIRECTION.md), "Lines and marks"). A change of speed moves nothing either. There is no End Turn, and an order never starts the clock.
- **Every open page stops the clock**, and closing it puts back what was: a running clock runs on at its speed, a stopped one stands.
- **A day ends in a fixed order**: works, marches set out, couriers, the enemy's thinking, scouting, the day's movement in tactical steps with the battles in them, sieges, raids, camps and sight, supply and meals, hunger and conduct, the economy, reports; then, on the 30th, the month's settlement.

### How events open

- **The main story opens by itself.** Every event of the chapter (`data/story/chapter_events.csv`, the war's beats among them) opens the talk as it comes up. While a page over the screen keeps it waiting, a line on that page says who waits and to close it. The clock stands still until it is answered, and then goes on as it was, stopped if it was stopped. After the scenes in which a faction takes up arms it stands, and the player starts it.
- **It never opens over something else.** A battle's window or question, a report, another screen, the pause menu, a debate on the sheet or an order being written comes to its end first. What the player has just been told stands long enough to be read, the clock standing meanwhile. An event that an answer brings opens behind that answer.
- **An answer that sends the king to look at his land** opens a manor's card and stops the clock. What comes next waits until he has closed the card, and the news bar says who waits.
- **A save** made while an event waits opens to it again.
- **An ambient event** (`data/story/events.csv`) does not stop the clock. It waits with the councillor who brings it, whose portrait is marked, until the player clicks. One still unheard when an event of the story comes up makes room for it, and comes again in the first month without one.
- **A contact that stops the clock** ("The start of a battle") halts the day. The player acknowledges it before that battle's round is fought, and play goes on exactly where it stopped.

## The king and his orders

- **The player is the king** of the realm and the lord of the provinces his own house controls, at the start one ([MANOR_SYSTEM.md](MANOR_SYSTEM.md) §4). He rules from his capital and is no figure on the map: he goes nowhere the player sends him, and no rule asks where he is. That he rides out is told in the story ([PROLOGUE_ACTS.md](PROLOGUE_ACTS.md) §4, C0-28).
- **A unit of the crown's in a battle takes its orders at once and is seen as it stands.** Every choice and every order of a battle is the player's ("Battles").
- **To any other land unit a courier rides** from the capital, or from the realm's rear once that is lost: the most populous town of the first province the realm still holds (`RealmRear`). He takes the fastest route, by roads, trails and rivers, around scarps, and across water at sea pace. Weather and terrain set his pace, and he charges a fee. The order takes effect only when he reaches the column. A fleet takes its orders at once, with no courier and no fee.
- **A newer order supersedes** an older one still riding. Several orders to one unit given the same day ride together for one fee.
- **The arrival day** shown for an order is one number: the ride plus the march.
- **Whose regiments**: most of the realm's belong to its houses. A house's regiment takes the king's orders only once it has been summoned and has come (§5 of [ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md)), and goes home when he sends it or when its pay is too long behind (§8 there, "The steps").

## Weather

Each province has weather in spells, by season and terrain. It slows couriers and marches, and makes spying harder. It follows from the campaign's seed.

## Laws

- **A decree is carried by couriers.** The crown decrees economic, political and military laws. One courier rides to each province, or for a camp law to each camp and field unit. A place follows the newest decree that has REACHED it, and until then the old value. The realm shows the decreed value; each place obeys the one in force there.
- **A house in open obstruction** receives the decree and lays it aside ([COUNCIL_SYSTEM.md](COUNCIL_SYSTEM.md), "Obstruction").
- **Its price** is gold and any listed costs, and a fee per courier; then a cooldown starts. Sending again to places that were missed costs only the order's own row and the fees, and a cooldown does not stop it.
- **Its effects** are the rows of `data/realm/law_effects.csv`: a payment once, when a province's value changes, shared by population, and effects each month, by unit or by army. A scale's once-payment is per point of change, either way or only as it rises or falls: **a higher tax costs contentment** (`tax_contentment_per_point_raised`), and a cut gives back less than the rise took (`tax_contentment_per_point_cut`). Other rules also read the value in force of a law, such as `plunder`, `quarter`, `ransom` and `desertion_penalty`.
- **An answer to an event can decree a law**, which rides like any other but waits for no cooldown and is not refused for an empty treasury (`decree:`), or impose one at once and everywhere, without couriers (`law:`).

### What a law would do, before it is decreed

`LAWS` in the bottom bar opens the page (`LawsScreen`; its figures are `LawAhead`). One law is in the king's hand.

- **Its sheet** sets the month as it is beside the month at the value he chose, once every courier has arrived: the dues to the treasury, the tax to his own purse, what the houses keep, and whatever else the law moves each month. For the tariff and the grain law it says too what bread would fetch over the realm two months on, in gold a cart ([ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §13, "a look ahead"); that figure is worked out over the next moments, a mark standing in its place until it is told. It says what the men have of it while it stands, what is paid once as the word reaches the provinces, and whether contentment and legitimacy stay as they are.
- **Under that are the people it would move**, the one who minds most first, each with the points and, on hover, the reasons.
- A figure no rule can give is not shown. A law whose figures do not say what it settles says so in a sentence.
- **The councillor who minds a decree most says so once**, on the sheet, as soon as it is given: the seated one whose opinion of the king fell furthest (`LawJudgement._objection`). The line, one of `law_minds_*` in `data/council/templates.csv`, names what weighed most with him: an axis and his side of it, a development axis, or the work it makes. No model is called. Where nobody seated minds, nobody speaks.

## Regiments and the march

### Units

- **The army is split at the start into units.** A regiment too large for one unit becomes several, each with the regiment's name and its own number ("2nd (Somerlis) Horse I", "2nd (Somerlis) Horse II"). At a held town one unit at most holds the seat, for its works and garrison morale; the others quarter in camps round the town and are fed from its stores without cartage. A land unit that arrives at a town takes the seat if it is empty, else a free place round it on dry ground.
- **What a unit carries**: morale, supplies in days in hand, training ("Drill"), and a roster of people who are fit, wounded, captured, dead or released. Its strength comes from its equipment, scaled by the fit men who serve it.
- **On the map** each figure stands for a fixed number of men (`map3d_figure_men` in `data/screens/map3d/balance.csv`), the last for what is left over, and its commander is one figure more. A foe has the figures of what the crown reckons him at (`KnownStrength`).
- **Officers** are named nobles, and one person commands one unit.
- **Stances**: each regiment has a battle stance, steady by default, changed by order. One ordered in a battle holds from the next day.
- **Armies** are named groups of regiments for selecting them together, and nothing more. Each regiment keeps its own march, supply and battle.

### The arms

Each land arm has its own march, scouting and row of recruitment (`data/army/`), and matchups against every other (`army_matchups.csv`), whose mean is its base power. Spearmen are the answer to horse, halberdiers to heavy infantry, scale infantry to axemen (edges slide off the scales, points go in under them), and the infantry is the plain sword-and-shield line. No realm opens with axemen, spearmen, halberdiers or scale infantry: they are raised by order.

### The march

- **Pace** is the slowest arm's pace × readiness (supplies, morale, training) × carried load × weather × ground. Roads are faster, and height slows; so do hazards, prisoners on the march and some camp laws.
- **The way** may have waypoints. Slopes too steep, and water, narrow bays included, are gone round on the shortest path. A march sent to the water beside a shore goes to the nearest shore, and the map shows that end before the order is given. One sent out to the open sea is refused.
- **Several units, one point.** Units selected together and sent to one point each get a place of their own: side by side in a line across their way, the middle on the point, one battle cell each and two wide blocks a little more, in the order they come in from. A place on water, on closed ground or held by a unit of theirs moves to the nearest free ground in the line or behind it, never ahead. The map shows the places before the order is given, and each unit is ordered to its own. Units sent to a town take its seat and camps as they arrive.
- **No two land units overlap.** A column that meets a friendly unit goes round it.
  - **Friends who stand** are gone through where the ground, or water, leaves no way round them, or the way round leads back to friends it has already gone round on this march. It may spend a night among their tents: the one case in which two units stand closer than that.
  - **Behind a friend on the march** it waits. Of two columns that block each other for two days, one gives way.
  - **Enemies in sight of each other**, where one comes on toward the other, draw up ("When foes meet"). A column blocked at its destination halts.
  - **An enemy column** stopped by its own side near the place it is bound for, a town it besieges or its home, takes the nearest free place round it.

### Attacking a foe

An attack is a march after a foe the crown sees, carried and paid for like any march.

- **Each morning the regiment is aimed at where he stands**, while it sees or scouts him itself, or a unit of the crown's within `player_sight_km` (`data/intel/balance.csv`) of it does.
- **Nobody follows what he cannot see.** Once the foe is out of sight, the regiment goes to the last place he was seen and stops there.
- **Once they face each other** the battle begins as any other ("Battles").
- **It ends** when he is destroyed or back in his own host's camp, when the regiment is routed, or with any other order to march, stand or carry out a task. A stance or a supply order leaves it running. The news and a letter from the regiment say what ended it, except an order of the player's own.

### Area tasks

- Units can be sent to search inside a circle, or to besiege a town in it ("Sieges and raids"). A preview shows the cost and the couriers before the order is given. That a unit has arrived is never evidence that the area was searched.
- **The newest order that has reached a regiment is the one it follows.** A march, a garrison's or a seat's order ends the task it is under, a task ends the march before it, and an older order that arrives late is set aside.
- The other kinds of `data/army/task_kinds.csv`, raid and destroy, are not built: they are refused before any cost and not offered to the model (`TaskKind.UNBUILT`).

### Camps

`CampSystem`; the values are the `army_camp_*` rows. The enemy's regiments keep the same rules, but for the orders.

- **By itself** a regiment goes into camp when it has rested `army_camp_idle_days` in the field. A march, a battle, any order brought to it that it carries out, or an enemy fit to fight within `battle_sight_km` begins the count anew. An enemy who comes in sight afterwards does not undo a camp. One of the crown's that besieges a town goes into camp after `army_camp_siege_idle_days`, and no enemy in sight and none of the siege's own orders count for it. A besieger's camp gives all a camp gives, and on the map it is the tents behind his ranks, with no palisade. It is the siege's: when the siege ends or he leaves it, the camp is gone at once, finished or not, and nothing of it stays behind.
- **By order** (`ARMY_CAMP`, in the regiment's menu) it halts where it is when the order reaches it, and works on the camp from the next day, unless an abandoned one is near enough to move into.
- **A camp goes up or comes down in part of a day** (`army_camp_work_days`), step by step, and what stands of it at that hour protects. One attacked while its camp goes up stops the work and goes on with it after the battle; taking down goes on in the battle too.
- **What a whole camp gives**: defence (`army_camp_defence_permille`), less lost on the supply road (`army_camp_supply_loss_reduction_permille`), and a point of training for every `army_camp_training_days` full days its men live in it, up to `drill_training_most`. The regiment can drill there alone ("Drill").
- **Marching out** leaves the camp standing, and the men go at once. An unfinished camp leaves nothing, nor does a besieger's.
- **Taking it down** (`ARMY_CAMP_STRIKE`) takes as long as building it and leaves nothing for anyone. A march ordered meanwhile waits until it is down, and the regiment walks what is left of that day. An order to camp puts a camp that comes down up again.
- **An abandoned camp** (`AbandonedCamps`) is a finished one with nobody in it: its regiment marched out, was driven out of it or taken, or has nobody left. Any regiment, the enemy's too, that ends its day halted within `army_camp_move_in_m` of it with no finished camp of its own lives in it from that evening, with all a camp gives and nothing to build. If several do, the nearest has it, and the others count their own days. It falls down `army_camp_abandoned_days` after it was left. The king's map shows those on his own land and those in his men's sight.
- **Where there is none**: on mountains and peaks (`army_camp_blocked.csv`), and where the ground rises more than `army_camp_max_slope` within a cell of the march's grid. The menu says so; a regiment told to camp on the march finds it out where it halts, and writes. A regiment quartered at a town, a town's militia and a fleet make none.

### Recruitment

- **A regiment is raised** in a held province from rural or urban people, assembled at a town over time, and paid for once. Reinforcement fills spare gear first. Where the crown may recruit, and how its men are paid, is in [ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §5.1 and §5.5; the companies for hire are in §5.6.
- **A new regiment is named** for its muster town and its arm. While another bears that name, whole or in its numbered parts, it is the 2nd, the 3rd and so on (`ArmySplit.free_label`).
- **A levy pauses** while its regiment is away or in battle, or while the muster town is in other hands, and goes on afterwards. It does not wait for the regiment's commander: recruits join a regiment whose commander is dead, wounded or taken, and the next levy may bring a new one.
- **A levy that cannot be finished ends by itself**, on the day its regiment is lost for good: it surrendered, for a captured regiment never comes back; it has nobody left; or the militia it was for stood down. The men go home to their province, the gear goes into the muster town's strategic stores at the price paid for it, the gold is not returned, and the marshal writes. Gear in a town the crown has lost is lost with it.
- **A regiment with nobody left** is under no order from that day: its area task and its battle tasks end, its supply line closes (what it cost this month is still in the Marshal's report), and a courier on his way to it turns back; the king reads that the order never reached it. It may still be raised anew, under a new commander, in the town where it stands, and begins with none of these.

## Drill

- **Training is each regiment's own**, 0 to 100. It weighs in every battle (`army_training_base_permille`, `army_training_step_permille`) and in the pace of a march. The player reads it on a regiment as a word (`army_training_grades.csv`).
- **The army's quality** on the realm's page is the mean training, by men, of the land regiments that take the king's orders today: the crown's own, a hired company, and a house's while they serve him. The militia of a town is not in it. Nothing writes it: it rises as they are trained, and sinks when men who never drilled join them.
- **A drill** (`LEVY_RAISE`) trains all of them at once by `drill_training` points, none past `drill_training_most`. Those who fight or hold a town under siege do not drill; one on the march, before a town of the enemy's or cut off from its supply does. It costs `drill_gold_per_1000` for every 1,000 men who drill, supplies and `drill_unrest` unrest, needs no courier, and can be given again after its `cooldown_ticks` (`data/realm/policy_actions_domain.csv`). When nobody would gain by it, it is refused.
- **One regiment alone** drills in its finished camp (`ARMY_DRILL`, in its menu): the same points up to the same most, at the same gold for its own men, with no supplies and no unrest. Each regiment waits its own `cooldown_ticks` (`data/council/policy_actions_court_additions.csv`), apart from the army's drill, and may march off the same day. It must take the king's orders, and be neither in a battle nor holding a town under siege.
- **Living in a camp** teaches a little by itself ("Camps"). A company hired with more training than `drill_training_most` keeps it and gains nothing by either.
- **Answers to events** train the same regiments, or let them go slack (`training:<points>`), wherever they stand. No answer takes one under `forage_training_floor`.
- **It wears off**: a point every `army_training_wear_months` months, for every regiment of the realm, down to what it opened with; a hired company keeps what it came with. An empty Marshal's seat costs more ([COUNCIL_SYSTEM.md](COUNCIL_SYSTEM.md), "Filling a seat").
- **The Marshal worries** when the army's quality is under his line in `data/council/concerns.csv`, from the month the council hears of the muster in the west.

## Supply, hunger and conduct

### What feeds a regiment

Supplies are eaten a day at a time.

- **At a town** a regiment tops up from that town, then the capital, then the crown's stock in the nearest towns. Shut up in a besieged town, it has that town's stores alone. What the army takes of a house's goods is bought ([ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §10, "What the army buys from the houses").
- **On a supply line** its wagons follow it from a town along the roads (below).
- **On the march through its own realm** the towns it passes feed it (below).
- **Otherwise** it eats what it carries.
- The war workshop turns goods into army stores ([MANOR_SYSTEM.md](MANOR_SYSTEM.md), "The war workshop").

### Worn gear

A month in the field wears out what the men fight with (`ArmyGear`).

- **What is worn.** Each man of a regiment under the king's orders, a house's that serves him among them, wears out `army_gear_permille` thousandths of a unit of strategic goods ([ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §10) in a month of days in the field, the days that pay counts as such (§5.5 there). At home, at sea and in a town's militia nothing is worn. The army's wear is added up and rounded down once.
- **When.** At the month's end, after the court is paid and before the markets take their month and the men are paid.
- **In four steps**: from the stores, as far as they hold over `army_gear_food_kept` months of what the regiments under the king's orders eat; then from the markets; then from the stores again, down to `army_gear_food_least` months of that food; and only what is still missing goes short.
- **The stores** are the crown's strategic goods, then the king's own. What lies in a besieged town is left there, and counts neither as food kept nor as goods to spare.
- **The markets** (§13 there) sell at what the crown pays for goods, and only with what the treasury holds over what is set aside and the pay the month's end will ask: the crown's pay for the days the month has counted, and what it still owes its men. Each regiment's part is bought first in the province it stands in, then from the rest of the realm, the cheapest first, and the gold is spent in that order; a regiment abroad buys in the rest of the realm at once. No market sells more than it has for sale, and a province whose seat is besieged or held by force sells nothing.
- **What is not made good** falls on the regiments by their part of the wear. Each that goes short loses `army_gear_short_training` points of training that month, never under `forage_training_floor`. When any of them lost a point, the Marshal's report of the month says how many carts were missing.

### A supply line

- **The load the king chooses is what reaches the unit.** The line loses a share to distance, hazards and enemy action, and to a Marshal of little skill; the town sends as much more. So both cost stores and cartage, not hunger. What a Marshal steals is not made up.
- **Which town**: only one no farther from the capital than the column is, give or take `supply_ahead_km`. When the column turns back behind its town, the line stands still until it is past it again.
- **An enemy within `supply_cut_reach_m` of the road cuts it.** The Marshal's letter, the regiment's card and the maps say where, and who it is: the garrison of a town, or a host in the field. They say what helps too: take that town, drive the host off, or draw on another town, if one has an open road. An enemy the crown neither sees nor has word of at that spot is called one we have not seen, and nothing else is told of him.
- **A new supply town that has fallen** by the time the courier gets there changes nothing: the unit keeps the line it has, and the king is told why.
- **An old supply town that falls** while the courier with an order for a new one still rides ends the old line, not the order: the unit is fed from the new town once the courier is there.
- **When the town can feed its lines for only a few days more** (`supply_warn_town_days`), the Marshal writes, and says who can take over: the nearest town behind the regiments whose road is open and that can feed them all for `supply_next_town_days`, or several where none can feed them all. For each town it names the letter has one order. It gives that town its share of the king's regiments that draw on the failing one as he reads it, each at its present load, and costs a warrant and a courier for each. Where no town will do, the letter says whether a road is cut, the stores are too small or none is near enough.

### Fed by the towns it passes

A column that marches through its own realm is fed with no order given (`TownsOnTheWay`).

- **Each day** a regiment of the crown's on the march in its own realm, whose load lacks `way_feed_room_days` of food or more, fills it from the nearest town of the realm within `way_feed_reach_km`, then from the next. The food comes from the stores a regiment in that town would eat, at the same price.
- **A town keeps back** `way_feed_kept_days` of what the regiments that camp by it and the supply lines that draw on it use. When several columns ask for more than it can spare, each gets its share by what it lacks.
- **Nothing comes** from a town under siege, one a foe holds, or one with an enemy by the way.
- **What the king sees.** No letter tells of it; a column that runs short is told as before. The march's confirm names the towns that will feed it and counts the days short after them, as the stores and the foes stand now. It lists for a supply point only the towns whose wagons could follow, and says why when none could. On the map the town's carts go out to the column the day after and come home empty.

### A town the enemy has taken

It feeds him, not the crown.

- What its stores held, the crown's, the lord's and the house's, passes to whoever holds it, as one. His share of the month's strategic goods of the manors he holds with it goes there too ([ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §3, "Land taken by arms"). A manor the crown gets back pays the realm again, though the town is still his.
- It tops up no regiment of the crown's, and no supply line draws on it. A line that did ends, and the Marshal writes.
- With no town of the realm left, goods that would have landed in one are lost.
- When the occupation ends, what is left there is the crown's; when the town has become the enemy's for good ([ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §3), it goes to his host's depot, and his garrison there is fed by its realm.

### Hunger, foraging and desertion

- **A regiment that runs short loses heart every day**: slowly with under `army_supply_low_days` days of food, faster with none, when its men may also desert. One that is brought its whole ration that day, by its line, the town it camps by or the towns it passes, does neither, whatever it holds. Its card still shows the empty stores, and it still marches and fights as one that has nothing in reserve.
- **A hungry column slows.**
- **On enemy land** the `plunder` law permits foraging. Without it a unit forages anyway when supplies or morale fall below a line (desperate). On the land of a foreign realm that is no enemy it does so only with nothing left to eat, whatever the law. Foraging strips the province's food for months and lays a Raided hazard on it. Foraging the law does not permit causes incidents too, and on a third realm's land a grievance. The laws `no_havoc`, `protect_church` and `protect_women` soften it.
- **On home land** men **desert**. Each of three causes is enough, and those that hold add up: low morale (`desert_morale`), nothing left to eat, and pay too long behind ([ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §8, "The steps"). The `desertion_penalty` law scales it.

### Letters on hunger

A letter on hunger, a cut road or deserters keeps the news of its day, and below it tells how things stand as the king reads it.

- **Once for all of whom it is true alike**: why the regiments go short, why more men will desert, and which town can feed them. Then a line for each regiment it names, with its men, its food and how many deserted.
- **Its orders.** One sends all whom one town can feed there, for as long as `supply_warn_town_days` at the least. A regiment that no town can feed where it stands may be called back to the nearest town with stores. Where men desert, the letter also offers the decree that hangs deserters, at the price and under the refusals of any decree.
- **The Marshal's monthly report** says that all is well only where no regiment is in trouble and no town runs low under a supply line. It names each such town with the regiments it feeds, from the day he warned of it until its stores have recovered (`supply_recovered_days`), unless another town is ordered already.
- A regiment that is no more is said to be so, and nothing is offered for it. The plunder and the havoc of one regiment on one day are one letter.

### The enemy's depot and his road

**The depot** (`HostDepots`). Each host of the invasion, the main one and its reserve, has a depot at its camp beyond the border.

- It is full when the host comes to the camp: its doctrine's `depot_days` of the whole host's food. At each month's end its realm brings `host_depot_refill_days` more, up to that.
- The columns come to the camp with a campaign's supplies in their own trains. What a host needs to fill them again before it sets out is taken from its depot, and it does not set out before that holds `host_set_out_days`. At the camp itself its realm feeds it, and the depot is not touched.
- **A guard stays at the camp** when the host sets out: of its columns the one with the fewest fit men (`EnemyGarrison._leave_guard`). It marches nowhere, its realm feeds it, and it fights whoever comes to the camp. When the host is home again it is the host's own once more. A host of one column leaves none.

**The road** (`HostRoad`). Over the border a host of the invasion eats by a road, the mirror of the crown's supply lines.

- **It runs** from the depot by the courier's roads to the column with the most fit men, through the town the host took last, if it holds one or left a garrison in one. A garrison it left eats by the same road as far as its town.
- **Its wagons** bring each column within `host_ration_reach_m` of that one, from one side of the camps round a town to the other, its day's food, and a fifth more while it carries less than the days a campaign starts with (`army_start_supply_days`). What the road's length, its robbers and its hazards take is loaded besides. The town's stores pay first, the depot the rest.
- **A regiment of the crown's within `supply_cut_reach_m` of the road cuts it**: any land regiment with men fit to fight, but no town's militia, no captive, and not the garrison of the town the host lies before.
- **Where it is cut** decides what is left. Before the town, the host still has the town's stores; between the town and the host, it has nothing and eats what it carries. A host in the camps of the town it holds is never cut off from that town.

**Without a road.** The foray has neither depot nor road, and lives off what it carries and plunders. The rebels have no depot either: off their own land they have only the stores of a town they took.

### Burning the camp

`CampBurning`. A regiment of the crown's can be sent over the border to burn the depot. It is a march with an errand (`ARMY_MARCH` with `burn`, the host whose camp it is), carried and paid for like any march, from the button on the card of the camp.

- **Before the order is given** a sheet names the regiments the crown could send, the nearest first, and says for the one chosen: the days the courier takes and the march, whether the food it carries lasts there and back, whom the crown knows to stand at the camp, and how near the nearest town of that realm is. It says besides what the host loses by it. The crown must know of the camp, a fleet cannot go, and a camp that is burned already is not burned again.
- **It burns at the end of a day** on which the regiment stands within `camp_burn_reach_m` of the camp, in no battle, and no enemy column able to fight stands that near. The guard stands that near, so it must be beaten first, or be gone. Its commander may give terms before the battle as any other does; it stays at the camp under them, and keeps the fire off until the truce is over.
- **What it does.** Nothing is left in the depot, and the realm brings nothing for `host_depot_burnt_days`. A host in the field has then only the stores of the town it holds and what it carries. A host at its camp does not set out before the depot holds enough again.
- **The errand outlasts** a battle on the way and a halt: the regiment marches on. It ends when the camp has burned, by its hand or another's, when the regiment falls back, is taken or has nobody left to fight, and with any other order that ends an attack ("Attacking a foe"). After the fire, or before a camp that is burned already, the regiment stands where it is. A letter from it says how it went, unless a newer order took the errand from it. A regiment that has the errand is not sent a second time.

### Laying land waste

`ScorchedLand`, order `PROVINCE_WASTE`. The crown can burn the stores and fields of a province of its own, so that a hungry host finds nothing there to eat.

- **By courier.** The card of a province offers it while the crown knows of an enemy's camp or sees one of his columns, on a sheet that says what it brings and costs. Nothing burns before the courier is there. If the province is lost by then, nothing burns at all, and a letter says so.
- **A house in open obstruction** receives the order and lays it aside, as it does a decree ([COUNCIL_SYSTEM.md](COUNCIL_SYSTEM.md), "Obstruction"): nothing burns, a letter says so, and the order may be sent again. The sheet says so beforehand, and names only what is paid all the same: the courier and what the council thinks of it.
- **What it brings.** The day he arrives the province is stripped bare: nobody can forage there, and a raid takes gold but no food. It comes back like any stripped land, by `forage_recover_permille` a month.
- **What it costs.** The Chaplain is against the order and the Marshal for it, from the day it is given (`order_costs.csv`). When the land burns, its manors that no foe holds lie under the hazard `Wasted` and yield less grain, cattle and sheep for as long as that lasts (`hazard_kinds.csv`); the people take it ill (`waste_contentment`, `waste_unrest`); and so does each member at court of the house that controls the province (`waste_house_opinion`).
- **What the player sees of it.** The province's card says that it was laid waste and in how many months the land is whole again, whoever holds it. On the campaign map its fields lie burned and the open grass in patches; woods, rock and houses stand. It heals over the same months.
- **It is refused** while the crown knows of no enemy, for land that is not the crown's, for a province stripped to `waste_bare_permille` or more, and while a courier already rides there with it.

### When the enemy goes hungry

A host whose road brings too little goes down by steps, by the days of food all its columns hold together (`HostHunger`).

| Days of food | What it does |
|---|---|
| under `host_forage_days` | **lives off the land** besides |
| under `host_half_ration_days` | is on **half rations**: it eats half, stands where it is, storms no town, calls no column to a fight, sets out for nothing new and chooses no target |
| less than one | has **nothing**; once that has gone on for `host_empty_days` it goes home |

- A step down comes at once; a step up needs `supply_recovered_days` more in hand than it takes.
- Its columns lose heart by the crown's own rules, and its starving men desert as the crown's do, under no law of the crown's.
- The rebels off their own land go by the same steps. The foray turns for home as soon as its hungriest column has under `ai_retreat_supply_days`.

### The errands of a hungry host

`HostErrands`. A fight comes first, then the road, then food, then the host's target.

- **The road.** While a regiment of the crown's cuts it, the host sends the columns nearest to it, as few as its commander would take that fight with (the doctrine's `engage_odds_permille`). It sends none when all it can spare would not do, none on half rations, none against men in a town, who are driven off by a siege and not by an errand, and no second party while the first is fighting there.
- **Food.** From the first step on, half of the columns it can spare, rounded down, go to the nearest of the crown's provinces beside the one it stands in (`host_forage_provinces`), and come back once it is fed.
- **Who never leaves**: the column its wagons go to, and those that keep the town it lies before or holds.
- **Living off the land.** Each hungry column takes from the crown's province it stands in, by the rules of the crown's own foragers but under none of the crown's laws. The day's yield is shared by need, the land is stripped by what is taken, and its manors are Raided from `forage_hazard_strip_permille` on. A raid finds so much the less food on stripped land. Two provinces feed the main host about half in summer and hardly at all in winter.

### What the king knows of the enemy's food

`EnemyFood`.

- **News of a host over the border** comes on each day the crown sees one of its columns, or a spy counts one: how well it is fed in a word (enough; short, from the first step; starving, from half rations on), where it stood, and the town it had taken. There is none of the foray, which has no road. The news is forgotten after `ghost_keep_days`, and once the host is at its camp again or has no men left. A garrison it left in a town makes no news of its food.
- **The map and the WAR ROOM's table** draw the road by that news: from the host's camp to the place where it was last seen, with the age of the news, and in dashes beyond a regiment of the king's that cuts it. The camp has a plate of its own. The table shows what of it lies on the laid sheets, as a line with bars across it, which none of the crown's own lines has.
- **The host's card** says the same, with the marshal's judgement. The camp's says what a spy last counted in the depot, that the realm fills it each month, how old the news is, and what a regiment on the road does. Once the king's men have burned it, both cards say so, and the camp's says from which day it is filled again.
- **Only a spy** within `spy_radius_km` of the camp counts the food in its depot, an estimate that stands for `foe_count_keep_days` (both in `data/intel/balance.csv`).
- **The day's letter of the enemy** tells what is new: a road found, cut or open again, a host that goes short, starves or recovers, and one that goes home for hunger. Of a road cut or open again it tells only what the road on the king's map shows too.

## Battles

A field battle goes through these steps: foes meet; both sides form their lines and face each other for a day; the rites ([BATTLE_PARLEY.md](BATTLE_PARLEY.md)) and the choice of tactics fill that day; then the lines close and fight a round a day until one side is beaten or leaves. A storm of a town ("Sieges and raids") and a pursuit have neither lines nor tactics.

### When foes meet

- **Foes draw up as soon as they see each other**, and both sides see as far (`battle_sight_km`). When a crown land unit and an enemy land unit with fit men are that near over open ground, and one of them marches toward the other, both halt where they are, at any hour of the day. The battle begins with its place halfway between them, and from the next day they step to their lines. A pair that comes in sight of a field battle already begun joins it.
- **Marching toward him** means that the stretch it walks and the end of its march both lie within `battle_sight_ahead_deg` of the straight way to him, on the road it set out on that morning.
- **These come to battle only in contact**, within `battle_contact_km`:
  - a garrison, which waits at its town;
  - whoever is on his way out of a battle or home, and whoever rides after him;
  - two who both stand where they are;
  - whoever only passes, or goes round a camp, on a march that ends elsewhere;
  - foes with closed ground between them.
- **Whoever is in contact fights**, whichever way he goes, and there too the battle's place is halfway.
- **One who has lost the will to fight seeks no battle.** A unit whose morale is at or under its breaking point (`battle_break_morale`) begins none with a foe who stands or keeps his camp, and the two let each other pass. A foe who is on the march, or was halted before him on one, fights him all the same, and so does the crown's own unit with an order to attack, however worn it is. Once his morale is over that point he fights as anybody does.
- **A siege holds its units at their posts**: neither the besiegers stationed at the town nor its garrison, on the seat or in the camp, joins a battle nearby. A foe who comes to them, a relief for one, is fought as ever.
- Who is an enemy is in "Sight, intelligence and the fog of knowledge".

### Who joins, and battles that merge

- **Reinforcements.** Friendly units within `battle_contact_km` of a unit in the line join until a side has `battle_max_units`. Those already there when the battle starts come in at once, before a pair of them opens a battle of its own. One whose morale is at or under `battle_break_morale` does not join.
- **Two battles merge** when foes across them touch or shoot at each other, unless one of them is already decided.

### The lines

- **A field battle stands on cells.** Every unit holds one cell of `battle_cell_m`, whatever its arm or headcount. A side has a front of up to three cells and a second line of up to three behind it, and the two fronts stand face to face. Foot and horse take the front, archers and guns the second line, or the front when nobody else is there. A unit with no cell waits off the field. Ground that is closed takes a file away from both sides.
- **The field** lies between everybody who meets there on the day of contact. The units still on their way to a line take its files in the order in which they come, so that friends do not walk through one another.
- **When a front cell empties**, foot or horse from the second line, then from off the field, steps into it, at most `battle_deploy_step_m` a day, so it fights there the next day.
- **The stand-off.** The two fronts form `battle_standoff_gap_m` apart. They stand drawn up when every unit of both fronts is in its cell, or `battle_form_wait_days` after both fronts had one that was: nobody waits longer for a straggler, and the second line holds nobody up. Drawn up, they face each other for `battle_standoff_days`. Then the lines close, on the first day somebody may attack, and stay closed.

### A day of fighting

- **Units fight in pairs.** Each day every front unit fights the foe it is set to face ("Tactics"), or the one opposite, on a draw of its own. Several may face the same foe, who is then beset: he fights one of them, the one he faces if he can, and the others strike him on the flank. Only those two, with whoever strikes on the flank, bear its losses: what happens elsewhere on the field does not thin them.
- **A round compares** the strength of its two sides: equipment, identity (nobles fight better), training, morale, discipline, supply, terrain and height (higher ground helps, up to a cap), arm against arm (`data/army/army_matchups.csv`) and the chosen action. Losses are whole people, shared out fairly.
- **On the flank.** A front unit with nobody opposite strikes the nearest fight on the flank, and the unit struck there keeps only a part of its strength: its tactic's `flanked_permille`, or `battle_flanked_permille` when it has none.
- **The second line's** archers and guns add `battle_reserve_permille` of their strength to the fight before them, and lose nothing. A unit kept in reserve strikes nobody until it is committed, but defends itself against a foe opposite.
- **Where both of a pair would hold**, the unit of the side that came to attack closes with the other all the same, unless it is kept in reserve; both keep to their tactics and lose heart as holders do. Any other pair in which nobody attacks is not fought.
- **Until somebody is in contact or in range** there is no draw, no verdict and no loss, in the field and at a town alike.
- **Ranged fire.** From the second line bows arc over their own front. Cannon fire flat, through the lanes between front units, and wait while a friend is still walking to its cell there. Outside the lines a shooter strikes at `battle_ranged_reach_m`. A shooter that a foe attacks hand to hand defends itself.
- **A cavalry charge.** Horse in the front of a field battle whose tactic is a charge, frontal or in waves (any that attacks, if it has no tactic) charges the unit opposite, with its shock, on the day the lines close if it stood in them, else from the day after it formed. It keeps its cell. The unit struck takes more losses in that round (`battle_context_shock_permille`); when it is of spearmen or halberdiers (`braced` in `data/army/army_matchups.csv`), who set their weapons against the horse, the horse themselves take more too (`battle_context_braced_permille`), and the choice of tactics says so before the player orders it. After a charge it regroups for a day, and charges again the day after. A storm has no charge, and two units of horse that ride at each other fight by "Horse against horse" instead.

### Breaking, and how a battle ends

- **A unit breaks by itself** when its morale falls to `battle_break_morale` (lower where its realm has mastered the knights' oath, "Development axes"), when it has no fit man left, or when its fight ends in a rout (`battle_outcomes.csv`). It gives up its cell and flees, and no order turns it back into that battle. One with no town to run to is out of the battle where it stands.
- **A side is beaten** when half the units it brought have broken, or when one has and none is left standing. A unit that left on an order has not broken, and one already that worn when it met the enemy does not count among those brought. When both are beaten on one day, the side with more fit men standing holds the field, the defender when they are equal.
- **A draw.** A field battle that has fought `battle_max_rounds` rounds is a draw: the attackers march off and the defenders hold the field. Storms and pursuits have no such limit.
- **Whoever flees or marches off so** enters no battle for `battle_disengage_days`.
- **Units a battle leaves standing on one another** open out to free ground.

### Leaving, and the pursuit

- **Nobody leaves for nothing** (`BattlePursuit`). On the day a unit sets out from a field battle, on an order, by its stance, for home or broken, the foes who stand strike it once as it goes. Nobody has to order the pursuit, and those who hold or fight by a tactic that holds ride after it too.
  - **Who strikes.** When a whole side leaves, every unit of the other that stands goes after the nearest one that nobody goes at yet, those left over after the nearest; when only some leave, one goes at each. A unit in reserve, on a town's seat or more than `battle_sight_km` away stays.
  - **How hard.** The strength of the two decides, with a draw, as in a round, at `battle_context_pursuit_permille` of its losses and `battle_pursuit_blow_permille` of that. The pace of the slowest arm on each side counts: horse ride down foot (up to `battle_pursuit_pace_max_permille`), and foot hardly reach horse (down to `battle_pursuit_pace_min_permille`). Before the lines have closed only `battle_pursuit_apart_permille` of the blow lands. No unit loses more than `battle_pursuit_loss_max_permille` of its men to it.
  - **What it is not.** Who strikes loses nobody. It is no round of the battle: a field left before the first round is a field nobody won, struck or not, and the letter says that no battle was fought there. It costs men alone; the morale and the stores a withdrawal gives up are as they were.
  - **Whom it spares**: one the terms or a truce protect, one whose foe is held to restrained tactics, a force that harries, the attackers a draw sends off, and whoever leaves the storm of a town.
  - **What the player is told.** The order to retreat says how many men it may cost, by the numbers and the arms the foe was seen to bring, his men as good as ours, and the battle's next letter says how many it did.
- **The way out goes round the field, not through it.** A unit first falls back two cells behind its own line, then takes a road that keeps off the cell of every foe who holds his ground, those of a battle beside this one too, and only then the road to its town. It looks again each morning for a foe who has since come to stand across the road. A road that meets no foe is walked as it is, and so are the waypoints of a march order. When the ground and the foes leave no way round on any side, it breaks through on the plain road. A foe who rides after it can still cut it off during the day.
- **Nobody of its own battle holds a withdrawing unit**: its foes cut it down, they do not pin it. Withdrawing or routed units stay contactable until they are actually apart.
- **Farther than that one blow only a pursuit order goes.** A unit under one steps toward the nearest enemy it may follow, at most `battle_deploy_step_m` a day (a ranged unit until it is in range), and strikes when it arrives. Where none is ordered the leavers are not struck again, even when their road passes close by.
- **A pursuit order's** distance and provinces bind it: outside its provinces the unit follows nobody and only defends itself. The pursuit of a unit ends when it is apart from its foes, or reaches the town it runs for or the camp of its own side there.
- **When nobody attacks.** A day also counts as one on which nobody attacks when no pursuer can step closer, or when at a town no stormer finds a way to the defenders. A battle in which a unit withdraws and nobody attacks, or no attack can close, ends once it has stood `battle_quiet_end_days` so. Its withdrawing units are let go and keep their march, drawn into no new battle until they are apart from the units they left or their march ends.
- **A march a battle stops waits for its end**, of a unit that met the foe and of one that came to help alike. The crown's unit that keeps the field goes on the next morning, by the way and to the front it was ordered, unless a newer order has come. One that falls back, beaten or by its stance or on the king's word, gives its march up. The battle's letter says of each which it is, and offers the march of the second again.

### Orders in a battle

All are received at once, and each is paid but the offer of surrender.

- **To the whole side** (`data/battle/orders.csv`): attack, hold, reward the men, retreat, or offer to surrender.
- **To one unit** a task (`data/battle/behaviors.csv`), against a named enemy or any: pursue (within a distance or provinces, if the player sets them), withdraw, advance, defend, flank or charge.
- **Where units have tactics**, attack and hold are given only to turn back a retreat, and a unit with a tactic takes no task but to pursue or withdraw.

### Tactics

In a field battle each unit of foot, horse or archers fights by one tactic (`tactics.csv`); guns have none. It is settled in the stand-off, after the rites, and no order, event or courier alters it. One thing does: horse that envelop go over to the frontal charge once half of their men are gone (`middle_permille`), for they have no middle left to send in. An agreement with the envoys ends the battle before any tactic is chosen; a later battle asks anew.

- **The eight.** Foot guard the flanks, advance, or close up and hold. Horse charge the front, charge in waves or envelop. Archers loose in volleys or shoot at will. Each has its attack and defence, what is left of it while another unit strikes its side, and what its attack is worth against each other tactic (`tactic_matchups.csv`), beside the matchups of the arms. A unit with fewer men than its `min_men` cannot take one: waves need 600, an envelopment 800. An envelopment also needs the chivalry axis at tier 2 (`needs_axis`, `needs_tier`), so it stands grey in the panel until the realm has it; DEV MODE opens it to the crown. A unit of the crown's that can take none of its arm's, such as horse held to restrained tactics without the envelopment, goes into the battle without one, every tactic grey in the panel, and fights as its side is ordered. None may win more than 60 per cent of even fights against the other seven (`tools/balance/tactic_sweep.gd`).
- **The player chooses, in every field battle of the crown's.** The clock stops on the day the lines stand drawn up, and a panel at the map's left edge offers each of his units its tactics, its commander's own pick already set, so that **To battle** alone is an answer. Pointing at a tactic lays its places on the ground and tells its figures, what it beats and loses to, and why it cannot be taken; choosing it makes the men walk into it. A unit that joins later fights by its commander's pick.
- **Whom each unit faces is the player's to say.** Beside a tactic each unit needs one foe to face, chosen on the map: the units of his front line are ringed there, and a click takes one, and one only. Where there is but one, he is set already. Several units may take the same foe. **To battle** stays shut until each has one. Where the map could not open there is nothing to click, and it asks for none: a unit with no foe named faces the one opposite, as does a commander left to himself.
- **How a commander picks**: by the arms he sees in front of him, by his boldness, and less than by the arms by whether his side attacks (`battle_tactic_stance_permille`).
- **Leave the rest to the commander** takes the tactics as they stand set, and gives that battle's later events to the commander of the unit each concerns. He answers by the scores in `battle_event_choices.csv`, his boldness, his compassion, his skill at war and his unit's morale, and the battle's report says who gave each order. A battle merged into one that was not left to him asks the player again.
- **Attack or hold** is the tactic's own (`stance`). When no unit of either side would attack, the side that brought the battle goes forward.
- **The rides.** Against foot and archers horse that envelop ride round the foe's sides. Horse in the second line ride out to it as well, at a foe with a side open, at the end of his line or beside an empty cell; a charge is the front's alone. After a ride they stand for its `rest_days`.
- **The foe's tactics are not shown.** The crown's commander says once what he expects of the foe's largest front unit. He is right at `battle_hint_permille`, more often with martial skill and when a spy has lately written from near the field, between `battle_hint_least_permille` and `battle_hint_most_permille`; how sure he sounds goes by his skill alone. The foe's men take their arrangement on the map only once the lines have closed. Horse that ride at horse show theirs as they set out: they ride into it before the charge.
- **The report** names, once the lines have closed, the tactic of each own unit and those the crown saw the foe use, and says whether the commander's word was right.

### Horse against horse

Two units of horse, each with a tactic, that face each other in a field battle ride at each other (`BattleTacticUse._clash`).

- **They break hearts, not bodies.** Riders in armour who pass at the gallop are hard to kill: both lose only `battle_context_clash_permille` of a round's men, and `battle_clash_morale_permille` of its morale. Such a fight ends when one of the two loses heart.
- **They keep the open ground between them.** When the lines close, two units of horse that ride at each other stay where they are drawn up, for they need the way to run up. They fight a round every day, with no day of rest.
- **Which tactic beats which**, all else even (`tactic_matchups.csv`): two of a kind are even. Waves have a clear advantage over a frontal charge, whose men come home in disorder as the next wave is on them. An envelopment has a great one over a frontal charge. Waves and an envelopment are close, with the envelopment a little behind;
- **unless its wings go wide**: they swing out past the second wave and come in as it is home again, when their commander is the abler in war by `battle_wide_arc_martial` or the crown's spies have lately written from near the field. Then it has the better of them (`battle_wide_arc_permille`).

### A small force

`SmallForce`. A side of the crown's with fewer than `small_force_men` fit men, all its units together, cannot form the eight tactics in a field battle. It has four choices of its own in their place, the rows of the arm `force` in `tactics.csv`.

- **One choice for all its units**, guns too, made once, on the day the tactics are chosen. Who joins later fights by its commander's pick.
- **The enemy's number** is what the crown's scouts reckon (`Sight.about`, the number the map writes over his units), never the true one.
- **In the tactics panel** the four stand by name above the closed tactics of the units, with the commander's pick set, the chance of a night raid or a break-out in words, and what failure means. To a larger force they are shown closed. One that cannot be taken says why.
- `tools/balance/small_force_sweep.gd` measures the four against enemies of every size: neither of a pair is the better one every time.

**Against an enemy up to `small_force_outnumbered_permille` of our number** (that number itself counts here):

- **Harry**: the force strikes and draws off. Its attack is weaker, it takes `harry_loss_permille` of its usual losses, and each round costs the enemy `harry_foe_morale` more. It may leave on any day with no loss of morale or supplies. A victory in which every unit harried brings no plunder.
- **Night raid**: one draw, at `night_raid_permille` for a plain commander, better with his martial skill and boldness. If it comes off, the enemy loses morale and fights his first rounds at `night_raid_won_permille`; if not, the force loses morale and fights its first at `night_raid_failed_permille`. Both are counted by rounds fought, however long the lines wait to close. If the force wins, or the enemy leaves it the field, the commander gains `night_raid_prestige`.

**Against a stronger enemy** an ordinary retreat is closed from the day they meet until the choice is made: no order and no stance takes the force out.

- **Break out**: one draw, at `break_out_permille` against twice our number, worse for each further multiple, better with horse and the commander's martial skill. If it comes off, the battle ends, the force makes for the nearest town of ours with part of its men and stores lost, and enters no battle for `battle_disengage_days`. If not, nobody gets away: where the nearest enemy unit gives quarter, `break_out_failed_dead_permille` of the fit men fall and the rest are its prisoners, else all die.
- **Die where they stand**: stronger in attack and defence, the force never breaks, retreats or surrenders, and whoever was leaving turns back. A round that would rout others costs it `last_stand_overrun_loss_permille` of the men still standing, any fight at least one, and no number of rounds makes a draw; each round costs the enemy `last_stand_foe_morale` more. It ends when one side is gone or the enemy leaves. When its last fit man falls the wounded die too, and nobody is taken. If it wins or the enemy leaves it the field, the commander gains `last_stand_prestige` and its units `last_stand_training`.

**Around it:**

- An army that chose among the eight and is worn down to a few men keeps its tactics and may retreat.
- Somebody the story still needs neither falls nor is taken with a force that is lost to the last man: he gets away, out of the war (`StoryPeople`).
- **What is told.** A night raid's outcome has a letter the day it falls. A break-out ends the battle, with its letter and its result. The other choices are told in the battle's next letter.
- **The warning.** The confirm of a march says when a small force would pass within `battle_sight_km` of a known enemy of more than twice its number, those within `battle_contact_km` of each other counted together, and that it could not retreat from him (`SmallForceMarch`).

### Battlefield events

Authored decisions can arise during a battle (`data/battle/battle_events.csv`: reserves, abandoned food, wounded withdrawal), put to the player.

- A battle has at most `battle_event_max`, at least `battle_event_gap_rounds` rounds apart; those of a battle merged into it count. A unit that broke gets none.
- Only a unit that joins after the day of contact, or after the first blows, is a reinforcement.
- **The nobles who ask to charge** are a mounted unit with nobles that stands formed in its cell and is not leaving. They ask only where the charge could be granted: not while the units fight by tactics, nor against the terms agreed. In a storm nobody asks.

### The start of a battle

- **A contact stops the clock**, with a notice of both sides, only when it is the first of its struggle, or when the odds are bad for the crown: its share of the power, as its commander sees it, is `battle_stop_odds_permille` or less. Any other battle begins without a stop: its tag stands over the map at once, and its letter goes to the log. The rites, the tactics and the events of a battle stop the clock in every one of them, but for the events of one left to its commander.
- **A struggle** is the crown's battles with one foe, each within `battle_struggle_km` of an earlier one and begun within `battle_struggle_days` of its end. Where a struggle has more than one battle at places of the same name, each after the first is numbered ("Battle at Maldock, no. 2"), on the map, on its windows and in its report.
- **A battle's window waits for the reader.** It does not open over a scene of the talk or its outcome, a card of the chapter or a report: it opens when that is closed, and the clock is held until then. A page he opens lies over the battle's window and says that the battle waits; when it is closed the window stands as he left it.
- **A battle's question names its battle**: the place stands in its title, and under it the crown's units there, the foe's men as the crown reckons them and the odds in tenths.
- **The notice of a storm** says which town is stormed, by the breach, on ladders or by its unwalled streets, and how the crown's own storm stands, in tenths as the commander's letter gives it.
- **Review deployment** puts the notice and the council's talk away and turns the camera so that every unit the crown sees in the battle, both lines and the ground between, stands in the view. The clock stays held, and **Back to the notice** over the map returns to it. Another screen or another question ends the review.
- **A battle he looked at so begins before his eyes**: the camera stays, and the clock runs at 1x to the end of the first whole day, then at the speed it had. The crown's own storm of a town begins so on **Continue** too: the camera turns to it.
- **Finding a battle.** Each battle with a unit of the crown's in it has one slip of paper at the top of the map, with its place. Far out, where units are symbols, it also has one mark on the map, crossed swords over the symbols of its units. A click on either turns the camera to it. Both are gone when the battle is over.

### What the map shows of a battle

- **Each unit stands as a block of its figures**, four files wide or in the places of its tactic (`data/screens/map3d/tactic_places.csv`), its commander close behind it. The block thins from the back as its men are lost, and the fallen lie where they fell until the battle is over. The figures strike only while their unit is in a fight, and shoot only while it fires. A unit on its way out that nobody strikes is drawn as any unit on the march, though the battle lists it until it is apart.
- **An arrow that hits** sticks in the man it struck and stays with him, even as he falls, and he answers with his hit reaction. Men lost to arrows fall struck, and the rear rank steps up into their places.
- **A ride.** On each day whose round is a ride the horse gallop out and are back in their cell before the day ends, when the round's losses fall; the first over the open ground, as the lines close. A horn sounds first, one long low note for all who ride out together, and they set off while it still sounds. They ride through and never stop to strike: the lances come down at the gallop and stay down until they are clear, and they wheel home without a halt. A charge goes in rows of four that reach his front rank together, ride down his files and come out behind him. A flank strike sends a wing wide round each open flank; both come in at the corners of his front at one time and ride down his outer files. Waves go as a charge does, a row at a time with room between. Only at spears set against them do the horses pull up and strike standing. The men they run into are thrown off their feet as a horse reaches them, lie until the horse are by, get up and walk back to their places (a gun's crew lands on its feet); who fell is known when the round is fought, as the day ends. They go as fast as the day asks, at every speed of the clock.
- **Horse at horse** (`Map3DBattleBout`). The two units go through the same steps at the same seconds, over two days, or three where their tactics differ or both envelop: they draw up, as close as their block stands; the horn sounds and every horse goes up on its hind legs; they come on at a walk, lances up; over the last stretch the lances drop and they charge. From then on they gallop with the lances down until they are home, the wheel included, and only the foe's ranks hold them up. Wherever two of them run into each other both are shaken by it, whatever rank they ride in, going out and coming back.
  - *A frontal charge* draws up as a wedge, the fewest in front. It goes through the foe to behind the ground he stood on, wheels, and goes home through him again.
  - *Waves* go one behind the other, four in a row and the rest in the last, right through the foe and home round both sides of the field. A frontal charge meets the first wave in mid-field; the second is on him as he wheels where that one stood; the third as he draws up at home. Then both begin again. Two units of waves meet wave by wave.
  - *An envelopment* sends the two middle files of its rows first. They go through the foe and stay on his ground to the end, among his men, each file riding small rings between his files. The outer files swing out in a wide bow, come in on his two flanks, ride down them, and go home to come again. Against waves the second and the third wave part and ride out against the wings, unless these go wide of them. Against its like, each middle is among the other's wings at home, and wing meets wing on both sides of the field.
  - *Friends beside them* have their ground: the roads round the sides are then narrower. Where a second line stands behind the foe, they wheel before it. A third unit of horse set on one of the two falls on his ground as he comes home.
- **The bar over each unit** drawn as a block, in its realm's hue, shows its strength: its length is the unit's men out of 1,200, a mark shows what it brought, and what it has lost since is dark.
- **The bar and the block tell only what the crown knows** (`KnownStrength`). A foe's go by the seers' estimate, to the nearest quarter of a full unit and never under one while he stands; an own unit's are its men as they stand.
- **An own unit whose morale is within `battle_shaken_margin` of breaking** has a warning outline with a point at each end. A foe's never has, for the crown does not know his morale.

### Reports

A battle writes a letter on the day it begins, on a day one of its units breaks and on the day it ends. The letter is there the same day, and between letters the units' numbers stand on their bars and cards. Each tells everything since the last, in this order:

1. the duel, the king's rite and the price of a banner lost, each with what it moved of the crown's;
2. who joined, what the envoys said, and what was decided in the field;
3. the days of fighting summed: our dead, wounded and morale by unit, the enemy's as our men's count.

### The result

When a battle that stopped the clock at its start ends, its result opens by itself, and the clock is held until it is closed. Several, and a spy's reports of the same day, open one after the other. A battle's letter opens the same window again.

- **Three kinds open none**, and only their letter comes to the missive board: a battle that began without a stop, one left to the commander, and a field left on the envoys' terms, where nobody fought and the parley's window has told the player.
- **It says** who holds the field, and of the crown's own storm whether it won the town or was thrown back, whoever drew off and whether or not a blow was struck. A field fought over that one side alone marched off is the other's. For each side it says how many came, died, were wounded in it, were captured and fled. Men who came with older wounds are counted among those who came, and nowhere else. The fled are the fit men of the units that broke; a unit that left on an order has not fled.
- **What was staked before the lines met** stands under them, where anything was (`BattleStakes`): the crown's champion by name and his fate, the king's rite with the banneret's name, a field lost under his banner, and what a small force's choice came to, each with what it brought or cost the crown.
- **The full account** is folded away and opens in their place, telling them too.
- **The crown's own figures are to the man.** The enemy's are what the crown knows (`KnownStrength.of_record`): those who came and fled in the steps of his strength bar, the dead and wounded as a counted span, the captured exactly, for the crown holds them.

## Prisoners and ransom

- **Captives** are taken from the defeated, and eat from their holder's stores. A captive who dies is nobody's prisoner from that moment, and a ransom agreed for him moves no gold.
- **Release, ransom or exchange** is agreed between realms and carried by riders; the word reaches a holder who is in a battle at once, as his orders do. Only nobles are ransomed, and only where the holder's `ransom` law, or the terms agreed in the battle, allow it. A ransom moves real gold from the captive's realm, part to the captor unit and the rest to its crown. Released civilians may carry a promise not to fight.
- **A militia that goes home** hands its captives to the nearest regiment of its realm at the town; with none there, they go free. The letter of the siege or of the battle that ends that day tells the crown the militia is gone and what became of its captives, those it lost to the enemy in its last fight included. When the town itself has fallen, the letter tells of the captives alone, and only if there were any.
- **A person the story still needs** (`data/council/story_people.csv`, which says until when) can be wounded in war but neither killed nor taken. In a round of battle another of the unit falls in their place. When a unit surrenders or a starved town yields they get away, without a command until they are enlisted again.
- **Nobles killed or captured** move their families' opinions.

## The enemy

The raider realm makes war by hosts. A host is several columns under one commander, and thinks by its doctrine, deterministically and with no dice. What it eats, and what hunger does to it, is in "Supply, hunger and conduct"; the rebels' host is in [COUNCIL_SYSTEM.md](COUNCIL_SYSTEM.md), "Open revolt".

### What a host goes for

- **Its targets** are of the kinds its doctrine allows (`target_kinds`): a defended town, which it besieges; an empty town, whose militia rises to defend it; an undefended manor, which it raids.
- **Relief.** While the king besieges a town of its realm, that town is a target too. A host weighs it as it weighs any other, with the besiegers it sees for its defence, and leaves a raid for it, never a siege of its own. It marches on the nearest besiegers and meets them in the field.
- **After a capture** a host holds the town, whose stores feed it. Once it has held it for its doctrine's `hold_days` and something within reach is worth taking, it leaves the columns nearest the town as a garrison, at least `garrison_permille` of its fit men, and goes on with the rest and the food they carry; a letter says so. A host on half rations stays, and so does one too small to divide or with nothing worth taking.
- **The garrison** holds the town as the host did: the crown retakes it by beating the garrison, and the host outside does not lose it by going on or going home.
- **A host that leaves a town** of its own will takes what food its columns can carry from the stores and burns the rest. One that is beaten there leaves them to the crown.
- **A host held in a battle** on the day it would choose again keeps its target, and chooses when the battle lets it go.
- **A host whose town stops being the king's** while it lies before it (the town goes over to the rebels, with whom the raiders are at peace) lifts the siege and chooses again the next day; it goes home only when nothing within its reach is worth taking.

### A host that is attacked

It answers as an army with a commander. Each morning the commander of a host with a column in a field battle asks: with the columns there and those within `host_call_days` of march, `battle_max_units` at most, is this a fight I would take against the units of the crown I see in it (the doctrine's `engage_odds_permille`)?

- **If so** he calls those columns, the nearest first. They break camp, march, and join as they arrive, and when one breaks the next morning's look calls another.
- **If not** he calls nobody and draws off, but not before the day on which the lines stand drawn up, so that the envoys ride first.
- **He knows what leaving costs.** He asks for so much less than his doctrine's odds as he would lose of his men if he left that day (`ai_leave_price_permille` of it).
- **Whom he weighs.** Until the first round is fought he counts only the units that met him on the day the battle began, as long as one of them stands: he means to strike before the crown's later units are up, and does not give up a fight he took because they have come. Once blows have fallen he weighs all who stand there.
- **The host's work goes on**: at a town it besieges or holds the nearest columns stay, at least one and at least `garrison_permille` of its fit men. Afterwards the called go back to the target, the camp or the town.
- A storm, a truce and the way home are not asked about.

### When a host goes home

- **It is beaten**: it loses a battle (its side is beaten, or it leaves the field to the crown once a round was fought) in which its columns were at least `host_beaten_permille` of its fit men, counted as they came, or every column of it is falling back. A smaller loss costs it those columns and nothing more: it keeps its plunder. A foray or a reserve beaten in its camp goes home from there at once.
- **It has no heart**: its columns' mean morale falls below its doctrine's `retreat_morale`. One column that breaks while the others fight on does not send it home.
- **Its food is gone** ("When the enemy goes hungry").

### The two waves

The invasion's hosts and their days are the pack's `raid_hosts.csv`.

- **The foray** comes in the first summer: horse only, against undefended manors and never a town, but for the relief of one of its realm's. It turns for home `leave_after_days` after it set out at the latest, sooner when it is beaten, has lost heart, is short of food or finds nothing worth taking.
- **The main host and its reserve** come to their camps on the border on their `camp_day` and set out months later, with every arm, and may take towns. The main host always comes.
- **The reserve stays at its assembly point for good** when, on its day, the river road was closed (its row's `stays_if_flag`) or the crown has paid its realm tribute ([ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §7.2).
- Each wave is told by its own border rumour a week ahead, with a ghost where the host gathers.

### The main host comes again

A check at the border costs it time, not the war.

- **Beaten, short of food or without heart** it goes home, gathers at its camp for a season (its doctrine's `muster_days`), and sets out again with what its depot gives, as many times as `comes_again` allows. Nobody joins it there: it comes weaker by its dead, and not before its columns stand at `muster_morale` on the mean; at the camp they regain `muster_morale_day` a day.
- **Beaten in the camp itself** it begins its season anew, and the reserve does not set out without it.
- **A host that found nothing worth taking** stays at home, and so does the reserve once it has gone home.
- Each coming has its rumour a week ahead. The war's news and its aftermath are told once, of the first coming.

### The war's beats

- A town lost; the foray's end, once it has left the crown's land (turned back, gone home loaded, or gone home with little); the news that the invasion has come, once every host of it has set out or stays home for good; and its aftermath, in a later month, once they have all left the crown's land or `war_aftermath_days` (`data/story/balance.csv`) have passed ([PROLOGUE_ACTS.md](PROLOGUE_ACTS.md) §4.1).
- The answers to the last two never move a host. A due war beat opens in the same council, after the month's own matter is answered.
- **A lost town** of the realm costs the crown treasury, contentment and the council's confidence, once for each loss. A conquest lost again, a town that is not of the realm, costs the council's confidence alone, and no scene follows it. Losing one never ends the campaign by itself; how the rebels' war is lost, and the reign with it, is in [COUNCIL_SYSTEM.md](COUNCIL_SYSTEM.md), "How it ends".

## Sieges and raids

### A siege

- **The garrison** is the units on the town's seat and in its camp. A besieged one never leaves by itself. The king may order it to march out, all but a militia, and it then meets the besiegers in the field.
- **The blockade** cuts the town's supply lines and starves it. Foes the crown shuts up reach a road only by a way into the town that no besieger holds (`siege_entry_reach_m`): by a way that is shut they cut no supply line, the besiegers' own least of all. Foes in the open, and a host come to the town's relief, cut every road near them. A garrison of the crown's that a host shuts up cuts no road of his.
- **No count of days takes a town.** It falls when its last defender breaks in a storm, when its garrison yields to hunger, when it opens its gates on terms, or when nobody fit is left to defend it and a besieger stands at its gate. Its manors pass to the occupier ([MANOR_SYSTEM.md](MANOR_SYSTEM.md) §2), and the town is occupied, also where that side's ruling house had its manors before. Only the realm whose own it is wins it back, and the occupation ends; anybody else who storms it takes it like any other town, one who held it before too. On the map the town flies its occupier's flag from the day it falls until it is won back, seen or not by the crown, as its card names who holds it; the war room's ground card reads the same holder.
- **A town the crown has taken** is held as long as a unit of the crown's own that can fight stands in it, and seen as the crown sees its own. What its land pays the king is in [ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §3, "Land taken by arms"; the town stores nothing for the crown while the province is the other side's.
- **The town's card** says all this, whichever side has it (`OccupationCard`): since when, whose it was or who took it, and, in a rebel town, what holding it is worth in the war.
- **A besieged town's card** says who besieges it, for how long, how many of the ways in are closed, how the walls look and how far the ladders are, for a town of the king's and for one he besieges. A siege between other realms is not told.
- **The map shows the engines** of such a siege: while the besiegers have any standing, one or two trebuchets are drawn before the walls, on the side where the king sees besiegers.
- **The map shows the ladders, the storm and the breach** of such a siege. While ladders are made a trestle with a few stands beside the engines; it is full once they are ready. While the town is stormed over its walls the ladders lean on the wall. When the walls are breached a stretch of them is down, and it stays down until the breach is mended ("Mending the walls").
- **The map shows the besiegers** drawn up round the town, facing it, with their tents behind them (`ART_DIRECTION.md`, "The pieces"). Where they are drawn is a look: the blockade, sight and every distance go by where the kernel has them.
- **Far out the map marks the town** while a siege of the king's, or of a town of his, stands: a tower in a ring of as many pieces as it has ways in, those that are shut in ink.

### The king besieges a town

- **Which town**: one the crown knows of, held by a realm it is at war with. A town nobody has written of wants a spy's report first; the town's card and the confirm say so, and the confirm sends him.
- **How**: by an area task that names it. In the WAR ROOM an arrow drawn to the town offers it, pencilled like a march and paid when the resolutions are sealed. On the map the confirm of a march that ends there offers it. It counts the units that go and names those that stay, with the reason, before the order is given; the days on the ruler are the days it gives.
- **On the road** the regiments pass its garrison by, and meet it only in a storm. Each marches to a camp outside the walls. One halted on the road by another that already lies before the town takes its camp round the town too.
- **It opens** when the first of them has camped, and from then on those still on the road belong to it too.
- **With nobody left to defend the town** the regiment nearest to it goes in at the gate and takes it, and those before it become its garrison.
- **The siege ends** for a regiment that is recalled or given a newer order, and is lifted with the last of them.

### The king's word before a town

Three orders reach the commander there, the one who leads most men, by courier like any other, each paid. All are given on the siege's page, in the WAR ROOM's folio of any unit that lies before the town. **The siege** on the town's card, on a besieger's card and in a letter from the camp opens it. The page says how the siege stands and what each figure of men buys, and lifts the siege too.

1. **The men's work.** It divides the besiegers' men among the blockade, the mine, the guns, the siege engines and the ladders. Until it comes all of them blockade, and men it gives no work stand idle. When men are lost it is cut, the engines' men first and the blockade's last.
2. **The storm**, which the commander's letters offer too. It goes in with the battles of the day after the order arrives, and the crown's units never storm without it. While one order to storm is on the road no second can be sent. If by then the way into the town is lost, he does not storm and says so. A storm thrown back needs a new order.
3. **Terms** for the town.

### Terms for a town

`SiegeTerms`. An offer names four things: how the garrison leaves (with its arms, without them, or as captives); whether the town is sacked; whether its gates open at once, or in `siege_terms_respite_days` if no help comes; and gold, which is paid on the day they open. The town answers on the day the offer reaches it, by reasons and not by dice. A refusal says why: its walls are whole and it has food, it expects help, it would go but not on terms this hard, or it means to fight on.

- **When a town of another realm listens.** Never while its walls are whole and more than half its food is left. Once its walls are broken, or once half its food is gone and either no help is on its way or the offer leaves it days to wait for some, it may leave with its arms or without them; captives it makes of itself only when it is nearly starving (`data/battle/siege_terms.csv`: `food_permille`, `breach_opens`). A town that never had walls has none to lose: only hunger moves it.
- **How it weighs the offer.** Broken walls, hunger, low hearts and poor odds speak for it, help on its way against it, and an unsacked town, days of waiting and gold a little for it (the `siege_terms_*` rows), against what such terms ask (`demand`).
- **From the agreement to the day.** Nobody storms, shoots, mends or builds, and the king can neither storm nor offer other terms. A siege that is lifted ends the agreement with it. A garrison that leaves marches to its nearest town and nobody falls on it; one that left its arms behind has little heart (`morale`).
- **It is off if help reaches the town**: men of its realm who were not there on the day it agreed and now stand at it, or at a way into it that no besieger holds. Whoever held the town that day, or stood at it or at a way into it, in whatever state, is no help that has come since; those of them who are not of its garrison stay where they are when the gates open. While that help still fights the besiegers the gates stay shut; beaten off, it was none. It is off too if the treasury lacks the gold on the day.
- **What cannot be offered**: terms while a storm is ordered, captivity while the army's laws give no quarter, more gold than moves the town or than the treasury holds, and the same terms again within `siege_terms_again_days` of a refusal, unless a wall has been broken since. An army whose laws forbid plunder spares the town in any case.
- **The enemy offers them too.** A host whose doctrine names terms (`terms_garrison`) offers them to a town of the king's when it is about to storm it, once, and once more when the town has nothing left to eat, unless it had nothing at the first offer either. The clock stops on the next day and the player answers, whatever the walls and the food; no law on yielding (`own_surrender`) answers for him. Refused, the host storms as it would have. If what he agreed to falls through after all, the clock stops once more and he is told why.

### Letters from a siege

- **When the commander writes**: the day the siege begins, the walls are breached, the ladders are ready, the mine begins to give way, a storm is thrown back or is off because the food has run out, the town has answered an offer of terms or an agreement is off, and the town is taken, left or lost again; and besides that every `siege_report_days` days of the siege. The letter rides by courier, and tells what stood the day it set out.
- **What he says**: how many fit men and engines he has; how many of the ways in are closed; how the walls look; how many days the worst fed of the units has food for, and the lowest morale among them; what the men at the engines cost a day; how far the ladders and the mine are and in how many days they are ready; and how strong we would be against the defenders behind their walls if we stormed now, in tenths: the odds a host reckons with too, but by the defenders as our men count them. When a storm is thrown back or broken off he counts its dead, wounded and taken. While there is a way in, the letter offers the order to storm. What the town has left to eat he cannot see.
- **Those that stop the clock and open by themselves** (`MissiveBoard.opens_itself`): that the siege has begun, that the town is taken, that a town of the crown's has fallen, that the capital is besieged, and that a revolt is over. The news bar tells of them too. One that an order or an answer of the king's brings waits until the talk is put away and nothing covers the map. When a war's end makes the land the crown's again, no letter calls the towns he held there lost.

#### The capital besieged

The first day of a siege of the crown's capital, by a foreign host or the rebels, writes a letter of its own in place of the line in the day's battle letter (`CapitalLetters`).

- It says how strong the garrison is and how many ways in are shut; that the town may fall within days, by storm or because the player accepts the enemy's terms; and whether a regiment is near or on its way. Of the rebels' siege it says too what wins the war, which saving the capital does not.
- It offers the march to the capital for the regiments nearest to it, `capital_call_back_most` at most, each with the days until it is there. A regiment that already marches there is not among them, nor one that takes no order of the king's.

### Walls, guns and engines

- **When a town can be stormed.** An open town at any time; walls and a citadel only through a breach, or by ladders.
- **Ladders.** The men the besieger puts to them make them, a day's work a man, more of it for a citadel than for walls (`ladder_man_days` in `data/battle/siege_tactics.csv`). A storm that is thrown back loses them; what the engines broke stays broken.
- **What breaks walls.** Guns and siege engines break town walls; a citadel only guns break. Engines do it no harm (`engine_damage` in the same file), so none is built or paid for before one, and a besieger without guns takes it by ladders or by hunger.
- **Without the bombard** ("Development axes") a realm's guns do nothing to a town's works, and the men put to the guns serve the engines alone. `SiegeTactics.gun_damage` is the one place that asks.
- **Room for guns.** At most `siege_guns_at_once` guns find room to fire at a town at once, however many the besiegers bring; engines need none of that room. The guns are manned first, then the engines, `siege_engine_crew` men each.
- **The defenders mend** what they can each day (`SiegeTactics.wall_day`), but under fire never all of it: a part of each day's harm stays (`siege_harm_stays_permille`), however many they are. On a day without fire they mend as they can.
- **What the king is told.** The page and the camp's letters say how much of the walls the fire knocks down in a day and how much is mended, in how many days they are breached, and in how many they would be with more men at the guns or with as many guns as find room. When the guns themselves are gone from a siege whose men serve them, the commander writes that day and says why. The page says before a citadel why engines are no use there, and before any works how many of the guns can fire, or that they break nothing without the bombard.

### The mine

`SiegeMine`. The men the besieger puts to it dig towards the walls, at most `siege_mine_men_at_once` at a time. When there is `mine_man_days` of work in it (`data/battle/siege_tactics.csv`) the walls come down in a breach like any other.

- **What stops it.** The defenders can mend walls but not stop a mine from inside: it ends when the besiegers are driven off, by a relief or by the garrison marching out. No mine brings down a citadel, and an open town needs none. Nobody digs while a town has agreed to terms.
- **Its price** is `siege_mine_gold` in all, paid from the treasury day by day by its share of the work; a day that cannot be paid is not dug. A host carries no treasury and digs with its men alone.
- **The timbers** (EV-36; `data/battle/battle_events.csv`, its answers in `battle_event_choices.csv`). Once some of the way is dug (`threshold`), the mine may begin to give way on any day (`chance_permille`), and not again for `cooldown_days`. The clock stops and the player is asked; a host's commander answers for his own mine.
  - **Shore it**: gold and timber from the crown's goods, and nobody digs for two days.
  - **Dig another way**: a part of the work is lost.
  - **Dig on**: it may fall in; then up to `siege_mine_collapse_dead` men die and all the work is lost.
  - **Give it up**: the work is lost and the men go to the blockade.
- **The enemy mines too**, those of his hosts whose doctrine puts men to it (`siege_mine_permille`). His men who have nothing to dig or no room blockade instead, and a mine he has given up he does not begin again. The king is told when the digging begins before a town of his, when the mine falls in and when it breaks the walls.

### A storm

- **Who orders it.** Nobody storms because so many days are over. The crown's units storm by order. A host storms by its doctrine, once it has lain before the town for `storm_rest_days` since it sat down or last stormed and its odds against the defenders, behind the works as they then stand, are at least `storm_odds_permille`; a town that starves it storms without waiting and at any odds. A host on half rations or with nothing storms no town, starving or not.
- **How it goes in.** The columns, nearest first and up to `battle_max_units`, leave their camps together, and each goes for the defender nearest to it, all in one battle at the town. So a garrison's camp outside the walls is stormed before the town behind it. At most `battle_storm_columns` go for one defender while another still has fewer.
- **Who fights.** Whoever stands beside whom: each defender with all the stormers who have reached him, in one fight. Defenders hold their seat and camps; one nobody goes for is not in the battle, and does not run when the others do. A unit that fled a battle neither storms nor is stormed until its `battle_disengage_days` are out; a town held by such units alone waits so long for its storm.
- **A rout wins only the ground it was fought on.** The storm goes on the next day against the next defenders, and the town falls on the day the last of them breaks in it, or later when a column is at the walls.
- **What works are worth.** Every defender of a besieged town with walls or a citadel, on its seat or in its camp, fights at `defend_permille` of its strength for the town's best works and its arm (`data/army/army_town_defence.csv`). The bonus falls with the works' integrity as they are battered, and is gone at a breach. In an open town only the unit on the seat has any. A few units that would lose an open town to the main host can throw it back from walls, more often from a citadel; a single unit falls whatever it stands behind. Works also win by the days they buy, for a host whose road is cut runs out of food; a host with food enough takes walls more often than not, and a siege still starves a garrison out.
- **Nobody storms hungry.** A unit attacks only with the day's food and what an attack takes besides in its train (`BattleRounds.can_attack`), so columns without it stay in camp while others have it. When none of those who would go in has it (`SiegeStorm.has_food`) the town is not stormed.
  - The king's order is then refused, or lapses when it arrives, and says why; a host waits.
  - A storm that is ordered is called off on the day the food runs out. One under way is broken off in the morning when nobody in it can attack any more: no side has won it, and the ladders are kept.
  - The crown's commander writes so that day, his letters say that he waits for supplies, and the storm needs a new order. A host storms again by its doctrine once it is fed.

### Mending the walls

When a siege ends, however it ends, what is left of the works stays with the town (`WallMending`), and the townsmen mend it. It costs nobody gold and needs no order, and it is the same whoever holds the town.

- **A breach** is mended from the ground up in `wall_mend_days` days (`data/realm/balance.csv`). It stands open until the works are back at `wall_breach_closes_permille`, half the days as the values are. Until then the works are worth nothing to the defenders of a new siege, and a storm needs no ladders. From then on they are worth more each day.
- **Works battered but not breached** are mended from where they stand, in their share of those days.
- **A new siege** begins with the works as they stand, and under siege only its defenders mend them. A breach that was open already goes on being mended from where it was, unless the new siege's fire battered the works further.
- **The town's card** says in how many days the breach closes and in how many the works are whole. The map shows the breach until it closes.

### Walling an open town

`TOWN_WALL`. The crown can pay to wall a town that has neither walls nor a citadel.

- **Price and time**: `town_wall_gold` from the treasury when the order is given, and the wall stands after `town_wall_days` days of work (`data/realm/balance.csv`), less of both once the realm has mastered the masons' school.
- **Where**: only a town the player's realm holds and nobody besieges; several can be in building at once. A day on which the town is besieged or in other hands brings the work no further. Walls cannot be raised to a citadel.
- **A wall in building is no wall**: a host that comes before it stands meets an open town. Once it stands the town is a walled town in every rule, in the invasion and in a revolt, and it stays one whoever holds it.
- **The town's card** offers the order with its price and its days, and says beforehand that it takes a regiment to hold a wall, which a town's militia alone seldom does against a host; then how many days are left. A letter tells the day it stands.
- **The Marshal speaks of the open towns** from the month the council hears of the muster, while a wall can still be finished before the hosts cross, unless the crown has ordered one (`open_towns` in `data/council/concerns.csv`). A council that proposes orders names the open town nearest to the raider realm, while the price leaves the treasury over the Steward's line.

### Raids

- A raid takes from the target manor day by day, strips it, and leaves a Raided hazard. A host with plunder that is beaten pays spoils, but not to a force that only harried it.
- The take costs the crown its share and the house that holds the manor the rest, the lord all of it on his own manor. The raider takes the food and goods from the land even when the house's purse cannot cover its part, and the purse stops at zero.

## Sight, intelligence and the fog of knowledge

The map is always lit; only INFORMATION is fogged. Provinces the crown controls and towns its men hold show exact figures, the rest of the realm shows words, and abroad shows only holder, stance and wealth tier.

### Who is an enemy

- **One list** of the enemy's units serves the letters, the map, the march and the battle: what the scouts write of is what stands on the map, what a column halts before, and what it can fight.
- **On it are** the hosts in the field, and every regiment, standing in its quarters, of a realm the crown is at war with, once a unit or a town of the crown's sees the place it stands at.
- **Never on it** are the regiments of a realm the crown is not at war with: they are neither shown nor written of, and nobody fights them.

**A garrison abroad stays at its post.** A regiment met in its quarters has no commander's plan behind it: it marches on nobody, and in a contact the crown's side is the one that came.

- When it has held or won a fight it stands where the fight left it. Broken, it falls back to a town of its realm as any enemy does, and unless that is its own it stays there.
- Once the crown neither sees it nor remembers where it was (`ghost_keep_days`), and it holds no prisoners, it is back in its quarters with the men it has left.
- A siege of its town finds the same garrison whether it was met before or not (`TownMilitia`). It defends its own town alone, however near its camp lies to the next.

### What the crown sees

- **Enemy units** within `player_sight_km` (`data/intel/balance.csv`) of its own units and towns, and in the sector a unit on the march scouts ahead of it (`data/army/army_scouting.csv`).
- **A ghost** is what is no longer seen: the last known position and estimate, aging until it is forgotten. Spies and rumours also place ghosts.
- **The first sight of a wave of the invasion** on the crown's own land is told by the Marshal in a letter among what is known, and by the news bar with him, once for the foray and once for the main war (`BorderWatch`). He comes before that day's battles, stops no clock and moves no value.
- **The enemy's food**: "What the king knows of the enemy's food".

### Spies

- **A spy rides** to a point outside the crown's own provinces and files a report whose quality depends on the place. One rides to a place at a time: until he is there a second is refused, and the place's card says how far off he is.
- **A report on a town** says first whether it is open, walled or has a citadel. That, the holder, the stance and the wealth are what the whole country knows, so every spy tells them, and only his figures are estimates.
- **The newest report** overrides the words with its estimate, tagged by source and date. That a realm is our enemy no older report hides.

What the Spymaster can find out about one person at court, and what the king may do to that person, is in [COUNCIL_SYSTEM.md](COUNCIL_SYSTEM.md), "The Spymaster's inquiry" and "Arrest and exile".

### Letters and the news bar

Every letter (receipts, the steward's monthly report, spy and battle reports, decree letters, audits) lands on the missive board. The crown's own acts are truth; battle and spy reports may be wrong. A letter leads to its town, province or regiment on the map.

- **What the king ordered once he is told once.** The regiments that an order of one day went to answer in one receipt, which grows as his couriers reach them. It names those that have the order, and has a line for each that has not: the days its courier still rides, or why it can no longer have it, which makes the letter unread again. A receipt of one regiment tells how it does as well.
- **Scouts** write when they first see a unit and when it is first face to face with ours; a unit in a battle is told of by that battle's letters.
- **A month's letters** open with sentences and put the figures after them.
  - The Steward's says whether the treasury or the crown's stores need the king, by the lines the council worries at (`data/council/concerns.csv`), or that nothing does. The dues the houses still owe are a figure and make no month a bad one.
  - The Marshal's says which regiments have nothing left, which are under `army_supply_low_days`, which supply lines have stopped, and which stand in the field, on no line, with less than lasts to the next report. These are listed first, and the regiments their own town feeds are one line a town.
- **The letter on a house that withholds its dues** comes once it owes `dues_letter_least_gold`. It says what the house kept back and why, what it owes in all where that is more, whether it is the house of the king's wife or daughter, what pressing and forgiving would bring today, and which of his councillors speaks for the house, if one does. It carries both orders.
- **The Marshal's news is gathered in three letters**, on supplies, deserters and plunder. Each grows a line for each piece of news for `army_letter_days`, and then the next one begins. Four things write at once, one letter a day for each: a regiment with nothing left to eat, a line that is cut, a regiment that has lost a great part of its men to desertion, and Havoc.
- **Its title** names whom the letter is about, and no title stands twice within `army_letter_days`: the same news of the same regiment or place goes into the letter that told of it.
- **Supplies.** A letter about them offers the supply order that would feed the regiment now. A regiment or a supply town is told of when its state got worse (low, then empty), and again only after it has held `supply_recovered_days` more than the days it is warned at; an empty town whose regiments the realm feeds, once in `supply_told_days`. Regiments that run low, run out or lose deserters on one day share a line.
- **The news bar** shows the newest headline first, at once, whether the clock runs or stands. It and its log hold only the lines of the reign that is played.
  - It has one line for the regiments that couriers of one day leave for, reach or are held up on the way to.
  - It tells a regiment's arrival once: one that comes to rest again under the same order, before the same blocker and within `army_arrival_told_m`, has not arrived anew. It says nothing of a regiment that stops for another of the crown's, or gives it the road.

### Hazards

- Plague, unrest, raided land and the like are areas with effects on marches, supply, wounds and morale (`data/army/hazard_kinds.csv`). Abroad only public ones are known.
- **A new reign is told** in the news bar of those lying on the crown's own land, by name, the worst first (`opening_rank`; a kind with none, as a fault line, is not told), in at most `hazard_opening_news_lines` lines, the last standing for the rest. What lies abroad stands on the map and on the land's card.
- Each the crown knows of is told again when it ends.

## Economy

The land, its goods and its buildings are in [MANOR_SYSTEM.md](MANOR_SYSTEM.md). The king's two purses, the houses' purses, regard, dues and men, credit, foreign realms, an empty treasury, the factor's price and trade are in [ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md). What stands here is what neither holds.

- **The crown's name** (legitimacy, 0 to 100) settles toward `drift_baseline`. Under it, it mends by `legitimacy_mend` a month, so that a king who has ruined his name and rules better has years of work and not a lifetime's. Above it, it fades by `legitimacy_drift`, far more slowly, so that a good name lasts (all in `data/realm/balance.csv`).
- **Foraging against the law costs it.** A month in which a regiment under his orders takes to it costs `forage_incident_legitimacy` (`data/army/balance.csv`), once however many do, which outweighs any mending while it goes on; the marshal's report of the plunder says so. A house's regiment he cannot order (at home, sent home, or cut off on its way there) costs his name nothing: the land it plunders still suffers.
- **A lean year** is a hazard on the land (`data/army/hazard_kinds.csv`, kind `Dearth`). Over the realm's manors that work one of its goods (grain, cattle, sheep), their chief good yields its `yield_permille`; at a granary's manor never less than the building's `lean_yield_permille` (`data/economy/manor_buildings.csv`). Each month it lasts the realm pays its toll in unrest and contentment, with its reason. The province card shows it with its months left, and a manor turned to another good leaves it. The prologue begins under one ([PROLOGUE_ACTS.md](PROLOGUE_ACTS.md) §3.4).
- **A royal relief** (`ROYAL_RELIEF`): `relief_gold` from the treasury to the poor of the realm for `relief_contentment` (`data/economy/balance.csv`), once a year. It is a line of the hungry crowd's story in the CHRONICLE. The realm's page offers it with its price, its effect and the day it can be granted again, and the Chaplain proposes it when the people are discontented and the treasury stays over the Steward's line. Unlike the gift of the king's own goods ([ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §10) it spends the crown's gold, all at once, and asks for no goods and no buildings.
- **Governors** run governed flows (`data/ledger/ledger_governance.csv`: workshops, supply lines, works, trade), and their skill decides how much of each gets through. All but the works keep books, and there a governor may skim. An audit can catch them.

## Development axes

- **Two scores.** Every realm has a score of **Renaissance** and one of **Chivalry**, which move apart each month by the laws the crown has decreed and settle a little toward where they began; foreign realms step toward a target set by their ruler's hidden preference. Scores cross tiers, and fall back out of one later than they rose into it.
- **Tiers** change the strength of the arms, pay or cost something each month, and set flags and unlocks (`data/realm/development_tier_effects.csv`). Renaissance favours the guns, brings gold and chafes the church and the villages. Chivalry favours horse and foot, thinks little of archers and guns, pleases the church and makes cavalry dearer to keep; at a high tier it binds the realm to honour (`honour_bound`), which closes some laws and the strike before a battle to it.
- **Some crossings fire events** (`ev_22` to `ev_30`); `ev_21`, the bombard at the arsenal, comes when the realm has mastered the bombard. Ministers react to decrees by their own leanings.
- Not built, and without an issue: an equipment system that models people and gear apart (weapons, uniforms, formations and tactics as attachments) and reads the tiers' unlocks.

### What the realm masters

The first time a score of the player's realm stands at a tier, the king may choose **one of three** things for his realm to learn (`data/realm/learning.csv`): of Renaissance the bombard, the masons' school or the printing house; of Chivalry the couched lance, the college of arms or the knights' oath. The prologue has the first tier of both.

- **The order** (`REALM_LEARN`) is paid from the treasury when it is given, and the thing is mastered some months later; a letter tells the day. The news bar has a line for the seal and one for that day. Nothing hurries it, holds it up or takes it back. A Renaissance and a Chivalry thing can be under way at once.
- **The price of choosing**: the other two of the tier are closed for good, and the realm's other score falls: leaning to one side leads away from the other.
- **The day a choice opens** a letter tells the king what it is between, and the news bar with it, once for each tier of each score. Until he chooses, the choice stands open, with no date. It opens while the score holds the tier; what is chosen stays when the score falls again.
- **What each brings** from the day it is mastered (`data/realm/learning_effects.csv`):

| Mastered | Brings |
|---|---|
| the bombard | siege guns that break walls and citadels |
| the masons' school | a town's wall for less gold and in less time |
| the printing house | legitimacy each month, and the church's opinion a little worse |
| the couched lance | more losses for the block a charge of the crown's horse strikes |
| the college of arms | a better regard of every house, for good, and with it a fuller answer to a summons ([ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §5.3) |
| the knights' oath | the crown's units break at a lower morale |

- **The other realms choose nothing**: their scores bring them what the tiers bring, and the bombard comes to them with a tier of Renaissance (the `unlock` row of `data/realm/development_tier_effects.csv`). To the player's realm it comes by the choice alone.
- **Without the bombard** the king still has every way into a town that needs no guns ("Walls, guns and engines").
- **The page** (`LEARNING` in the bottom bar, `LearningScreen`): one tree tooled into the leather, a branch for each score, gilded as far as the score has come; the three sheets of each side's first choice hang from it. Each side says its score, what moves it each month and in how many months the choice opens, or which laws would move it. The sheet taken in hand says what it costs and what it shuts out, and the seal gives the order. The bookmark counts the choices that wait, and the button under the letters on learning opens the page. It holds no clock. The later choices are not shown.

## Height and the land

- Mountains are height, not a biome: hills, mountains and peaks are bands of height. Height favours the defender in battle and raises supply use.
- Landmarks are named local peaks and hollows.

## The screens

The court is a war table: the realm's map in 3D, under its own day and night, which is a look only and no rule reads. The LEFT column is for facts: the realm, the hovered country, whatever is clicked. The RIGHT is for people: the council and the record of what was said. Which screen holds which is an invariant of `CLAUDE.md`; how the screens are built is in `docs/architecture/UI.md`.

### The talk

- **It is a page in a leather border** near the foot of the map, which shows on every side of it, the speaker standing behind it. Events and the opening narration stand on the same page. The answers surface on it one after another, and the page has room for all of them before the first is seen, so none moves while the others come. A click on the speaker's name opens their record in the left column.
- **The speaker's pose answers the beat.** They open speaking, and after the player's answer show what it did to them: the pose written on the choice, else the change of opinion it applied (pleased, displeased, angry), as their traits turn it. The tone of typed words can only please or displease; anger and fear come from the kernel's numbers.
- **A councillor with no matter greets the king**, with a question where a model can read the answer (`audience_open` in `data/council/templates.csv`) and on a statement where there is none (`audience_attend`).
- **On the reign's first day the court's council column shows what was said at the first council.** The record is the screens' own and is not saved: a loaded reign has none.

### The left column

- **The hovered country's card** names, of its court, the ruler and the holders of the great offices, and counts the rest; a court with neither names its first few.
- **A realm's page** opens from the stance on a card of its land, and the player's own from the realm's card (the top bar's Crown) or the "stance: our realm" row of his own province's card. **A house's page** opens from its name on a card. What both show is in [ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §9. The names of a house's people at court, and of those in the king's cells, lead to their own pages.
- **A faction's page** opens from the letter about it, from the "in a faction" row of a member's house and from a member's dossier ([COUNCIL_SYSTEM.md](COUNCIL_SYSTEM.md), "What the king sees of it").
- **Much gold at once wants a second press.** An order on a card that takes `ui_order_ask_gold` (`data/screens/ui/balance.csv`) or more from the treasury or from the king's own purse is asked for again on the same button, with what it takes and what it leaves under it. So is one that throws away a manor's settled work, whatever it costs, with what is lost under it ([MANOR_SYSTEM.md](MANOR_SYSTEM.md) §3). Another order, or another card, forgets the first press.
- What is carried out from a card is said in the news.

### Armies on the map

- **Figures up close, symbols far out**: symbols from a 20 km scale bar out; between 16 and 20 km the map keeps whichever it was showing.
- **A stack.** Units of one side whose symbols would overlap draw as one, on their true place (under MANORS it stands clear of the output badges, a thin line showing its place): two, three, or four cards for two, three, or four and more units, the king's household on top, else the arm most of them belong to. A stack counts units, never men. Own, hostile and last-known units never share one.
- **A click** (left, Shift or right) fans a stack out. A click on a card selects that unit and Shift adds it; a click elsewhere, Escape or a change of zoom closes it. A drag box takes every own land unit of the stacks it touches.
- **A last-known unit** shows `?` in a dashed frame of no realm's colour. The legend is folded behind its tab.
- **A company for hire** wears its own colour (`company_<code>` in `data/screens/ui/political_palette.csv`); its marks and counters keep the crown's, which tell the sides apart.

### The prices

`ECONOMY` in the bottom bar opens the page of what bread (civil goods) and arms (strategic goods) fetch: a switch at its head turns the middle from one to the other. Every figure is the kernel's ([ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §13).

- **The realm**, at the left: what a cart of each fetches, its arrow against a month ago, how long the markets' stock lasts, the crown's own stores, and the laws on the tariff and the grain as they stand.
- **In hand**, in the middle, the realm or one province: what makes the price what it is, line by line in gold a cart, dearest first; what it would be two months on as things stand; and what the king can do. The sale of the crown's goods is always there. A road or a decree stands only where it would bring that price down, the lower of the two tariffs and neither where they bring it alike; a decree that cannot be given yet is greyed, with the price it would bring and the reason. A mill has no figure, and its button shows the manors with the map on the province; a decree's button opens LAWS with that law in hand. What an order given here applied, or why it was refused, is written under them. After an order that was carried out the figures of the two months are worked out anew, and no lever can be pressed until they are told. A realm with no market has no levers, and the middle says so.
- **The provinces**, at the right: the whole realm first, then every province with a market, dearest bread first; a column's head sorts by it, and again the other way. A province the realm loses leaves the list, and the page goes back to the realm.

Two places lead to the page. **The top bar** says, beside the crown's civil goods, what a cart of bread fetches over the realm, with the arrow of the last month; its hint has that price against an ordinary year's and the three causes of the most gold either way, and a press opens the page on the realm. **The card of a province of the realm** says of bread and of arms what a cart fetches there and how far that moved in a month, what lies there and for how many months, and what a month takes, and of bread the chief cause of its price; the button under the card opens the page on that province.

### The other rooms

- **The WAR ROOM** is a separate 3D operations room (ink, vellum, brass, wax): sheets of the front with the crown's supply lines and the enemy's road as far as it is known, pieces for each regiment, a folio of orders and drafts, a blue front line that posts regiments, and the staff's plans.
- **The LEDGER** draws the realm as a galaxy of things, links and actions (economy, war, court, intelligence). It shows belief, not truth.
- **The missive board** collects every letter, counted until seen. One the king has not opened carries an unbroken seal there. The desk opens on the newest of these, on a receipt of his own orders only when nothing else is unopened, and on the letter that lay there last when he has read them all. A letter that opened by itself (a spy's report, a battle's result, news of a siege) counts as read.
- **The page of the bond** the king gives his council in the prologue stands on the board too ([CHAPTER_0.md](CHAPTER_0.md) §7). Its figures are the realm's of the day until the reckoning's month opens, and that day's from then on. While the bond stands its page hangs first in its column, above newer letters. A matter left waiting past it, the harvest included, comes too late to count.
