# The Council System

This document holds the people around the king: what the ministers raise and propose, what moves their opinion, their ties and quarrels, the factions up to open revolt, and what the king can do to one person.

| Section | Open it for |
|---|---|
| Rules that hold everywhere | who decides what is said, how a figure is named here, what the model does |
| What the council raises | the month's concerns, who speaks for each, the orders they propose, grain and the bond |
| Scaffolding decay | how much help the council gives in which year, and the explanation of a first order |
| Every order has a place of its own | where the king gives an order without a minister |
| Deeds remembered | a councillor's one line about something the king did months ago |
| Filling a seat | what an empty seat costs, who can be asked, how the story speaks of an empty office |
| What a person is made of | attributes, skills, ideology, traits |
| What moves an opinion | how a decision is judged, tone, promises |
| Council debates | when two ministers fall out, and what the king's ruling does |
| Relationships | ties between people, how rivals and friends come about, the blood feud |
| Factions | members, strength, stages, obstruction, the faction's page, the king's two orders; "Factions that form by themselves" |
| Open revolt | who rises, with what land and men, how the war is won and lost |
| Arrest and exile | a cell, exile, letting somebody go |
| The Spymaster's inquiry | looking into one person |
| Not built yet | what is planned and missing |

## Rules that hold everywhere

- **The kernel decides who speaks and what they propose.** A suggestion is a real order with real parameters, checked by `ActionSystem` before it is offered, so it is always legal and the crown can always pay for it. No random number decides anything here but the Spymaster's inquiry and the drawing of random events.
- **The model is asked in two places only**, one call each: for the answer to what the king types, and for the two speeches of a debate. The first may also turn his words into orders and small changes, which the kernel checks like any others. The council's briefing, its proposals and its last words are lines of `data/council/templates.csv`, tinted by the speaker's traits (`TemplateVoicer`), and events are authored prose. What a prompt holds is in [role_player.md](role_player.md), "LLM context contract".
- **What the council says is prose.** Its summary names what was decided and gives no figures, and a suggestion reads as a person would say it. The figures stand beside the words, in the cost under an option and in the ledger lines.
- **Every change of an opinion, a tie or a faction carries its reason**, and the player can read it: the last reasons are the tooltip of a person's opinion.
- A name in `code type` with no file beside it is a row of `data/council/balance.csv`. What an order costs besides its price is its row in `data/realm/order_costs.csv`, how long it rests its row in `data/council/policy_actions_court_additions.csv`.
- What each screen shows is in [GAME_RULES.md](GAME_RULES.md), "The screens".

## What the council raises

At each month's close the kernel looks for what is wrong in the realm (`ConcernScanner`), finds orders that would answer it (`SuggestionGenerator`), and draws an event (`EventSystem`). The king answers on the talk sheet, by a click or in his own words.

**A concern is a figure past its line.** The lines are `data/council/concerns.csv`: of a metric's rows, the first whose months and `requires` hold counts. Three things are concerns besides:

- the men's pay is about to empty the treasury ([ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §8);
- the king was told of a faction (`concern_faction_stage`; "Factions", below);
- a faction is in arms ("Open revolt", below).

**While the bond stands**, from the month after its four figures are set until the reckoning, the lines are the bond's ([PROLOGUE_ACTS.md](PROLOGUE_ACTS.md) §3.4).

- The purse and the stores are weighed by where this month's income leaves them on the day of the reckoning (`by_tick`). The peace and the people are spoken of a little before their line (`warn`). A king who burned the mills is held to the iron bond.
- Harvest Day is not in the Steward's figure until it has been heard, and the Steward says which of the two holds.
- In the month of the reckoning the purse and the stores are told as they were noted when it opened (`Bond.open_month`), whatever has come in since.
- The page of the bond on the MISSIVE board ([CHAPTER_0.md](CHAPTER_0.md) §7) reads the lines the reckoning reads, and the council its own rows of the same lines; `test_bond.gd` holds the two together.

**Each trouble has a seat that speaks for it** (the `seat` column). With that chair empty the first filled seat of `council_seats.csv` speaks, so an empty chair keeps nothing quiet.

**Where two seats would meet one trouble in opposite ways, the king hears both.** The gravest concern first, each brings up to two answers from different ministers, three orders in all. An answer that is already the law, or that the crown cannot give or pay for, is left out and the next takes its place.

| Trouble | One answer | The other | Then |
|---|---|---|---|
| Stores | Steward: ration them (the people pay) | Chancellor: buy grain (the purse pays) | a granary |
| Purse | Steward: the king's own gold, where the men's pay is about to empty the treasury; else raise the tax (the villages pay) | Chancellor: tithe the church (the church pays) | sell the grain above the stores' line, or the king's own goods |
| Unrest | Chancellor: ease the tax | Marshal: harder courts | no Havoc without the king's word |
| The people | Chaplain: open the stores (the stores pay) | Chancellor: gentler courts (the peace pays) | the host's hands off the villages; no Havoc; the king's own goods to the people; a royal relief |
| The church | Chaplain: endow it | Marshal: the host spares the churches | |
| The army | Marshal: drill | | |
| The crown's name | Spymaster: answer the rumours | Marshal: envoys are safe | |
| No open town walled before the invasion | Marshal: a wall for the most exposed one | | |
| A town of ours in the enemy's hands | Marshal: besiege it, or call the house whose men are wanted for it | | |
| An empty seat | the minister who would have one candidate | the minister who would have another | |
| A faction | whoever speaks of it: the cheapest order against it | | |

