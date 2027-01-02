# Economy System

This document holds the gold of the realm and what it buys: the king's two purses, the houses and their men, credit, foreign realms, an empty treasury, goods and trade. Land and buildings are in [MANOR_SYSTEM.md](MANOR_SYSTEM.md).

| Section | Open it for |
|---|---|
| §1, §2 | what the economy is, and the rules that hold in all of it |
| §3 | the king's two purses: what fills each and what each pays for |
| §4 | a house: its purse, its regard for the crown, the dues it owes |
| §5 | the houses' men: whose a regiment is, what it does unasked, the summons, the free days, soldiers' pay, soldiers for hire |
| §6 | loans, and aids asked of the houses |
| §7 | how a foreign realm stands toward the crown, gifts, tribute, plots |
| §8 | who is paid first at the month's end, and what happens step by step when the gold runs out |
| §9 | what the king knows of a house, a house's page, a realm's page |
| §10 | the two kinds of goods, what the factor and the markets pay, the king's own goods |
| §11 | trade routes and tolls |
| §12 | what a change to the numbers must keep true |
| §13 | the markets of the provinces: what lies in them, what they fetch, what goes between them |

## 1. What the economy is

Every piece of land is a manor, held by a house, and its tax goes to that house. The king has two purses: the crown's, filled by what the houses owe him, and his own, filled by his own land. The other houses keep the rest of the tax, and most of the soldiers. So a king short of money or men must bargain with them, and one who bargains badly loses soldiers, land and friends. Running short hurts in steps, each told in advance, and never ends the reign by itself.

## 2. Rules that hold everywhere

- The economy is whole gold. A manor's month is rounded once, at the manor; provinces and the realm are sums. Every payment is a whole number, rounded once, and what is left over stays with the payer.
- Nothing here rolls a die or asks a language model, and the model cannot move a purse, a regard, a loan or a standing.
- A name in `code type` with no file beside it is a row of `data/realm/balance.csv`. What an order costs besides its price is its row in `data/realm/order_costs.csv`; what the ministers think of it is its row in `data/realm/action_signatures.csv`.
- What each screen shows is in [GAME_RULES.md](GAME_RULES.md), "The screens". How the state is kept and saved is in [DATA_ARCHITECTURE.md](DATA_ARCHITECTURE.md).

## 3. The king's two purses

The king is king of the realm and lord of his own land, and the two are paid apart. The top bar marks the first with a crown and the second with the arms of his house.

| | The crown's | The king's own |
|---|---|---|
| **Gold** | the treasury: the dues of the other houses, the trade tolls | the tax of the manors his house holds, and what its buildings bring |
| **Goods** | the crown's part (`crown_share_permille`) of the goods of every province he does not control | all the goods of the provinces he controls, and the autumn harvest of their people |
| **Pays for** | the ministers, soldiers' pay, the court's table, what an order costs, land across the border | land inside the realm, roads, buildings, hurrying a work, a new chief good |

- A manor that an enemy holds with a town he took gives neither purse anything (below).
- With the Steward's seat empty, a part of the tax of both purses is never counted in (`vacancy_penalty` in `data/council/council_seats.csv`).
- At the start his own purse holds what the towns of his provinces hold, and the treasury the crown's part of what the realm's other towns hold. The stores hold some months of their own income (the `start_*_months` rows).
- He may give the treasury gold out of his own purse at any time, and never takes it back (§8, "The king's own gold"). What he does with his own goods is in §10, "The king's own goods".

### Land taken by arms

Whoever takes a town takes the land that falls with it: the town's own manor and those of its province within `siege_capture_radius_km`. It pays him more the longer he holds the town, by `data/realm/held_land_shares.csv`:

| Months held | He gets, of its tax, civil and strategic goods |
|---|---|
| 1 and 2 | 30% |
| 3 and 4 | 60% |
| 5 and 6 | 80% |
| after that | 100% |

- The rule is the same for the crown and its enemies. **The realm that lost the land gets nothing of it**, and what the holder does not get is nobody's. A month is 30 days from the day the town fell, and each manor's share is rounded down once.
- **What the king takes** pays his own purse and stores, for his house holds the land. The strategic goods go to the nearest town of his own, not to the taken one.
- **What an enemy takes** pays his realm's treasury its tax and civil goods; the strategic goods stay in the town and feed his men there ([GAME_RULES.md](GAME_RULES.md), "Supply, hunger and conduct"). A treasury raises no soldiers. A Rival or an Enemy whose treasury is full uses it for plots (§7.3).
- A foreign realm that lost land has the less income by the people on it (§7).
- A town won back gives its manors back, and they pay as before from that day.
- The town's card, the letter of the day it fell and the Steward's letter say what the land pays.

### A town held for six months is its holder's

A town its holder has had for `town_passes_days` (180) is his for good, and it brings its country with it: the manors that fell with it, and those of its province on the map that lie nearer to it than to the other towns there, which is the land that sends its goods there. A town's country never changes, so whoever wins the town wins the same land. The other towns of the province stay where they are. The rule is the same for the crown and its enemies (`TownPasses`).

