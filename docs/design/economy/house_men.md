# The houses' men

This page holds whose a regiment is, when it takes the king's orders and who pays it; read it for the summons, the free days, soldiers' pay and soldiers for hire. Rows named here without a file are in `data/realm/balance.csv`.

## Whose a regiment is

A regiment belongs to the house that controls the province it was raised in ([manors.md](manors.md), "Who controls a province"). Soldiers follow land: a king who comes to control a province has its regiments. Most of the realm's men are the houses'.

- **Always the king's**, wherever they were raised: the militia, the fleets, the royal household, the royal train, every regiment the crown recruited, and a hired company.
- **The crown recruits** in its own provinces, and in another house's only while that house's regard is at least `recruit_house_min_regard`.
- **A regiment changes house at the month's end**, when control of its province has changed, between the crown and a house or between two houses. It never passes to a foreign holder: when an enemy takes the manors, the regiment keeps the house it had.
- **Its free days go with it.** A province that passes to the crown and back within a year gives its men no new ones.
- **Its service** goes with it to another house, and ends when it becomes the crown's: the king's own men serve nobody and are his to pay from the first day.
- **The king loses no column at the front.** A crown's regiment that passes to a house while it marches, fights or stands outside that house's provinces serves the house's summons from that day, with the free days it has left, and stays under his orders.

## At home

A house's regiment that is not summoned stands in its house's provinces and holds its towns' seats. The king sees it and can give it **no order**, not even to cancel one; the refusal says whose it is and offers the summons. He may ride with it: the king follows, the regiment takes no order.

It eats its house's own goods first, free to the crown, but only in a town of its house's provinces. When that town has none, or in anybody else's town, it is fed as every regiment is ([GAME_RULES.md](../GAME_RULES.md), "Supply, hunger and conduct"). Once summoned it is fed like the king's own.

## Defending their own land

A house's men defend its land without being asked.

- A garrison that holds its home town stays there, and a regiment fights whoever attacks it.
- When the realm sees enemies in the house's provinces and the odds are good enough (`house_engage_odds_permille`), its free regiments inside those provinces march together on the nearest. They weigh themselves against every enemy seen there, by the same comparison the enemy uses. What the enemy is doing makes no difference; one already turning for home is let go.
- **Summoned men go on doing this** until the king's first order reaches them: one on their place, on how they fight, or an area task. An order on their food does not end it. It ends for that regiment and no other, which from then on stands where he leaves it. Summoned again another year, they begin so again.
- A regiment outside its house's provinces does not join in. It marches home first.

## The way home

A house's regiment goes home by itself, to its camp town or the capital town of the province it was raised in. An enemy it meets may fight it, and after the battle it goes on.

- **When an enemy stops it without a fight** it is cut off. The king has a letter that day: which regiments of the house, where they stand and who is in their way. From then on it goes round the enemies it meets, though they can still attack it.
- **Only an enemy standing at its home town keeps it out.** It then goes to the nearest town the realm holds that is not besieged and waits there, or where it stands when there is none, and sets out again when he is gone.
- The king may summon it meanwhile. It goes on home until an order of his reaches it.

## The summons

The king names the regiments he wants, or by default all of the house's that hold no town's seat (`HOUSE_SUMMON`). It rides by an ordinary courier. The house answers the day he arrives, by a sum and no dice, and its letter is filed that day.

A summons is refused before it rides when it would ask for nobody, when one to the same house is still riding, or within `summons_cooldown_days` of the last answer, unless an enemy stands on the realm's land.

```
score = the house's regard
      + summons_enemy_realm    if an enemy is on the realm's land
      + summons_enemy_house    and again if he is on the house's own
      + summons_owed           if the crown owes any regiment pay (below 0)
      + what its faction asks  if a member stands openly in one (below 0)
```

What a faction asks is the `summons` column of `data/council/faction_escalation.csv` ([COUNCIL_SYSTEM.md](../COUNCIL_SYSTEM.md), "Factions").

The score gives the answer by `data/realm/summons_answers.csv`, from best to worst: all of them now; all of them, some days late; half of them, and money for the rest; money for all; a refusal. A house that controls no province refuses.

- **Half** is whole regiments, in the order the army lists them, rounded up.
- **A house sends only what its purse can keep** for their free days in the field. It leaves out the last until the purse is enough, and sends at least one if its answer is men.
- **The letter** states the answer, every part of the score, and how many points the next better answer lacks.
- **The letter on a coming raid** offers to summon the house whose march lies nearest the gathering host.

### Shield money

A house that answers with half or with money pays for each regiment it does not send: `summons_shield_permille` of that regiment's field pay for its free days left, as far as its purse goes once the men it sends are provided for.

### The king's counter-offer

The king may answer once a reply that fell short of "all of them, now", within `summons_counter_days` (`HOUSE_COUNTER`). The house then answers again at once by the same sum, for the regiments it has not sent, and that answer stands.

| Offer | What it adds to the house's memory |
|---|---|
| gold from the treasury | a point for each hundredth of the house's yearly tax, up to `summons_counter_gold_max` |
| a manor of the crown's, not pledged for a loan, at its value | the same, up to `summons_counter_manor_max` |
| its unpaid dues struck out | what forgiving them is worth ([houses_and_purses.md](houses_and_purses.md), "Regard") |

- The letter offers each as a button, and says what the house would then answer: the least gold that reaches the next better answer, the least valuable manor outside a town that does, and forgiveness.
- Men sent but not yet come arrive no later than the new answer says.
- The shield money is settled to the new answer: the house pays the more it owes, or the treasury returns what is no longer owed, as far as it holds.

## Service and the free days

From the day it comes, a summoned regiment takes the king's orders like his own, from where it stands.

- **It serves `house_free_days` a year free**: its house pays it, and after that the crown does. Each regiment has its own count, which runs from the day it comes to the day it is sent home. A late arrival, the march home and captivity spend none.
- **Each spring** gives new free days to every regiment that is not serving. One still in service has them when it is home.
- **The marshal writes once** when a house's men who came together have `house_free_days_warn` days left.
- **The king may send them home** at any time, all or some (`HOUSE_SEND_HOME`). They march home by themselves. The first time in a summons that he sends home men who had come and had free days left, the house is grateful. Men sent home before they come simply stay.
- **Nobody leaves a fight**: a regiment in a battle or a besieged town goes when that is over.

## Pay

One rate holds for every man, whoever pays him: `wage_per_1000_per_month` in `data/army/noble_quality.csv`, for commoners and for nobles, who cost several times as much. That is the **field rate**. The **home rate** is `army_pay_home_permille` of it.

| The regiment | Who pays, and at what rate |
|---|---|
| the king's own, in a province the crown controls | the crown, home |
| the king's own anywhere else; a fleet at sea | the crown, field |
| a house's, not in service, in its house's provinces | the house, home |
| a house's, not in service, anywhere else | the house, field |
| a house's, in service, with free days left | the house, field |
| a house's, in service, past its free days | the crown, field |

Days are counted for each regiment, by rate and by who pays. The month's end pays the men it has then, for those days. Each payer's sum is rounded once. A captured regiment is paid nothing. What the crown cannot pay is owed ([empty_treasury.md](empty_treasury.md)); what a house cannot pay is not.

## Soldiers for hire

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