**A lost town is won back when there are the men for it** (`WinBack`). While a foreign host holds a town of the crown's, the Marshal takes the one with the fewest of the enemy about it and proposes the next step, before every other trouble.

- **He counts what the king could know**: the enemy's men last seen within `win_back_reach_km` (20) of the town, and the king's regiments that could march today. Who holds a town's seat stays there, and so do a militia, those in a battle or a besieged town, and those who have lost heart.
- **With half as many men again as the enemy** (`win_back_men_permille`, 1,500) *(tune)* he proposes the siege, by all of those regiments: the order the king gives in the WAR ROOM ([GAME_RULES.md](GAME_RULES.md), "The king besieges"). How the siege is pressed is the king's to order, on the siege's page.
- **With fewer**, where the houses' men would make up the number, he proposes a summons to the house that would send most, one house a month. The other houses are the king's to call.
- **He says nothing** of a town that nobody has seen lately, of one that there are not the men for, or while a siege of the king's is under way.
- He says nothing of where the king is, and counts nothing by it. The rebels' towns are the revolt's ("Open revolt").
- Once the council only reminds ("Scaffolding decay"), he still names the town and says whether there are the men; the order is the king's to find.

**In a quiet month** a standing menu fills up to two suggestions, the one proposed longest ago first: drill, a road, an endowment, scholars, a charter for the guilds, a tournament, the rumours answered.

**No advice stands two months running.** An order proposed rests for `advice_rest_months`, taken or not. The trouble itself is spoken of every month it lasts. An advice the king has taken is not offered to him again on the same day.

**What the council says is worked out when it is said.** Which orders it has for the month is settled at the close; its concerns, their figures and the sum of a proposed purchase follow the realm through the month, on the incomes of the month that closed. A harvest that fills the stores quiets the Steward the same day, and an offer the crown can no longer give, or whose trouble is over, is not made. At the court an order already given stands as taken.

**The Steward says when the stores fill by themselves.** Beside what they hold she says what they gain in a month, their line, and in how many months they reach it at that pace. While that is before the next winter begins, nobody proposes to buy grain. The offer of rationing says what the court's table then takes from them in a month and what it takes today, the figures LAWS shows.

**Buying grain is called dear before it is paid.** The Chancellor says how much comes in and how far that still leaves the stores from their line; the price stands under the answer. While the bond stands and the price would leave the purse short of the bond's gold on its day, the purchase is still offered, with what the purse would hold then and what the bond asks: the king weighs the two. Once the reckoning's figures are noted, none is offered that month.

**The Steward's granary is the manor building**, begun on the manor that [MANOR_SYSTEM.md](MANOR_SYSTEM.md) §7, "Where the king names no manor", picks. She names the manor, the days it takes, what it brings a month and to whose stores, and, until the prologue's harvest is counted, what it adds there; the price, in the king's own goods, stands under the answer. Where no manor can take one she does not propose it.

`tools/balance/council_advice.gd` prints what the council said, month by month, over whole reigns.

## Scaffolding decay

The council teaches in the first year and helps less as the king learns. The phases are the rows of `data/council/council_phases.csv`:

| Phase | What the ministers do |
|---|---|
| **Guided** | They raise concerns and propose orders, a button each, and explain the king's first order of each kind |
| **Assisted** | They raise the same concerns and propose nothing: the order is the king's to find |

In the month in which the council stops proposing, its summary says so.

**The king can keep Guided for ever**, or let it follow the months again: a row of the pause menu. The choice belongs to the reign and is saved with it, because it changes what the council proposes. Kept after the first year, the proposals come with the next month's close; let go, those of the month leave at once.

**The first order of each kind is explained** (`OrderLessons`): what it has moved so far, whom it pleased most and whom it displeased most, then what follows from it and what to watch. The figures are the sums of the lines the order really filed, and the words are templates (`lesson_*`).

- `data/council/order_lessons.csv` names the orders that are explained and who holds the matter. Whoever proposed the order this month explains it instead. An order the council can propose has a row. Orders in a battle or to a siege under way, on a regiment's camp and between persons have none.
- A law with a row is a kind of its own; the others share one line. A law the story has already changed counts as given.
- It stands in the talk as the minister's own words. After an order given in a talk, or in the council's column, it follows at once. After one given elsewhere, the minister says it when the king next faces them, or before the council's last word if they are in the room. It is said once, and what was not yet said is not saved.

## Every order has a place of its own

What a minister proposes can also be given without them and without typing, with its price said beforehand and, where it is refused, the reason. An order the council learns to propose needs its place in the same change: `test_orders_of_their_own_place.gd` asks every place for what `SuggestionGenerator` can propose, all but the king's own gold.

| Order | Its place |
|---|---|
| A law | the LAWS tab |
| Buying, selling and giving away civil goods | the LEDGER, on the civil goods |
| A relief for the people, the king's own gold for the treasury | the realm's own page |
| A faction's demand granted, a member bought away | the faction's page, and the letter about it |
| Walling a town | the card of an open town of the realm |
| Drilling the army | the menu of any land regiment of the realm ([GAME_RULES.md](GAME_RULES.md), "Drill") |
| A granary | the card of the manor it is built on, and the card of a province of the realm, which picks the manor |
| A road | the card of the province it is built in ([MANOR_SYSTEM.md](MANOR_SYSTEM.md), "A province's road") |
| The Spymaster's whisperers | the Spymaster's own page |
| Filling a seat | the empty chair in the council's row by the seal |