- **The count** is of the days he has the town and it is not under siege. A siege stops it, and a town lost ends it.
- **Where the land goes**: into the province of his that it borders. Where it borders several, into the one the map gives it, else into the one that pays the most tax. The border is drawn anew round it.
- **Land that borders none of his waits.** He holds the town, at 100%, until his own land reaches its country. No realm gets an island.
- **The last town of a province** takes the whole province with it, name and bounds. A province that loses its seat and has other towns left has the largest of them as its seat.
- **The people go with their land**, but for those who serve in a regiment, who stay in the count of the province they were raised in.
- **The manors stay with the houses that have them that day** ([MANOR_SYSTEM.md](MANOR_SYSTEM.md) §2): those that fell with the town with the ruling house of the side that took it, the rest of its country with its old lords.
- **The garrison** is at home from that day. An enemy's is fed by its realm, and what was left in the town's stores goes to its host's depot. The king needs no regiment there any longer to keep the town his.
- **Won back**, it is a town of the other realm's like any other: it takes six months again.
- **The rebels' towns** follow the rules of their own war ([COUNCIL_SYSTEM.md](COUNCIL_SYSTEM.md)).
- **The king is told**: the letter of the day a town falls names the term, a letter comes when a town of his has `town_passes_warning_days` (90) left, and one the day a town goes, either way. The town's card counts the days.

## 4. A house

A house is a family. Its voice is its member on the council; without one, its first member among the characters of the court, else any living member. A house with no voice at court counts as neither warm nor cold (an opinion of 0), but it still remembers what the crown did to it (§4.2).

A house wears the arms of its first province's capital town, on every card and in every list.

### 4.1 The purse

Every house of the realm but the king's has one purse, of gold alone. It opens with what the towns of its provinces hold. Each month, in this order:

```
+ the tax of the manors it holds
− the dues it pays the crown                    (§4.3)
− its household: a part of what is left, and a part of any hoard
− the pay of its soldiers                       (§5.5)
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

### 4.2 Regard

How a house feels about the crown, from −100 to 100:

```
regard = the opinion of its voice + its memory + what the realm has learned
```

What the realm has learned is 0 until it masters the college of arms ([GAME_RULES.md](GAME_RULES.md), "Development axes").

**Memory** is the house's own, and outlives whoever speaks for it. Each change has its reason and its date, and the whole fades toward 0 by `house_memory_fade` a month.

| What the king does | Memory |
|---|---|
| presses for unpaid dues | falls, `house_memory_press` |
| forgives them | rises for each month's dues struck out, `house_memory_forgive`, up to `house_memory_forgive_max` |
| keeps its men past their free days | falls each month, `house_memory_kept_late` |
| leaves its men unpaid | falls each month, `house_memory_unpaid` |
| sends its men home with free days left | rises, once a summons, `house_memory_sent_early` |
| makes an offer for a better answer to a summons | rises with its worth (§5.3, "The king's counter-offer") |
| repays its loan, or defaults on it | rises, `loan_memory_repaid`; falls, `loan_memory_default` |
| asks a special payment outside custom | falls, for every house (§6.2) |
| leaves an enemy in its province for `house_undefended_days` with no regiment of the realm there | falls, `house_memory_undefended` |

A foreign realm's plot lowers it too (§7.3).

For an enemy left in its land, any living, free regiment of the realm counts as a defender; a town's own militia does not. A province whose manors the enemy has taken still counts, for the house it belongs to by name.

**What regard decides**: the dues withheld, the answer to a summons, whether the house lends and for what gift, whether it sells the manor that holds its province, whether the crown may recruit in its land, and whom a foreign plotter pays.

### 4.3 Dues

A house owes the crown `crown_share_permille` of its tax. While its regard is 0 or better it pays in full.

- **A house that thinks ill of the crown withholds**: a part of its dues for each point of regard below 0 (`dues_withhold_permille_per_point`), up to `dues_withhold_max_permille`.
- **A house whose member stands openly in a faction** withholds at least what the faction's stage asks of it, whatever its regard ([COUNCIL_SYSTEM.md](COUNCIL_SYSTEM.md), "Factions").

What it withholds is written down as **unpaid dues**, with the reason, and the Steward writes once a house owes `dues_letter_least_gold` in all: a few gold are no matter for the king. Her letter's orders name what sending each costs. The king may:

- **press** (`DUES_PRESS`): the house pays at once what its purse can, the rest stays owed, and it remembers;
- **forgive** (`DUES_FORGIVE`): the debt is struck out, and the house remembers that too, in proportion to what it owed, so forgiving a small debt buys little;
- **do nothing**: the debt stands. This is the default, and asks nothing of the player.

## 5. The houses' men

### 5.1 Whose a regiment is

A regiment belongs to the house that controls the province it was raised in ([MANOR_SYSTEM.md](MANOR_SYSTEM.md) §4). Soldiers follow land: a king who comes to control a province has its regiments, so a house keeps the manor that holds its province for it ([MANOR_SYSTEM.md](MANOR_SYSTEM.md), "Buying land"). Most of the realm's men are the houses'.

- **Always the king's**, wherever they were raised: the militia, the fleets, the royal household, the royal train, every regiment the crown recruited, and a hired company.
- **The crown recruits** in its own provinces, and in another house's only while that house's regard is at least `recruit_house_min_regard`.
- **A regiment changes house at the month's end**, when control of its province has changed, between the crown and a house or between two houses. It never passes to a foreign holder: when an enemy takes the manors, the regiment keeps the house it had.
- **Its free days go with it.** A province that passes to the crown and back within a year gives its men no new ones.
- **Its service** goes with it to another house, and ends when it becomes the crown's: the king's own men serve nobody and are his to pay from the first day.
- **The king loses no column at the front.** A crown's regiment that passes to a house while it marches, fights or stands outside that house's provinces serves the house's summons from that day, with the free days it has left, and stays under his orders.

### 5.2 At home

A house's regiment that is not summoned stands in its house's provinces and holds its towns' seats. The king sees it and can give it **no order**, not even to cancel one; the refusal says whose it is and offers the summons.

It eats its house's own goods first, free to the crown, but only in a town of its house's provinces. When that town has none, or in anybody else's town, it is fed as every regiment is ([GAME_RULES.md](GAME_RULES.md), "Supply, hunger and conduct"). Once summoned it is fed like the king's own.

#### Defending their own land

A house's men defend its land without being asked.

- A garrison that holds its home town stays there, and a regiment fights whoever attacks it.
- When the realm sees enemies in the house's provinces and the odds are good enough (`house_engage_odds_permille`), its free regiments inside those provinces march together on the nearest. They weigh themselves against every enemy seen there, by the same comparison the enemy uses. What the enemy is doing makes no difference; one already turning for home is let go.
- **Summoned men go on doing this** until the king's first order reaches them: one on their place, on how they fight, or an area task. An order on their food does not end it. It ends for that regiment and no other, which from then on stands where he leaves it. Summoned again another year, they begin so again.
- A regiment outside its house's provinces does not join in. It marches home first.

#### The way home

A house's regiment goes home by itself, to its camp town or the capital town of the province it was raised in. An enemy it meets may fight it, and after the battle it goes on.

- **When an enemy stops it without a fight** it is cut off. The king has a letter that day: which regiments of the house, where they stand and who is in their way. From then on it goes round the enemies it meets, though they can still attack it.
- **Only an enemy standing at its home town keeps it out.** It then goes to the nearest town the realm holds that is not besieged and waits there, or where it stands when there is none, and sets out again when he is gone.
- The king may summon it meanwhile. It goes on home until an order of his reaches it.

### 5.3 The summons

The king names the regiments he wants, or by default all of the house's that hold no town's seat (`HOUSE_SUMMON`). It rides by an ordinary courier. The house answers the day he arrives, by a sum and no dice, and its letter is filed that day.

A summons is refused before it rides when it would ask for nobody, when one to the same house is still riding, or within `summons_cooldown_days` of the last answer, unless an enemy stands on the realm's land.

```
score = the house's regard
      + summons_enemy_realm    if an enemy is on the realm's land
      + summons_enemy_house    and again if he is on the house's own
      + summons_owed           if the crown owes any regiment pay (below 0)
      + what its faction asks  if a member stands openly in one (below 0)