`RealmOrders` and `CouncilSeats.offers` make the offers of the drill, the works, the whisperers and the seat.

## Deeds remembered

Months after the king did something, a councillor who comes to him about something else ends with one sentence about it, and explains nothing. It moves no figure, and nothing on the screen marks it (`Deeds`, `Remarks`).

| Deed | Who has a line about it |
|---|---|
| a battle lost | the Marshal, the Steward |
| a battle won | the Marshal, the Spymaster |
| a town lost, or a province gone over to the rebels | the Chancellor, the Steward |
| a town taken | the Steward, the Chaplain |
| somebody in the king's cells | the Spymaster |
| somebody sent into exile | the Spymaster, and whoever now sits in the chair they left |
| the monastery's wax money stopped (C0-22W) | the Steward, the Chaplain |

- **When.** At the month's close, between `deed_from_months` and `deed_until_months` after the deed, at most once in `deed_rest_months` across the whole council. A deed is spoken of at most `deed_most_remarks` times, each time by somebody else.
- **By whom.** Only a councillor who has a matter that month: a concern, or an order to propose that answers one.
- **Which.** One nobody has spoken of yet before any other; of those the largest first, then the newest. A battle weighs its dead (of a lost one the crown's own, of a won one both sides'), and one under `deed_least_dead` is no deed; everything else weighs its `deed_size_*`.
- **Only what is so.** The king must have a report of the battle, and names and numbers come from it. A town won back is no longer spoken of as lost, nor somebody let go as a prisoner, not even later in the month that chose the line.
- **The words** are the rows `deed_<kind>_<seat>` of `templates.csv`, one sentence each, without a judgement of the king. A line is said once in a reign. A fact of the story becomes a deed when it has a row under its flag's name.

A line whose speaker the king did not hear that month was not said: it may come again, and the rest does not run.

## Filling a seat

A minister who leaves the court or dies leaves an empty seat. What that costs the crown lasts until somebody sits there, and is the seat's `vacancy_penalty` in `data/council/council_seats.csv` (`EmptySeats`):

| Empty seat | What it costs |
|---|---|
| Chancellor | administrative capacity, besides what the Chancellor's own skill added |
| Marshal | each month a share of the training of every regiment under the king's orders, none past what it began with ([GAME_RULES.md](GAME_RULES.md), "Drill") |
| Steward | a share of every month's tax, of the crown's dues and of the king's own manors |
| Spymaster | nobody warns the crown of a conspiracy, and no inquiry can be made |
| Chaplain | legitimacy each month |

The empty chair by the seal says it, and so does a minister's own page beside what their arrest costs.

**Who can be asked.** `RECRUIT_COURTIER` (`SeatFillOrder`) fills a seat with somebody the court already has. The rows of `data/council/candidates.csv` say who can be asked to which seat, from which month, on what condition, for how much gold, and which minister puts them forward. The order's own price comes on top.

- **Nobody who thinks ill of the king serves him**: below `recruit_min_opinion` the candidate refuses, and the refusal says what may change it. One who has a seat, has left the court, is dead or is a prisoner of the enemy cannot be asked.
- **It is remembered**: the one seated thinks the better of the king (`recruit_opinion`), each other candidate who could have had the seat the worse (`recruit_passed_over_opinion`). A commander gives up the regiment.
- **The council asks for it** every month in which somebody can be asked, and two ministers name two people. A grave trouble, such as a dearth, is heard first.
- **The chair stands by the seal** from the first month in which anybody can be asked to it, also in a month when nobody can be, and names all who can.

**How a seat falls empty.** The king sends its holder away ("Arrest and exile", below), or the Duke's party takes up arms, since every open member of it leaves their seat as they rise. The story can also give the Marshal's seat to Captain Hale (C0-34M, C0-34B). The Chaplain's seat has no candidate, so its holder cannot be sent away. Before a seat gets rows, the scenes that call its holder by name have to be checked.

**The scenes keep to the truth.** A scene that means the office asks for `seat_filled=<seat>`; one that means the person asks for `holds=<seat>:<character id>`. The scenes that depend on it are in [PROLOGUE_ACTS.md](PROLOGUE_ACTS.md) §3.7.

- Prose that only names the office writes `{the_marshal}`, `{the_steward}` or `{the_spymaster}`: the office while somebody holds the seat, and its clerk ("the Steward's clerk") while nobody does.
- `{old_steward}` is for a line that remembers the reign's first years: the Steward while Mirella holds the seat, and the clerk whoever else does (`CouncilSeats.spoken_of`; [I18N.md](I18N.md) §5).
- Such a line leaves the holder's sex open for the Marshal, who may be Princess Nora. Whoever can be Steward is a woman, and whoever can be Spymaster a man, and so are their clerks.

## What a person is made of

A person's row is in `data/council/founding_council.csv` (the first five ministers) or `data/council/roles.csv` (everybody else). It holds four separate things:

- **attributes** (0 to 100): who they are. Which rule reads which is in [role_voices.md](role_voices.md), "The nine axes";
- **skills** (0 to 20): what they are good at. Which rule reads which is in [role_voices.md](role_voices.md), "Numeric skills";
- **ideology** (−100 to 100 on each of five axes): what they want ("Ideology", below), with `policy_sensitivity`, how much they mind;
- **traits** (`data/council/character_traits.csv`): each shifts attributes and skills as the person is made (`CharacterFactory`). No trait shifts an ideology.

Who they are in the story is in [role_player.md](role_player.md).

### Ideology

| Axis | −100 | +100 |
|---|---|---|
| `centralism` | Feudal privilege | Royal absolutism |
| `militarism` | Mercantile | Martial |
| `orthodoxy` | Tolerance | Religious rigour |
| `tax_incidence` | Burden the commons | Burden the nobles |
| `expansionism` | Consolidate | Conquer |

`tax_incidence` asks who carries the weight of a decision, not who gets the money. A deed that spares the commons, or feeds them at the crown's cost, is above 0, and so is one the lords pay for or lose by. A deed the commons pay for, or that leaves them hungry, is below 0, and so is one that spends the crown's gold on the lords.

An answer in the story and an order or a law that do the same thing lie on the same side of every axis (`tests/kernel/council/test_story_leanings.gd`).

## What moves an opinion

What somebody thinks of the king runs from −100 to 100. Most of what moves it is a decision of his, judged by their ideology.

**A decision has a signature** on the five axes. An order's is its row in `data/realm/action_signatures.csv`, one per order and variant: a law by its value, or for a law with a scale by its direction. An answer to an event carries the same five columns in its own row. Every seated minister is moved by it (`OpinionDrift.apply`):

```
alignment     = Σ(signature × ideology) / (Σ|signature| × 100)     from −1 to 1
opinion_delta = round(alignment × policy_sensitivity / 100
                      × (1 − pragmatism / 100) × opinion_drift_scale)
```

A delta of zero writes nothing. Every other carries its reason: the decision, whether they approve or oppose, and the axis that weighed most. So a pious Chaplain resents a tithe on the church every time, and a pragmatic minister barely notices.

- **Only who has a seat is moved** by a decision. Others are moved by what is done to them or by an event that names them.
- **Nobody resents his own advice.** Whoever proposed the order this month thinks no less of the king for giving it: neither his ideology, nor his traits, nor the trouble the order makes for his office lowers his regard. What pleases him still counts, and the others judge the order as ever.
- **A decree sent again**, at the same value, to the places its couriers missed is no change of law and moves nobody.
- **A march is judged as a choice about war** (`MarchAbroad`). A march inside the realm, at a host that stands on its land, or to win back a town taken from it, moves nobody. One onto another realm's land does, and so does a siege there.
- **Some orders are one decision a month** (`monthly` in `action_signatures.csv`): marches abroad, and sending the houses' men home. Each councillor is moved by the first, and by no other until the month turns.
- **A decree also moves the ministers whose traits lean** toward learning or chivalry, where the law pushes that axis ([GAME_RULES.md](GAME_RULES.md), "Development axes").

**What the king types** moves opinions a little by itself. The model says in which tone he spoke, one of six, and whom he addressed; the kernel gives each of these a fixed small delta, never above `tone_delta_cap` (`ActionSystem.__TONE_DELTAS`). Being polite does not take the place of giving people what they want.

**A promise** he makes in those words is noted: to whom, which order, and by when (without a date, `promise_default_ticks` later). Only an order the game can carry out is noted. The order, given in time to that person or to nobody by name, earns `promise_kept_opinion`; a promise broken costs `promise_broken_opinion`, more than what any decision stands for can. A broken promise also leaves the flag `grudge` on the person, which no rule reads yet.

## Council debates

Two ministers who want opposite things fall out over what the king has just done, and he rules (`CouncilDebates`). The figures are the `debate_*` rows.

**The clash.** After an order, or an answer the king gives in council, two seated ministers clash when

- it moved one's opinion up and the other's down, and for both the axis that weighed most is the same;
- on that axis their ideologies lie at least `debate_distance` apart;
- the decision's own signature on that axis is at least `debate_weight`, so that nobody quarrels over a trifle;
- both have a `temper` of at least `debate_temper`, traits counted.

Of several pairs the one farthest apart argues. **One debate stands at a time**, and when it is over none comes for the `cooldown_ticks` of `COUNCIL_DEBATE_RULE`.

**The ruling.** A letter tells the king who speaks for the decision, who against it and what divides them, and offers his three answers. The decision itself stands whatever he answers: he rules on the quarrel, and where the quarrel is over a decree each of the three says that it stands. There the king has a fourth answer, for the one against: it also takes the decree back (`withdraw` on the ruling). What stood before is decreed again as an answer in council decrees (`decree:`): the order's price, couriers, and neither the law's cooldown nor a short treasury refuses it; the sheet names the price. The council judges the ruling, not this second decree, and the one who asked for it is not charged its dislike. Once the law has been decreed anew, the fourth answer is not offered and nothing is said to stand.

| `side` | Opinion of the king | What they feel for each other |
|---|---|---|
| one of the two | up for that one, down by more for the other | the one overruled bears the other a grudge, the one upheld a smaller one |
| `neither` | a little down for both | a little down for both |

A debate left alone settles itself as `neither` at the first month's turn that finds it a month old or more, with a reason that says the king did not answer. A minister who leaves the council takes the debate with them, at no cost.

**The scene** (`TalkDebate`, on the talk sheet). The one who approves speaks first, then the other answers, and under those words stand the three rulings, each with whom it pleases and whom it does not, without figures. After the ruling the one at the sheet shows it in their face and says a line. The king may leave it for now.