```

What a faction asks is the `summons` column of `data/council/faction_escalation.csv` ([COUNCIL_SYSTEM.md](COUNCIL_SYSTEM.md), "Factions").

The score gives the answer by `data/realm/summons_answers.csv`, from best to worst: all of them now; all of them, some days late; half of them, and money for the rest; money for all; a refusal. A house that controls no province refuses.

- **Half** is whole regiments, in the order the army lists them, rounded up.
- **A house sends only what its purse can keep** for their free days in the field. It leaves out the last until the purse is enough, and sends at least one if its answer is men.
- **The letter** states the answer, every part of the score, and how many points the next better answer lacks.
- **The letter on a coming raid** offers to summon the house whose march lies nearest the gathering host.

#### Shield money

A house that answers with half or with money pays for each regiment it does not send: `summons_shield_permille` of that regiment's field pay for its free days left, as far as its purse goes once the men it sends are provided for.

#### The king's counter-offer

The king may answer once a reply that fell short of "all of them, now", within `summons_counter_days` (`HOUSE_COUNTER`). The house then answers again at once by the same sum, for the regiments it has not sent, and that answer stands.

| Offer | What it adds to the house's memory |
|---|---|
| gold from the treasury | a point for each hundredth of the house's yearly tax, up to `summons_counter_gold_max` |
| a manor of the crown's, not pledged for a loan, at its value | the same, up to `summons_counter_manor_max` |
| its unpaid dues struck out | what forgiving them is worth (§4.2) |

- The letter offers each as a button, and says what the house would then answer: the least gold that reaches the next better answer, the least valuable manor outside a town that does, and forgiveness.
- Men sent but not yet come arrive no later than the new answer says.
- The shield money is settled to the new answer: the house pays the more it owes, or the treasury returns what is no longer owed, as far as it holds.

### 5.4 Service and the free days

From the day it comes, a summoned regiment takes the king's orders like his own, from where it stands.

- **It serves `house_free_days` a year free**: its house pays it, and after that the crown does. Each regiment has its own count, which runs from the day it comes to the day it is sent home. A late arrival, the march home and captivity spend none.
- **Each spring** gives new free days to every regiment that is not serving. One still in service has them when it is home.
- **The marshal writes once** when a house's men who came together have `house_free_days_warn` days left.
- **The king may send them home** at any time, all or some (`HOUSE_SEND_HOME`). They march home by themselves. The first time in a summons that he sends home men who had come and had free days left, the house is grateful. Men sent home before they come simply stay.
- **Nobody leaves a fight**: a regiment in a battle or a besieged town goes when that is over.

### 5.5 Pay

One rate holds for every man, whoever pays him: `wage_per_1000_per_month` in `data/army/noble_quality.csv`, for commoners and for nobles, who cost several times as much. That is the **field rate**. The **home rate** is `army_pay_home_permille` of it.

| The regiment | Who pays, and at what rate |
|---|---|
| the king's own, in a province the crown controls | the crown, home |
| the king's own anywhere else; a fleet at sea | the crown, field |
| a house's, not in service, in its house's provinces | the house, home |
| a house's, not in service, anywhere else | the house, field |
| a house's, in service, with free days left | the house, field |
| a house's, in service, past its free days | the crown, field |

Days are counted for each regiment, by rate and by who pays. The month's end pays the men it has then, for those days. Each payer's sum is rounded once. A captured regiment is paid nothing. What the crown cannot pay is owed (§8); what a house cannot pay is not.

### 5.6 Soldiers for hire

A crown with gold and no time can hire a company (`MERCENARY_HIRE`, in the recruitment window). The companies, their price, their men and their pay are `data/army/companies.csv`.

- **The price** is paid at once, and is about what raising as many men of that arm costs. It buys time, trained men, and nobody taken from the king's land.
- **They come to the capital** within days. While it is besieged or lost they wait outside the realm and cost nothing. None can be hired then either.
- **They are men of another realm**, with their own arms and food. Their dead are counted where they came from.
- **Their pay** is several times a common soldier's field pay, wherever they stand: they have no home, so no home rate.
- **They are the crown's own men**, and no house and no rebel can call on them. The crown hires one company at a time, and a company takes no recruits.
- **Their captain leads them.** He has no name and no place at court, so they march and fight without a noble of the realm. Their side has a commander in a battle only when another unit there brings one.

Their service ends in one of three ways:

- **Sent away** (`MERCENARY_DISMISS`) on any day they are not in a battle or a besieged town, once they are paid what they are owed and the days of the month so far.
- **Unpaid.** At the first month's end that leaves pay owing, their captain writes and names the month. If any is still owed after `company_unpaid_leave_months` (`data/army/balance.csv`), they go, and that company does not come again in this reign.
- **Lost**: wiped out, or taken whole.

## 6. Credit and custom

### 6.1 Loans

The crown borrows gold for a term (`LOAN_BORROW`) and repays it at once, at the end or earlier (`LOAN_REPAY`).

| Lender | What it can lend | How it feels about the crown |
|---|---|---|
| a house that holds land in the realm | what its purse holds above `house_lend_months` of tax | its regard |
| the guilds | `guild_loan_stock`, less what they have out | the guildmaster's opinion |
| a foreign realm | what its treasury holds | its standing |

- **The term** is `loan_term_months`. The lender's gift, a share of the sum, is settled when the loan is made: `loan_gift_permille_at_100` for a lender who thinks the world of the crown, rising evenly to `loan_gift_permille_at_min` for one at `loan_min_regard`. Below that he does not lend.
- **Repaying early** costs the same sum. A loan repaid on its terms is remembered well (`loan_memory_repaid`, `loan_standing_repaid`).
- **The church** frowns while the crown owes more than `loan_church_months` of its income, which here is the houses' dues less the ministers' salaries: the chaplain's opinion falls each month. In a month with no such income any debt at all does it.

#### Security

Every loan needs a security worth at least the sum. One security backs one loan at a time.

- **A manor**, taken by a house only: any the crown holds, at its value ([MANOR_SYSTEM.md](MANOR_SYSTEM.md), "Price"). While it is pledged it can be neither sold nor offered to a house.
- **A town's revenue**, taken by every lender, in a province the crown controls. It is the whole month of tax of the manor the town stands in, tariff included, and is worth `loan_tariff_worth_months` of that. Its code in orders and saves is `tariff`.

So a loan never moves a border: only a house of the realm can end up with the land.

#### Default

The lender writes two months and one month before the term. When it comes, the treasury pays what it holds. On the rest:

- a pledged manor becomes the lender's, and the rest is struck out;
- a pledged town's revenue is paid to him from the treasury each month until the debt is cleared.

A security the crown no longer holds passes or pays nothing. The lender remembers a default (`loan_memory_default`, `loan_standing_default`), and the crown's legitimacy falls (`loan_default_legitimacy`). A house that has lost its land since it lent is still repaid, still takes the manor and still remembers.

#### Called in

A lender may ask for his money before the term: the event EV-18 of [RANDOM_EVENTS.md](../../game_story/RANDOM_EVENTS.md). It is the loan the crown owes most on, of those not in default. The king may

- **pay** that day, as at the term;
- **take new terms**: a whole term from that day on the same security, with the lender's gift at today's regard added once more to all that is owed. Only a lender who would lend today gives them;
- **refuse**, which is a default with nothing paid.

### 6.2 Aids

By custom the king may ask every house for a special payment (`AID_ASK`): `aid_permille` of a year of its tax, as far as its purse goes.

- **Three occasions are custom**, each once a reign and at no cost in goodwill: to ransom the king, to knight his heir, to marry his eldest daughter. The knighting opens with Act II (`aid_knight_from_tick`). The other two are refused: the game has no captured king and no royal wedding yet.
- **For any other cause** the houses pay the same and every one of them remembers it (`aid_memory_outside`). Asked again within `aid_repeat_months` of the last, it costs twice as much as that one did, and so on. The crown may ask for one every `aid_rest_months`, and the button says what it costs now.

## 7. Foreign realms

### 7.1 Standing

Each foreign realm has a **standing** toward the crown, from −100 to 100. The stance the player reads (Friendly, Neutral, Suspicion, Rival, Enemy) is the band the standing lies in, by `data/realm/standing_bands.csv`. A stance changes only once the standing is `standing_band_margin` past the edge, so it does not flicker.

- At the start each realm's stance in the map pack sets its standing, inside that band.
- Ally, Vassal and Suzerain are treaties, not bands. They do not move.
- The rebels are no foreign realm: they have no standing, and none of what follows is open to them.

| What moves it | How |
|---|---|
| an open trade route | up each month, `standing_trade_open`, as far as `standing_trade_cap` |
| closing one | down, `standing_trade_closed` |
| a gift, a tribute | up (§7.2) |
| a loan repaid, or in default | up, or down (§6.1) |
| its host stands in the realm, or the crown besieges a town it defends | to `standing_host_cross` at once. Nothing raises it until that is over and `standing_lock_days` have passed |

**What the band decides**: the tolls on trade with that realm (§11) and whether it plots. The standing itself decides whether the realm lends, and for what gift.

Standing starts no war and ends none. A war is a host on the march, and the stance follows it.

A realm's treasury is one number. Each month it moves part of the way (`foreign_treasury_refill_permille`) toward `foreign_treasury_months` of that realm's crown income, so loans, gifts and plots are paid from and into something that finds its level again.

### 7.2 Gifts and tribute

- **A gift** (`REALM_GIFT`) is gold paid once. It raises the standing by its size against the realm's monthly income (`gift_points_per_month`), up to `gift_points_max`, and is worth less for each gift of the last year (`gift_repeat_cut_permille`).
- **Tribute** (`TRIBUTE_SET`) is gold paid each month's end for a set number of months, or until the king ends it. Each month paid in full raises the standing (`tribute_standing`) and lowers the crown's legitimacy (`tribute_legitimacy`). The militarists on the council dislike it.
- **Tribute can keep a host at home.** Paid in full to the raider realm for `tribute_keeps_reserve_months` in a row, up to the last month's end before its reserve host's day, it keeps that host home for good. The main host and the foray come all the same ([PROLOGUE_ACTS.md](PROLOGUE_ACTS.md) §4.1).
- **The order says what it buys before he pays**: that it would keep the reserve home, that too few months are left, or that the closed river road already keeps it there and tribute adds nothing.

### 7.3 Plots

A realm whose stance is Rival or Enemy, and whose treasury holds more than `plot_spare_months` of its income, pays the house with the lowest regard each month: `plot_permille` of what lies above that. The house's purse grows and its memory of the crown falls (`plot_memory`).

A spymaster with intrigue of `plot_find_skill` or more finds it out, and his letter names who paid and who was paid. Otherwise the house's log shows only gold, for no reason the court knows. No realm begins the game as a Rival or an Enemy of the crown, so plots follow from bad diplomacy or war.

## 8. An empty treasury

### Who is paid first

At the month's end the crown's income and its bills come in this order:

1. the houses' dues come in;
2. loans that fall due are paid, and the revenue of towns pledged for a loan in default;
3. the ministers' salaries;
4. what the field wore out of the army's gear is made good: from the stores over `army_gear_food_kept` months of the army's food, then by purchase with no more than stands over the men's pay of step 6 (arrears among it), then from the stores down to `army_gear_food_least` months, and the rest goes short ([GAME_RULES.md](GAME_RULES.md), "Worn gear");
5. the trade tolls come in;
6. the men's pay: the crown's own first, a hired company among them, then the houses' men past their free days;
7. tribute to foreign realms.

The ministers are paid in full whatever the treasury holds. The rest is paid only as far as it goes, and what is missing is not all treated alike: a loan is in default, pay is **owed** and written down for each regiment, and a tribute that falls short is not owed, but breaks its run of months.

Each purse's hint in the top bar says what this month will bring it (`MonthAhead`: the days to come cost what the last thirty did, and the month's end is settled as it will be). The figure beside the purse is what the last month did; before any month has been lived, and beside a treasury that holds nothing or owes any man his pay, it is what this month will bring. The hint of such a treasury says how much pay will still be owed at the month's end.

### The steps

| | What happens | Who tells the king |
|---|---|---|
| 1 | The treasury will be empty within `steward_treasury_warn_months` | the Steward, in council, with the month |
| 2 | Pay is a month behind: the unpaid regiments lose heart | the marshal, each month that pay is owed |
| 3 | `army_unpaid_desert_months` behind: their men begin to desert | the same letter, which also names the day the houses go home |
| 4 | `army_unpaid_leave_months` behind: the houses take their regiments home | each house, by letter |
| 5 | A loan falls due and is not paid: the security is taken | the lender, two months and one month before (§6.1, "Default") |

- **Step 1** weighs a month of the crown's pay, for every regiment it pays today and where it stands today, against the month's income: the dues that reach it and the tolls, less the salaries. Arrears are left out.
- **Step 2** counts each regiment's months in a row unpaid. From the first, its morale drifts toward a lower mark (`army_morale_unpaid_mark`).
- **Step 3** makes want of pay a third cause of desertion, beside low morale and hunger ([GAME_RULES.md](GAME_RULES.md), "Supply, hunger and conduct").
- **Step 4** takes home a house's regiments in service, with no thanks for sending them. One in a battle or a besieged town goes the first day it is free. The arrears stay: a house summoned again while its men are still that far behind takes them home again. The house's memory falls each month its men are owed, and not a second time for leaving.

None of this ends the reign. The houses' purses, their men and their regard are what a faction lives on ([COUNCIL_SYSTEM.md](COUNCIL_SYSTEM.md), "Factions").

### Sending the idle home

The marshal's letter on missed pay also says what is spent for nothing: the regiments the crown pays at the field rate that stand in the realm with no enemy within `pay_letter_foe_km`, hold no siege and are not on the march. It gives what a month of them costs where they stand and at home, and names the dearest (`pay_letter_regiments`).

It offers the orders that send them all home as things stand when the letter is read: one for the crown's own (`CROWN_SEND_HOME`), one for the men of each house. The first costs no gold and needs no courier, so that a king with nothing in the treasury can still give it; its price is what the militarists on the council think of it.

### The king's own gold

The king may give the treasury any sum out of his own purse at any time (`TREASURY_GIFT`). It is a gift and no loan: no order takes it back, and what it costs him is the land it could have bought.

- The page of his own realm offers a step (`own_gold_gift_step` in `data/economy/balance.csv`) and all he has.
- An order the treasury cannot pay is refused with its price. When his own purse would cover what is missing, the refusal says what that holds and leads to the page.
- With the warning of step 1 the Steward proposes the sum that keeps the pay for those months, as far as his purse goes.

## 9. What the king knows and sees

### What the king knows of a house

- Its dues, what it owes him, what he owes it and its men are exact. So are his own purses.
- Its purse is a word: poor, sound or rich, by the months of tax it holds (`house_purse_poor_months`, `house_purse_rich_months`). The Steward's letter on a house that begins to withhold states it exactly, and a spy in its land brings an estimate. The page then shows the newest report, with its date and how far it is to be believed.
- What pressing finds, gold or an empty chest, the king learns even while the purse is only a word.

### The house's page

A click on a house's name opens its page in the left column: its voice, its regard and what makes it up, its purse, dues and debts, its people at court, its men, and the newest entries of its log with their reasons (`house_card_max_log`). What comes every month, pay and withheld dues, takes one row each. Every order to the house is a button there: press, forgive, summon, send home, borrow, repay, and buying one of its members away from a faction.

Dues, households and pay settle by themselves. A letter comes only when something needs the king.

### A realm's page

It opens from the stance on any card of the realm's land ([GAME_RULES.md](GAME_RULES.md), "The screens").

- **A foreign realm's** tells its standing and stance, this month's toll, its treasury as a word, what the crown owes it, the tribute set and what a tribute would buy. It offers a gift of one month of its income, a tribute (`tribute_default_permille` of that, for `tribute_default_months`) or the end of the one set, and a loan.
- **The player's own** is the crown's credit: each open loan with its lender, sum, term, security and repayment, what the guilds can still lend, the aids, the king's own gold for the treasury, the royal relief, and whom he holds in his cells.
- **A page's loan** is all the lender can lend, against the least valuable security that covers it and that he takes: for a house a manor outside a town before a town's revenue. Where none covers it, it is as much as the most valuable covers.

## 10. Goods and the factor

Rows named in this section and the next without a file are in `data/economy/balance.csv`.

### Goods and their two kinds

`data/economy/goods_economy.csv` gives each good a price in whole gold and one of two pools. **Strategic** goods feed and arm the soldiers and lie in the towns' stores ([GAME_RULES.md](GAME_RULES.md), "Supply, hunger and conduct"). **Civil** goods feed the court, are what buildings cost, and are what the king gives away. A pool is counted in units of one gold's worth at the base price, and the player reads it in carts ([I18N.md](I18N.md) §5): a cart of civil goods is `cart_civil_units` of them, of strategic goods `cart_strategic_units`.

The crown and the king's own house each have both pools. Who gets what is in §3.

### The factor's price

What the crown and the king sell goes to one buyer, the factor, whichever market they sell at. He has barns for each pool.

- **With empty barns** he gives his full price: the market's price ("Buying and selling") less his cut (`goods_trade_spread`).
- **What he was sold lies in his barns** until he has sold it on: `goods_factor_sells_on` of a pool each month. The more lies there, the less he gives, in a straight line down to `goods_factor_least_permille` of his full price with full barns (`goods_factor_room`). Then he buys nothing more.
- **A sale is paid along that line**, so it brings the same in one order as in many. A little each month keeps its price; a whole store thrown on the market at once does not.
- **The crown's buildings widen his trade**: a granary, a market and a harbour that work on the crown's land each let him sell on more a month (`market_per_tick` in `data/economy/manor_buildings.csv`), and his barns grow in the same measure. So a king who builds sells and gives more, at a better price.

The LEDGER shows the price, what lies in the barns and what the buildings add before he sells. The Steward proposes no more than the factor sells on in a month.

### Buying and selling

| Order | What it does |
|---|---|
| `GOODS_SELL` | sells goods of a pool out of the crown's stores, or the king's own (`from=lord`), into the treasury |
| `GOODS_BUY` | buys goods of a pool for the crown's stores, out of the treasury |

Either may name a province of the realm: it is then made at that province's market (§13). With none named it is made on all the realm's markets together, at their prices weighed by their needs. A province whose seat is besieged, by either side, or held by force is not traded with by name; an order that names no province deals with the realm's markets as a whole, those among them, unlike the army's buying.

- **A purchase** costs the market's price and the factor's cut on top (`goods_trade_spread`).
- **A sale** fetches the price less the cut, and never more than the cheapest purchase in the realm costs at that moment, so nobody is paid more for goods than it takes to fetch them. A purchase that empties the cheapest market raises its price at the month's end, and that limit with it: a round trip over the month can then gain a few gold.
- **Over the seasons it is trade**: buying at harvest and selling in the hungry months earns a few hundred gold over a lean year, far more than a quiet year's prices give.
- **A market keeps** `market_keeps` of a month's need for its people. A purchase of more than lies there over that is refused.
- **The goods move at once**: a purchase comes off the market's stock and a sale goes on it, over the realm a purchase by what each market has for sale and a sale by what each needs. The posted price answers at the month's end.
- **Gold is whole**, rounded once for the order: what the crown pays up, what it gets down.

### The king's own goods

What the king's own lands yield is not only for building. He may turn his civil goods to the realm in three ways. Each goes through the factor's hands: it is worth what he would pay that day on the realm's markets, it fills his barns, and it is refused when they are full.

| Order | What it brings |
|---|---|
| `GOODS_SELL`, `from=lord` | gold for the treasury. His strategic goods can be sold so too |
| `GOODS_GIVE`, `to=people` | contentment, `goods_give_contentment_per_1000` for each 1,000 gold of worth; the goods go on the realm's markets |
| `GOODS_GIVE`, `to=town` | strategic goods in the crown's stores in one town of the realm that is not besieged: as many as that worth buys at the day's price of arms in the town's province (§13), the realm's where it has no market |

So he chooses each month between the three, and with the crown's grain, which sells to the same factor. The LEDGER offers them with what each comes to today. The Steward proposes the sale when the treasury is low and the crown has no grain to spare, the Chaplain the gift when the people are discontented.

His own gold he may give to the treasury (§8, "The king's own gold").

### What the army buys from the houses

A town that feeds a regiment gives the crown's goods first, then the king's own, then the houses' own. These are bought at their worth at the posted price of strategic goods in the town's province (§13), at the base price where it has no market, and `supply_buy_markup_permille` (`data/army/balance.csv`) on top, as far as the treasury goes. No market's stock moves: these goods lie in the house's own store. The gold enters the purse of the house that controls the town's province.

## 11. Trade routes and tolls

A trade route is all that the realm's markets sell to one foreign realm. The routes come from the map's trade and follow who holds each market's town now, so land won or lost moves them.

- **The crown's toll** on an open route is `trade_toll_permille` of its monthly worth. It is scaled by the buyer's stance (`toll_permille` in `data/realm/standing_bands.csv`: more from a Friendly realm, nothing from an Enemy) and by how well the Steward runs the trade, who may keep some of it.
- **The king may close a route and open it again** (`TRADE_ROUTE_SET`). A closed one pays nothing. Closing lowers that realm's standing and the guildmaster's opinion (`trade_close_opinion`); an open one raises the standing month by month (§7.1).

## 12. What the balance keeps

A change to the economy's numbers keeps these true of the default map. The runs `test_house_contract_run.gd`, `test_house_service_run.gd` and `test_credit_run.gd` in `tests/simulation/` hold them, and play only when asked for.

- **A quiet king is safe in his first year**: with no order given no house withholds more than a small part of its dues, the crown owes no pay, and no foreign realm plots against it before the first host crosses.
- **No hoards and no beggars**: no house's purse passes a year of its tax, but for one that sold land, was paid by a plot or had a loan repaid, and none is empty at home in peace.
- **War has to be paid for**: a king who summons every house and never sends the men home falls behind with their pay within a year, and the first house soon takes its men home.
- **Goodwill is an army**: with every house well disposed the king can bring most of the realm's men to the field; with every house hostile, only his own.
- **The story moves with it**: the gold that the prologue's bond asks for is what the treasury holds at the reckoning when no order was given, less what the chapter means the king to spend, rounded. Measure it again with `tools/balance/chapter0_numbers.gd` when the crown's income changes ([PROLOGUE_ACTS.md](PROLOGUE_ACTS.md) §3.4).

## 13. The markets of the provinces

Each province of the crown's realm has a market of its own: how many units of each pool (§10) lie there for sale, what each pool fetches, as a share of its base price, and how many of the province's working hands stand at strategic goods, as a share of those at rest. A cart at the base price fetches the gold of its units. No other province has one. The market towns of the map are another thing: they make the trade routes (§11), and an order given at one is given at its province's market. The values are the `market_*` rows of `data/economy/balance.csv`.

A reign opens with some months of each province's need in its market, at the base price and with its hands at rest. The reign's opening month is settled like any other, so the prices have usually moved a step when the player first acts. A province the realm loses loses its market at the month's turn, and one it gains opens one then. The month's turn does this, before the buildings take their inputs:

- **Make.** Goods of each pool come on its market, in proportion to what the province's manors yield of that pool, and as its hands turn it: with more of them at strategic goods more of those come and fewer civil goods, several units of civil goods lost for each strategic unit gained, and the other way round with fewer of them. The civil goods that the hands add or take are never more than a set share of what comes with the hands at rest. A market that already holds many months of a pool takes less of the province's own: up to the month's need everything comes as before, and of what is over it a share that falls, by a straight line, from all of it at the cover `market_full_cover` to none of it at `market_full_end`. Neither rule moves what the manors yield, nor what any purse or store takes of it.
- **Eat.** Its people eat their need out of the market: less of it above the base price, more below. What the market does not have is not eaten.
- **Trade.** Goods go between provinces that touch, from the cheaper to the dearer, in several trips: no more on a road than it carries, and none where the two prices are nearer than the trip costs. A road carries a share of what the smaller of the two needs in a month. Cheaper and dearer go by the prices that the stocks ask as each trip sets out, not by the posted ones, which move at most one step a month. The road to a province is cut while its seat is besieged, by either side, or held by force, and no goods leave the realm.
- **Price.** Each pool's price takes one step towards what its stock asks: the longer the stock lasts, the less.
- **Hands.** Last, the province's hands take one step towards what the two new prices ask: more of them at strategic goods the further those stand above civil goods, each against its base price, fewer the further they stand below, and those at rest where the two are alike. The benches bound them both ways.

Two laws, as each is in force in the province, and the king's roads ([`MANOR_SYSTEM.md`](MANOR_SYSTEM.md), "A province's road") reach the markets:

- **Tariff.** For each point over the rate the reign opened with, the province needs a little less of civil goods, and every trip into it costs more; under that rate it needs more, and trips cost less, never under nothing.
- **Grain ration.** Where the grain law is `ration` the province needs less of civil goods; `release` is as `market` here.
- **The king's road.** A road between two provinces carries more for each of the two where it stands.

The need that these laws leave is the province's need everywhere: in what is eaten, in how long a stock lasts and so what it asks, in what a road carries and in the months a market opens with. Neither law moves the need of strategic goods.

**The king trades there** (§10, "Buying and selling"): what he buys comes off a shelf, and what he sells or gives to the people goes on it. **So does his army**, for what wears out in the field and his stores cannot spare ([GAME_RULES.md](GAME_RULES.md), "Worn gear"): it comes off the strategic shelves under a cause of its own.

**Why a price is what it is.** Each shelf keeps what has moved its stock of late, in thousandths of a unit, so that a small move does not vanish as it fades, more goods counting up: what the hazards kept off it of the province's own rent, what its hands turned more or fewer than at rest, what came in over the roads less what went out, what the price held back of the need (or had eaten over it), and what the laws took off what would have been eaten. The king and his army have causes of their own there. Each month every cause is first kept at `market_cause_kept`, then gets the month's units; one that has faded to nothing is dropped. The kernel tells what a price stands over or under the base in gold a cart, line by line: each cause by what its units move the cover; then what is left of the price the stock asks, which is what this land has long made and eaten; then what the posted price has still to go. The lines add up to the price exactly, and the realm's are its provinces' weighed by their needs, as is the realm's price.

**Levers, and a look ahead.** What the king can do about a price is, on a province's market: sell the crown's goods there, build the province's road where it would bring him something (crown manors, and no road yet), ration the grain (for civil goods), set the tariff a step up or a step down, and, for civil goods, build a mill, where a manor of his there could take one but for its price. On the realm's: the sale and the laws. A province that is not the realm's has no lever, and a realm with no market has none. The sale offered is up to `market_lever_carts`, in whole carts, no more than the crown has or the factor takes. Which way the tariff helps hangs on whether a province feeds itself or is fed by the roads, so both steps are offered. Each is given by its own order or on its own page, and is refused as that order is.

For each the kernel tells what a cart would fetch after two more month's turns, beside what it would fetch with nothing done: the markets' own month, with the rents of the two months to come, so a hazard that ends by then has ended; a sale made and a road built today, a law as if every courier had arrived. It leaves out the enemy's moves, later orders, couriers on the road, the gear the army buys, and what the two months do to the buildings. A mill takes longer than two months and has no figure; neither has an order that is refused; a decree that cannot be given yet is told as if it could.

Nothing is paid for what the month moves, and no purse, store or mood moves with it: gold changes hands only for the king's own orders and for what is bought for his army. The ECONOMY page lists the markets and their levers ([GAME_RULES.md](GAME_RULES.md), "The screens"); an order, its advice and the ledger line name the market and the price of a cart there, the sheets of the tariff and the grain law on the LAWS page say what bread would fetch two months on, and DEV MODE sets a market's stocks, prices and hands.

A change to the `market_*` values, to what the markets take from the land, or to what the army buys of them, keeps these true of a reign with no order given. `tests/simulation/test_market_steadies.gd` holds them, with their figures and the months they are held over, and plays only when asked for; `tools/balance/market_run.gd` prints them for longer and for any seed, and with a war's gear bought off the markets (`--war`).

- **A reign without the lean year stays in store**: the civil goods of the realm and of each province last comfortably, and nobody goes short.
- **The lean year passes**: the realm's civil stocks come back.
- **Prices settle**: no province's price swings to and fro.
- **No market fills without end**: over four years no province holds more of a pool than the fade's end (`market_full_end`).
- **War is felt, and passes**: half a year of a great host in the field, its gear made good with the reign's own stores as far as they spare it, leaves strategic goods well dearer than in peace, and a year and a half after it they cost about what they would have.