- *When.* A quarrel that something said in a talk has set off comes to the sheet at once, before the council's next matter. Any other waits by the council's seal, both ministers marked, and a click on either opens the scene. The letter may be answered without it.
- *The words without a model* are lines of `templates.csv`, `debate_<axis>_<more|less>_<for|against>`: the axis that divides them, the speaker's own side of it, and what they think of the decision. `debate_upheld`, `debate_overruled` and `debate_unsettled` are the last word.
- *The words with a model* are one call for both voices. A reply that fails, or has not come after `ui_debate_wait_s` (`data/screens/ui/balance.csv`), leaves the template lines. One reply serves a debate for as long as the game runs, and does not count against the month's typed words. Both ministers remember what was said.
- *A typed answer.* While a debate stands the model is told of it and may answer with `COUNCIL_DEBATE_RULE` and its `side`; the kernel checks it like any order.

`tools/balance/council_debates.gd` counts the debates of whole reigns.

## Relationships

What people feel for each other is a directed graph (`RelationshipGraph`, `Tie`): from, to, a kind, a feeling from −100 to 100, the value it returns to, and its log of reasons. It opens as `data/council/relationships.csv`.

- **Shocks.** An answer to an event (`rel:`), a debate, a member bought out of a faction and an arrest move a tie, each with its reason. Two who had no tie are acquainted by it.
- **Healing.** Every month each tie moves by `relationship_drift_per_tick` toward its own value: the founding one, or the feeling it formed with.
- **Where it is seen.** The TIES page of a person's record, and the LEDGER's Court lens. The strongest ties are also in what the model is told of a person.

**Ties that form by themselves** (`CourtTies`). Once a month at most one pair becomes rivals or friends. Both get the tie, one each way, and that feeling is also what it returns to. Only people of the realm at court whom the court has a tie with, and only a pair with no tie yet or merely acquainted: kin stay kin. How far apart two people's views lie is the straight line between their ideologies over the five axes. The figures are the `tie_*` rows.

- **Rivals over a seat**: a minister, and somebody at court without a seat. Both are ambitious, their views lie far apart, the other is not much below the minister in the seat's own skill (`primary_skill` in `council_seats.csv`), and the reign is some months old.
- **Rivals over the king's decisions**: two ministers, as ambitious and as far apart, who in the last year stood on opposite sides clearly more often than on one.
- **Friends**: two ministers whose views and tempers lie close, some months after the first decision that mattered to both, who in the last year stood on one side clearly more often than on opposite ones.

A minister takes a side on a decision when it moves their opinion of the king by `tie_sides_least` or more. A minister who has a rival finds no second one this way, and the same for a friend. Of several pairs, rivals come before friends, then the widest gap between rivals or the narrowest between friends. A letter tells of it and says why. Two members of one faction who dislike each other loosen it.

**The blood feud** (`PunishOrder`) is what the kin of somebody the king locks up or sends away feel for him ("Arrest and exile", below). No month heals it.

## Factions

A faction is some of the court against the king. The Duke's party is founded by the story ([PROLOGUE_ACTS.md](PROLOGUE_ACTS.md) §7.3); the others form by themselves ("Factions that form by themselves", below). Its row is in `data/council/factions.csv`. `FactionSystem` holds who stands in one, `FactionCourse` its month. Nobody stands in two.

**Commitment** is how far a member will go, 0 to 100. Each month it moves by `faction_commit_step` toward their resolve: 50, plus half of (their tie to the leader − their opinion of the king). The leader's own tie counts as 50. So whatever moves an opinion, a reward or a broken promise, works on the faction by itself, slowly; only a blood feud does not yield to it.

- **Who leaves**: a member under `faction_leave_commitment`. One whom an event or the king's gold takes out is not drawn in again. Whoever dies or leaves the court is out of it the same day (`FactionCourse._lose`), and its power is less by their part; its stage moves with the month. Who comes back to the court may be drawn in again. The leader never leaves otherwise, and a faction whose leader dies or leaves the court is over the same day.
- **Who joins**: once a month the one with the highest resolve, if it reaches `faction_join_resolve`, among the king's family, the nobility and the council of the realm who sit at the council or have a tie to the leader. The Duke's party draws in only who is neither loyal nor without ambition (`faction_join_max_loyalty`, `faction_join_min_ambition`).

**Power** is the sum over its members of (intrigue + martial skill + the weight of their title) × commitment, and for each house among them its living men (a point for every `faction_men_per_point`) at the commitment of its most committed member; all of it × cohesion, plus the leverage the state gives it (`data/council/faction_leverage.csv`). Cohesion falls with each member, with each pair who dislike each other and with the spread of their ideologies.

### Its stages

`data/council/faction_escalation.csv` holds the six stages: grumbling, petition, obstruction, conspiracy, open revolt, deposition. Once a month, after the opinions have moved, a faction goes up one stage if it has stood out this one's months (`min_ticks_at_stage`) and has the next one's power (`min_faction_power`), and down one if it has less than its own. It never goes past its `stage_cap`. A stage takes from the crown's administrative capacity.

**What it brings before the council** is `data/council/faction_beats.csv`: a story branch for a stage, and the months in which it may come.

- A faction does not go past a stage before the king has heard that stage's scene. The petition always states its demand.
- A **secret** one, as the conspiracy's is, it does not wait for. Its branch is asked each month while the faction stands at that very stage, and the scene comes when a rule of the branch finds somebody who has found it out. Until then the king has no letter about the stage either.
- One **without a stage** is asked each month within its months, at whatever stage, until a rule of its branch opens a scene. One marked `ending` closes the faction's story without a war, and is not asked while the faction keeps a secret that nobody has found out.
- A faction brings nothing while the council has yet to answer what it brought before.

**What the king is told.** He has a letter when a faction comes to a stage he can see: which stage, the members known to him, and what comes next and from when. Grumbling and conspiracy are seen only with a Spymaster in the seat (`visible_without_spymaster`), every other stage by anybody.

**The story can force the rising** of the Duke's party in certain months (`forced_*` in `factions.csv`), strong enough or not, once it has obstructed for long enough.

### Obstruction

It is done by houses, never by chance: an order that fails has an author, a place and a remedy. While a faction stands at a stage that asks it of them (`dues_withheld_permille`, `summons` and `lays_decrees_aside` in `faction_escalation.csv`), each house with an open member in it, but the crown's own,

- holds back a part of its dues, or more where its regard of the crown is worse than that ([ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §4.3);
- lays the king's decrees aside: a courier who reaches a province it controls puts nothing in force there, the news and the laws screen say so, and the decree may be sent again once the house has come round; the order to lay such a province waste it lays aside too;
- answers a summons worse ([ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §5).

The faction's `enforced_by` stops the first two while it holds: for the Duke's, the crown's officers sent out in C0-24.

### What the king sees of it

**The council speaks of it** from the petition on (`concern_faction_stage`): the Chancellor, or the Spymaster where there is no Chancellor or the Chancellor stands in it. Whoever stands in it keeps silent, seen in it or not. The minister proposes the cheapest order against it that the crown can give: the member who costs least to buy away, else half of what it asks, else all of it.

**The Marshal warns of an empty capital** (`CapitalGuard`): the king was told that a faction which can rise in arms stands at obstruction or past it, and nobody who can fight is in the capital. No order goes with it.

- It is said once. A king who did not hear the Marshal that month hears it the next. It is said again only when the king was told that the faction had fallen back below obstruction, and it has come up to it once more.
- A capital that the enemy holds or besieges is not spoken of so. Its siege has a letter of its own ([GAME_RULES.md](GAME_RULES.md), "The capital besieged").

**Its page** (`FactionCards`) stands in the LEFT column, reached from the letter about it, from the page of a member's house and from a member's own. It says what the king knows and nothing else:

- the stage he was last told of, what comes after it and from when, and what the faction asks for, once he has heard it;
- its strength, not as a figure but as what it is enough for: to go further, to stand where it is, or neither for long. It is counted without the members he does not see;
- what his own answers gave it or took from it;
- each member he sees, the leader first and then those who bring most: how far they will go, in words, whether that is rising or cooling, and the two feelings that move it, for the king and for the leader;
- the newest lines of its log, each with its reason: who joined and left, what an answer of the king's moved a member by, each stage, the end. A hidden member's line is left out, and so is a stage whose secret nobody has found out;
- his two orders against it.

### The king's two orders

Once the king has heard what a faction wants (`bargain_after` in `factions.csv`), he may deal with it by two orders (`FactionOrders`), until it is over or takes up arms. After its war it hears no offer either, while it still stands at open revolt. A refusal says what would change it. Refusing a petition needs no order; the petition itself asks for that answer.

- **`FACTION_NEGOTIATE`** gives it what it demands: the first row of `data/council/faction_demands.csv` that is not met. A demand is a law, and the concession is its decree, which costs, rides and is judged by the council like any other. *All* of it cools every member and warms all but the leader. *Half*, where the law is a number and there is a half of the way, cools a member under `faction_moderate_commitment` and hardens the others. The crown's legitimacy pays, more for all than for half (`faction_concede_*`).
- **`FACTION_SPLIT`** buys one member away: one the king can see, not the leader, and under `faction_moderate_commitment`. A reward, a word in private or a concession brings a more determined one within reach. The price grows with what they bring the faction as far as they will go, their house's men included if they are the last of the house in it (`faction_split_*`), and goes to their house's purse. They are out for good and think better of the king; the leader thinks worse of the king and of them.

The letter about the faction offers both as they stand on the day it is read, and the page of a house whose people are in it offers the purchase. A hidden member never shows in either: naming one is refused in the words used for somebody who is no member. The Spymaster can find them out ("The Spymaster's inquiry", below).

### Factions that form by themselves

`Grievances`, `FactionFounding`. The figures are the `grievance_*` and `faction_found_*` rows.

**A grievance** is what the king's own decisions have cost him with a minister on one axis: the losses of the last `grievance_months` on it, less what pleased them there. It counts once it is as heavy as the faction's row asks (`least`), held by somebody whose opinion of the king is not above `grievance_max_opinion`, and leaning the row's way on that axis. Somebody without a seat is moved by no decision: they share a grievance if their views lie that way by `grievance_lean` and they think no better of the king.

| Faction | Its grievance | What it asks for |
|---|---|---|
| the peace party (`war_weary`) | too much war | a charter for the guilds |
| the party of the crown's rights (`crown_rights`) | the crown gives its rights away | harsher justice |
| the party of the old liberties (`old_liberties`) | the crown takes too much | milder justice |
| the toll party (`lords_burden`) | the lords pay for everything | a lower tariff |

**It forms** at the month's end, once two share a grievance and stand in no faction.

- One of them has to be a minister of little loyalty and some ambition (`faction_found_max_loyalty`, `faction_found_min_ambition`): they found it and lead it, the one who will go farthest where several could.
- Whoever stands with them needs neither. Somebody without a seat needs a tie to the founder. Nobody signs from a cell or as the enemy's prisoner.
- A founder of the king's blood (`kin_of_king`), or a ruthless one (`amb_ruthless`), does it alone.
- One whose demand is met already does not form.

**From then on** it is a faction like the Duke's, but never goes past obstruction: it grumbles, brings its petition (EV-37 to EV-40, presented by its leader) and holds back dues once it obstructs. The king's two orders work on it.

**Beside the Duke's party**: none forms before `faction_found_from_tick`. One stands at a time, and each forms once in a reign. The Duke's party settles its month first, whoever joins it has left the other, and whom it may yet draw in founds and signs nothing. A petition that waits holds up none of the Duke's scenes.

**It is over** when it has what it asked for, when its leader thinks well of the king again (`faction_found_peace_opinion`), when nobody stands with its leader any more, and like every faction when the leader is gone. A petition that still waits is then taken back (`EventSystem.withdraw_settled`).

## Open revolt

A faction takes up arms when it has the power for the stage, or when the story waits no longer, and never a second time (`Revolts`, `RealmData.revolt`). Its scenes are C0-34 and C0-35 ([PROLOGUE_ACTS.md](PROLOGUE_ACTS.md) §5.1). The figures are the `revolt_*` rows.

### Who rises, and with what

- **The houses.** On one day, each house that controls land in the realm and has an open member in the faction. A hidden member at `faction_moderate_commitment` or more comes into the open that day; any other stays hidden, and out of it. The crown's own house is never one, so the Duke brings no land, and a faction without a landed house cannot rise. The house of the most committed member comes first, and the chief town of its first province is the rebels' seat.
- **The land.** The provinces those houses control pass to the rebel realm, each with its reason. Dues, summonses, taxes and laws stop there by themselves. A town that an invader holds stays the invader's.
- **The men.** A share of each house's regiments, each one whole. The share grows with commitment and with the people's discontent. *Obey command*, *No private feuds* and hanging deserters make it smaller, and forgiving them larger. Those at home go before those that serve the king, and the nearest to the seat first. A regiment in battle or in a siege stays, and so does what is the crown's for good.
- **Who stays** is the crown's as long as the war lasts, and its house's again when the house is the realm's again.
- **Commands** (`data/council/revolt_commands.csv`). A person may take regiments of other houses along. A Nora who was given the west takes those raised in the western command, as far as she herself will go; a Nora who was not takes the regiment she last led. The land stays the king's.
- **The people.** Open members leave the court and their seats. Kin go with them (`data/council/revolt_kin.csv`): the Duke's son, unless the king holds him or has won him. A member who leads a regiment that went keeps the command. An officer of the story who is no rebel goes home from it; the others go with their men.
- **The parting.** A loyal regiment that camps beside rebels that morning marches out for the nearest town of the crown's, and meets no battle for `revolt_parting_days`. One on the march, in a battle or in a siege stays at what it does. The letter of the rising names them all.

### Their host

It makes war by the enemy's rules ([GAME_RULES.md](GAME_RULES.md), "The enemy"), with a doctrine of its own (`rebel` in `data/battle/ai_doctrines.csv`): it wants towns, never plunder, looks for what is weakly held, leaves a garrison in a town it took and turns to the next. Its own land feeds it. It hears no envoys.

- It gathers at the seat first (`muster_days`), then sets out. The letter of that day says which way it marches if the crown's men have it in sight, and that nobody can say if they do not; it never names the town the host has chosen.
- **It does not go away**: hungry, beaten or with nothing worth taking in reach, it comes home, takes heart there and sets out again.
- **While the king holds somebody who would go with one of them** (`RevoltHostage`; the Duke's son), the host stays in its camp for `revolt_hostage_days` from the rising instead. Let go in that time, he goes to his father and the host sets out at once. The king can let him go from his page. If the party is over without a war, he is let go at the month's end, and a letter says why.

### How it ends

The end is asked every day. **While the war lasts** commitment moves as before, but the faction's stage stands still, nobody new is drawn in, and the king's two orders against it are refused. A house whose last open member leaves goes home the same day with its land and what is left of its men, and its people are at court again.

The crown has won when the last house has gone home or nobody leads the faction. Besides, the first line of `data/council/revolt_ends.csv` that holds decides:

- **Lost**: the rebels hold the capital; they have held many towns of the crown's for a month; or the realm waits no longer.
- **Won**: they have no column left that can fight; their host was beaten in the field since it last set out and the crown holds the town they muster at; the crown has held that town for some weeks; or it has held the chief town of every province that rose for some days.

A town the invader holds counts for neither side. A war may also end by an answer of the king's, on terms or by his signature.

**Time works against the king** (`RevoltClock`). He has `revolt_patience_days` from the rising, and as many again from each success: a chief town of theirs taken, as long as he holds it, or a province come home. Two letters warn him as the days run low.

**A lost field works against them.** Each time their host is beaten, by a field or in a town of its own, every open lord in arms loses commitment (`revolt_defeat_commitment`), and one who falls too low goes home at the month's end with land and men. A storm of theirs that a town throws back costs them only the men.

**What it leaves.** A letter says how it ended and why; it stops the clock and opens by itself, once the talk is put away if an answer of the king's ended it.

- Won or on terms: the land is the crown's again at once, each side leaves the towns it took, and each regiment comes home once it is out of battle. The prisoners each side holds of the other go free.
- Lost: nothing moves back. The scene of the deposition comes the same day, and the faction keeps its stage until that scene's answer sets it to deposition, which ends the reign.

### What the king is told of the war

- `RevoltReport`: the letter of the rising and the faction's page name the houses in arms, their land and the towns they took, their men by what was last seen of each regiment, what wins the war, what loses it and the day the realm waits until. The page says this in place of what comes next, what the faction asks and how strong it is. The CHRONICLE names that day too.
- The Marshal and the Spymaster speak of it before anything else: the Marshal of what presses most (the capital besieged, their host beaten and the seat to take, where they were last seen, or that nobody has seen them), the Spymaster of the time that is left.
- The towns that rose were his the day before, so he knows them as he did, and needs no report to send his men there.

## Arrest and exile

`CHARACTER_PUNISH` names a person and a mode (`PunishOrder`). Without a mode it is a reprimand, which costs the person's goodwill (`punish_opinion`). `imprison` puts them in the crown's cells, and `exile` sends them out of the realm for good. No trial is needed.

Either way they leave the court and their seat, their command and their regiment, and every faction they stood in; a faction whose leader goes is over. The figures are the `imprison_*`, `exile_*`, `free_*` and `feud_*` rows.

**Who cannot be taken**

- the king; one who is in a cell already; one who is not at his court or not of his realm; the enemy's prisoner; an officer whose regiment is in a fight;
- a minister whose seat nobody else can be asked to take (`candidates.csv`);
- whoever the chapter's scenes still need (`data/council/story_people.csv`: from which month, and on what, the story is done with each; [PROLOGUE_ACTS.md](PROLOGUE_ACTS.md) §7.4). Some of these the king can take all the same once their row's `taken_when` holds, if he has been told of a faction that they stand in; from there on the scenes name the office and not the person.

No refusal says what the king does not know.

**What it costs**

- **Legitimacy**, more for exile than for a cell, and much less for either where the king can prove what he punishes: an audit caught the person skimming, he has been told of a conspiracy and knows them to stand in it, or the story gave him the proof (`data/council/crown_proofs.csv`).
- **Their kin never forgive it.** Kin are those at court who are tied to them by blood or marriage, and those of their house who sit at the council or have a part in the story, but not one who has no love for them. Each thinks the worse of the king (`feud_opinion`), and their tie to him becomes a blood feud (`feud_tie`, or lower if it stood lower). The tie returns to that whatever is done for them later, and in a faction's reckoning they think no better of the king than their feud. The rest of the house answers through its regard for the crown.

**Who is held** is one mark on the person (`Character.HELD`), which the story writes too (`hold`, `free`). Held and gone from the court is a cell. Held without that is at court under the king's eye, as Aymer is by C0-33 ②; such a one can still be put in a cell.

**`CHARACTER_FREE`** lets go whomever the crown holds, the story's prisoners as well, unless they sit in a cell and a scene of the chapter still counts on finding them there. They are at court again without a seat or a command, and think better of the king. Legitimacy pays a little, and their kin's feud stands.

**Where.** The person's own page offers the cell and exile, with what each costs and how many of their kin will never forgive it, or why they are refused; it takes a second press. One the king holds has the way out there instead, and is named under "In Your Cells" on their house's page and on the realm's own page, which names everybody in his cells. Any of it may be typed.

## The Spymaster's inquiry

`CHARACTER_INVESTIGATE` sets the Spymaster on one person of the king's realm who is at court (`Inquiries`). He looks into one person at a time, and cannot be sent again for the order's `cooldown_ticks`. It is offered on the person's own page, with its price and the day of the letter or why it is refused, and may be typed for anybody. With the seat empty it is refused, and so are the king and the Spymaster himself; no refusal says what an inquiry would find.

After `inquiry_days` the letter comes. Two rolls are made on that day and not before, so a save holds only whom it is about and when it is due. The figures are the `inquiry_*` rows.

- **How sure it is**: a roll, better for a Spymaster of more intrigue and more loyalty than middling, worse for less. It is held to a spy's lines (`spy_credible_threshold` and `spy_text_threshold` in `data/intel/balance.csv`): highly credible, a rumour, or nothing at all, whether or not there was something to find.
- **What it says**: what the person thinks of the king (the figure only where it is sure), each faction they stand in, whether they would stand by the crown when it came to a choice, and the order to buy them out where that can be done. A letter that is sure adds what counted most with the person.
- **A hidden member** it finds is seen from then on, and the faction's log says who found them. A faction the king had not been told of is told of with its member.
- **A Spymaster who stands in the same faction** writes that he found nothing, in the words and the column he would use if it were true. The rest of the letter is honest.
- **The person may hear of it**, less likely with a skilled Spymaster: their opinion falls, and he owns up to it in the letter.

The letter is written by whoever holds the seat on that day. If nobody does, if the person has left the court, or if the person now has the seat, it says so and the inquiry is over.

## Not built yet

None of these has an issue of its own; assassination, aging and succession come after the MVP ([PRD.md](PRD.md)).

- **The council's third phase**, from the fifth year: ministers speak only when a line is crossed, when they disagree or when they are asked.
- **Execution**, and a feud that children inherit at half its strength.
- **Assassination.** It can come only from a conspiracy, never from a random event. It is always foretold, by the Spymaster or by signs at court, and the king has counters (`GUARD_ADJUST`, which is refused today). A first success wounds rather than kills, and a death leads to an heir where there is one.
- **Ministers who age and die.** A child enters the pool with some of the parent's traits (`inherit_chance`), half their ties, and their feuds.
- **A `mentor` tie and a `debt` tie.**
