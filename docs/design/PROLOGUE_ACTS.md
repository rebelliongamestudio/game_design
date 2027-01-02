# The prologue in three acts

This document holds the story of the game's one chapter as it plays: the three arcs, the calendar, what each beat is for and what decides it, and the rules by which the story reads and moves the realm. Open it before you write or change a beat.

| Section | Open it for |
|---|---|
| §1 The rules of the story | what holds for every beat |
| §1a The three arcs | what each arc is about, how it moves, how it ends |
| §2 Structure and calendar | the acts, the fixed months, which beat comes first in a month |
| §3 Act I | how the act closes, the hungry year, the foray, the variants, the knife, the first month |
| §4 Act II | the beats of months 13 to 24, the second wave (§4.1) |
| §5 Act III | the beats of months 25 to 36 (§5.1), the deadline (§5.2), a lost town (§5.3) |
| §6 The cast | where each person has a part; Nora's background (§6a), the three twists (§6b), the laws the beats teach (§6c) |
| §7 What the story needs from the systems | the events' own operations and conditions (§7.1), the CHRONICLE and the cards (§7.2), factions and the revolt (§7.3), the invasion (§7.4), texts and pictures (§7.5) |
| §9 Testing | what has to hold, and the suites that hold it |

Elsewhere:

- **What a scene says**, its answers, and every flag it leaves: `game_story/chapter_0/chapter_0_events.md` and `war_events.md`. The game shows the scenes from there.
- **What an answer does and costs**: `data/story/chapter_event_choices.csv`. Which text of a beat plays: `data/story/chapter_branches.csv`.
- **Act I in detail**, its four figures and its endings: [CHAPTER_0.md](CHAPTER_0.md). **The years before the reign**: [REALM_HISTORY.md](REALM_HISTORY.md).

A name in `code type` with no file beside it is a flag of the story, or a row of `data/story/balance.csv`. The months and lines named here are the data's; where a number is changed there, it is changed here.

## 1. The rules of the story

- **One chapter, three years, three acts.** Act I is the Louthton story and the tutorial. Its four endings close the act, not the chapter, and decide where Act II starts.
- **Climaxes are staggered.** The invasion is the trial of Act II, the hungry crowd a pressure through Years 2 and 3, Tomas the climax of Year 3. No two land in the same month.
- **The war is the simulation's; the story reads it.** No beat decides a battle, a siege or a raid. A war beat is written for what happened.
- **A beat never contradicts an earlier choice.** Where a choice changes what a scene can say, the scene has a variant and a branch rule (§3.6).
- **Every word is authored**, never model-written, and never names a kingdom (`CLAUDE.md`, invariant 5).
- **Forks sit on choices**, never on hidden dice. An arc is telegraphed before it turns dangerous, and no single event cripples a campaign.

## 1a. The three arcs

Each arc opens, escalates through beats and state, and ends in one of its outcomes. Any mix of outcomes closes the chapter.

| Arc | Opens | Escalates through | Ends |
|---|---|---|---|
| **1 · The Half-Brother**: Duke Tomas covets the throne | the coronation narration; his faction, founded at C0-20 (§3.3) | the faction's stages, from grumbling to revolt; C0-23, C0-24, C0-27, C0-32 | **reconciled** (C0-36), **marginalized** (C0-37, terms in the revolt, or the deadline with a party that never went past a petition), **crushed** (the conspiracy punished in C0-32, or the revolt won), **conceded** (he was given half of the crown), **unsettled** (the deadline finds them against each other); or the king **deposed**, which is the lost game (C0-35) |
| **2 · The Hungry Crowd**: the food crisis and Cassian's crowds | the hungry year (§3.4) | grain and contentment, C0-25, C0-26, the grain, church and justice laws (§6c) | **fed**, **co-opted** or **suppressed**; C0-38 tells which |
| **3 · Spears in the West**: {raider_realm}'s invasion | the foray (§3.5) and the muster (C0-21) | the king's readiness on the map; the second wave (§4.1), C0-28 | C0-29: **the border lost**, **the border burned**, **the spears turned**, **they never came on** |

**How an arc ends** (`ChapterArcs`). Every ending is a row of `data/story/chapter_arcs.csv`: a condition, the month it may come from, the months in a row it has to hold, and the reason in words.

- Once a month an open arc takes the first of its rows that holds, and keeps that outcome for good. An answer that ends an arc ends it as it is given.
- No arc ends before month 13, and the hungry crowd's not before month 25.
- An ended arc may bring a scene of its own, once (`data/story/arc_beats.csv`): the hungry crowd's brings C0-38, and the last of the three brings the chapter's close (C0-40).

**What the hungry crowd's endings ask**

- **Fed** is asked first: the lines of the bond for stores and contentment ([CHAPTER_0.md](CHAPTER_0.md) §6), held for six months, so the player meets one measure through the whole chapter.
- **Co-opted**: in the second hungry summer the crown let Cassian's people feed themselves (`gap_shared`), and they have a place in its order: the guild's charter, the Church's bread, or the king's answer to him in public. The charter counts only while no sermon was stopped, no grievance is left and Cassian is not in the cells.
- **Suppressed**: the stores were shut (`gap_shut`) or the sermons stopped.
- The last two also ask that unrest stays under a line for some months.

**Two of arc 1's endings are nobody's victory.** A king who gave away half of the crown has neither made peace nor beaten his brother, and one whose brother still stands against him at the deadline has settled nothing. Neither can be told as one of the others, so each is its own.

**How far an arc has come** is a row of `data/story/arc_stages.csv`: the last that holds. An arc without a stage has not opened.

- The hungry crowd's and the spears' stages come with a scene the king has answered.
- The half-brother's is the stage of his faction **the king was last told of**, so it can go back, and a conspiracy nobody has found out is not in the record.
- What moved an arc is kept beside its stage: the answers and orders that `data/story/arc_moves.csv` names, those from before it opened with them, and each change of stage that no answer brought, with its reason.

**Left for the next chapter**: {neighbor_realm} and {empire_realm}, the Emperor's fate and the succession are seeded and left loaded (C0-39 is the hook). So is the Chancellor's graft where he keeps his seat.

## 2. Structure and calendar

A tick is a month. The chapter is 36 months; a war with the Duke still being fought then is waited for, to month 40 at the latest (§5.2).

| Act | Months | Fixed | By the state |
|---|---|---|---|
| **I · The Bond of the Louthton** | 1–12 | the Louthton chain, month by month ([CHAPTER_0.md](CHAPTER_0.md) §4); m4 the foray crosses; m11 the last reckoning, m12 one of four endings | the foray's beat, a lost town |
| **II · The Rising Wind** | 13–24 | m13 the New Year's Council; the end of m20, the main hosts cross; m24 Malvern dies | the faction's petition and obstruction; the sermons; the war beats |
| **III · The Reckoning** | 25–36 | m25 the funeral; m31 the northern letter; m36 the deadline | the conspiracy and the revolt, or their undoing; the valley's answer; the close |

- **The chapter closes** when all three arcs have ended (C0-40), and the reign plays on. A king who has lost the crown has no close: the chapter ends with his deposition (C0-35).
- **The crown can be lost only in Act III**: the faction reaches conspiracy no earlier than month 25.
- **One beat of the chain a month.** A due beat of the war (`war_*`), of a faction or of an ended arc opens in the same council, after the chain's is answered. A war beat never waits for an empty month: news of a fallen town that comes after the ending is worse than two scenes in one month.
- **Empty months** belong to the random pool and to the player's own work on the map: a month with a beat of the chapter rolls no ambient event, but counts toward the next one (`event_pity_ticks`), so an act is not silent for long. Act I leaves few of them, Acts II and III about half.

## 3. Act I

Act I as it is told is [CHAPTER_0.md](CHAPTER_0.md). This section holds what it hands to the later acts, and the rules behind it.

### 3.1 The endings close the act

Each ending (C0-13 to C0-16) hands over to C0-20 in month 13, in the text that ending earned (`c0_br_newyear`). Between them the Act I card is shown, with a line of its own for each ending (§7.2).

### 3.2 Who leaves the court leaves it in the kernel

A scene that sends somebody away takes them from the court (`leave_court`; `game_story/RANDOM_EVENTS.md`, "Event anatomy"), and every later scene finds them gone.

- **The Chancellor** goes wherever the book is known: before the morning it is put on the table (C0-12 ①), or when the harvest is counted (C0-12P). His seat is vacant until Act II, when the player can fill it ([COUNCIL_SYSTEM.md](COUNCIL_SYSTEM.md), "Filling a seat").
- **Ysolde** leaves for the north in the week the match is sealed (C0-09). C0-20 finds her place empty, and C0-31 brings her home. `c0_ysolde_betrayed` records that she had told the king about her dowry first.
- **Tomas**, after C0-14, gives up the wardenship and retires to his estates: off the office, not off the board. He stays at court and leads his faction.

### 3.3 Tomas's faction is founded in month 13, by the act's close

In Act I Tomas moves only through authored beats. Every answer to C0-20 founds his faction, as the ending asks. The scene shows what his friends do and names no faction.

| Act close | It begins at | With | Commitment |
|---|---|---|---:|
| **C0-16 The Empty Winter** (`coup_pending`) | **petition** | the three riders: Ashvale (Corina), Harrow (Edgar), Weighhouse, which is the Queen, hidden from the player until C0-27 or until his Spymaster finds her | 75 |
| **C0-13 A Just Beginning** (`aymer_resentful`) | grumbling | Tomas alone; the grievance is deep, and Aymer's grudge waits for Act III | 70 |
| **C0-15 The Iron Crown** (`brotherhood_underground`) | grumbling | Tomas alone; the act's weight falls on the hungry crowd | 60 |
| **C0-14 The Compromising King** (`tomas_retired`) | grumbling | Tomas alone; low power, slow | 45 |

Edgar and Corina's feud keeps the cohesion low, which is the player's lever for `FACTION_SPLIT`. What the king did with the Louthton's keys, and Tomas living retired, add to the faction's power or take from it (`data/council/faction_leverage.csv`): grain is leverage.

### 3.4 The hungry year

The opening says the realm is short of food, and the state says so too, or the arc built on it could not work. The shortage is in the **yield**: lowering the opening stores alone does nothing, since two months of income refill them.

- **The lean year.** The reign begins under the hazard `Dearth` (`data/army/hazard_kinds.csv`, `Hazards.open_reign`), whether or not the council is heard. Until the harvest of month 9 the realm's manors of grain, cattle and sheep give a fraction of their chief good, or half where a granary stands ([MANOR_SYSTEM.md](MANOR_SYSTEM.md) §7), and each month costs unrest and contentment. The province card shows it with its months left.
- **The granary opens short**: the crown's civil stores start at `start_crown_civil_months` (`data/realm/balance.csv`). The lord's own keep `start_civil_months`.
- **The king's own land.** C0-06M shows a king who has begun no mill or granary (§3.8) that none of his seven grain manors has one, and takes him there or has one built. At C0-11 each that stands adds `harvest_work_grain` to the harvest, up to `harvest_works_cap`, as a ledger line of its own.
- **What the works may not do**: the cap stays under what relieving the valley is worth, so running the land well makes up for a part of a shut granary and never all of it.
- **The bond's lines** are [CHAPTER_0.md](CHAPTER_0.md) §6, those of the king who burned the mills with them. They are read as month 11 opens (`bond_month`), whether or not the council has been answered by then.

**The balance is right** when all of this holds, with no order given on the map:

- At C0-07 the valley's six thousand (300 carts) is at least a third of the civil stores.
- A king who refuses every relief sees unrest before the harvest from the hunger itself, not only from his choices' own lines.
- Each of the four figures is the one that fails on some path.
- The dearest answers miss the purse unless the player also earned something on the map. The most aggressive miss the peace or the people.
- A king who fed the valley and did nothing else misses the stores by less than one mill's worth. One who shut them misses by more than all the mills are worth.
- Letting the council wait keeps no bond that the same answers in time would have broken.
- All four endings are reached, *The Empty Winter* by at least a quarter of the ways to play.

`tests/simulation/test_hungry_year.gd` holds the statements to five ways to play; `tools/balance/chapter0_balance.gd` plays and prints the wider sweep that the bond's lines were set from.

### 3.5 The first wave: the foray

In the first summer riders cross the border for plunder. The player learns sight, couriers, marching and one small battle, with a manor at stake and not a town. How a host chooses, fights and goes home is in [GAME_RULES.md](GAME_RULES.md), "The two waves"; the story asks this of the foray:

- **When.** It crosses on day 105, in month 4, between The Ledger and The Duke's Offer (`raid_hosts.csv` of the map pack), with a border rumour a week before. It is gone before C0-07.
- **Who.** The raider host's horse only.
- **What it may attack**: manors, never a town. That is a rule of its doctrine (`target_kinds`, `data/battle/ai_doctrines.csv`) and not a hope about its strength: left free, the horse alone takes a town with no garrison.
- **Who meets it**: the houses, since the king's own men stand at the capital and cannot be there in time. Left alone, the house of the threatened march defends its land unsummoned, and often turns the foray back; otherwise the riders slip past it and go home, seldom with much. Summoned and led at them, its men nearly always turn them back. The rumour's letter carries that summons ([ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §5.3).

**W-02, Riders in the West**, comes in the first council after the foray has left the crown's land, in one of three texts (`war_br_foray`): turned back, gone home loaded, or gone home with little. The Marshal and the Steward disagree about what the border is owed: pay the plundered manors, spend it on patrols, or let the lords of the march bear it.

**Where the foray was turned back**, the king sees **new foreign silver with no mint's mark** in a saddlebag (`foray_silver_seen`): the first plant for twist 1.

**W-01, A Town Lost**, is the beat for a fallen town, in either wave. The second town has a text of its own (W-01B), or its letters alone while there is no Marshal to answer for it. Any after it has its letters alone.

### 3.6 Scenes that contradict an earlier choice

Each has a variant with its own id, chosen by a branch. A variant shares its original's picture.

| Scene | Its variant | When | What is different |
|---|---|---|---|
| **C0-06** The Duke's Offer | **C0-06P** | the book was read to the council (`c0_ledger_public`) | The Duke makes the same offer to a room that has heard the figures. The choices are the same; leaving him the keys now costs legitimacy |
| **C0-12** The Last Reckoning | **C0-12P** | the book is known: read to the council, or sent out in copies (`c0_ledger_shown` by C0-10) | Only the judgment is left: break Tomas before the council, let him resign with his lands, or say nothing. No hush money, for there is nothing to hush. The Chancellor loses his seat whatever the king decides |
| **C0-13** A Just Beginning | **C0-13K** | the crown took the keys (`c0_warden_crown`) | He has no office to give back; he gives up his chair |
| **C0-14** The Compromising King | **C0-14L** | no charter was granted | There is no guild. The widow who keeps the list comes alone and asks for it back; where Cassian is held she asks for him too (**C0-14LH**) |
| **C0-14** | **C0-14P** | the book was known and Tomas was let go | Everyone in the hall knows, and has agreed to have forgotten |
| **C0-15** The Iron Crown | **C0-15P** | the king put the book before the council | Tomas asks which of the two of them burned the mills. No judgment follows |
| **C0-16** The Empty Winter | **C0-16P** | as above | The council looks longer at the four figures than at the book, and puts the judgment off until the thaw. Tomas stays at liberty, so the riders still go out |

- C0-14L wins over C0-14P where both hold.
- A king who lets Tomas go in C0-12P cannot reach *A Just Beginning* (`c0_br_spared`): copies sent round the valley do not break a man the king then spares.
- **Where one wording is true on every road, the scene has that wording and no variant**: Tomas is "your brother" wherever the keys may have left his hand.
- **Who brings a beat follows its scene** (`data/story/event_presenters.csv`): the Chancellor does not bring the book that convicts him. Somebody who is there tells his own scene.
- **The random pool keeps to what the chapter left.** An event whose prose needs a Chancellor asks for `seat_filled=chancellor`. Cassian's sermons in the market towns are the chapter's own (C0-26), so EV-10 is out of the pool; its rows stay for a save that stands on it.

### 3.7 Who paid for the knife

**The Chancellor paid**, through a clerk of his counting-house: the ledger was coming to the king in a preacher's coat, and it was his hand in it. **Tomas learned of it afterwards and kept silent.** He did not order it, which is what leaves a reconciliation possible.

- `c0_attempt` is set on both summons paths (C0-04S, C0-04A) and on no other. **A king who never summoned Cassian never sees the knife, and nothing mentions it**: a scene, choice or outcome line that speaks of the knife later plays only where `c0_attempt` is set, a random event's too.
- **Where the hunt was paid for** (`c0_knife_hunt`, C0-04A ①), Quill's answer opens behind the New Year's Council. If the Chancellor still sits (C0-20K), the king holds the proof (`knife_traced`) and may take him or keep it. If he has gone (C0-20KC), Quill's people have caught him on the river road, and he confirms it from his cell.
- **Where it was not**, the trail is cold until C0-32 turns it up with the rest.
- **Tomas answers for his silence** in C0-32 or C0-36, wherever the knife was seen (`knife_answered`).
- **The book in Quill's strongbox** (`c0_ledger_quill`) comes back as his offer in C0-32, where a Spymaster brings the matter and Quill still has the seat, at a price set by his opinion of the king.

**A later scene names an office or a person, and means it.**

- Somebody else may be Chancellor from month 14. C0-32 speaks of Aldwin Reeve by name and in the past, which stays true, and no scene puts Lady Corina on the Duke's bench while she is Chancellor.
- Somebody else may be Marshal, Steward or Spymaster once W-04 is over, or nobody. The scenes after it name those offices by a placeholder ([COUNCIL_SYSTEM.md](COUNCIL_SYSTEM.md), "Filling a seat"). A scene that means the person asks for the person: Ser Brandt's in the revolt (C0-34M, C0-34B), Mirella's as the Queen's cousin (C0-34Q; C0-34QC for anybody else), Quill's strongbox in C0-32.

### 3.8 The first month

The first month teaches the first orders through the story. Each lesson is a scene or a letter: somebody at the court needs the thing done, one answer takes the king to the place where he does it himself, and another has it done for him or leaves it. Nothing covers the map and nothing is forced.

| Day | What | The lesson | Left out |
|---|---|---|---|
| 2 | **C0-01M A Thin Ledger**: the Steward shows the king his seven grain manors with no mill or granary on any | the manors, a building | where he has begun one; C0-06M says it again in month 5 to a king who still has not |
| `works_letter_days` after he begins one | **The reeve's letter**: when it will be finished, with the order that hurries it | hurrying the work | |
| 7 | **C0-01R People on the Road**: hungry people sit in the road to the works, or at the door of an empty granary (C0-01RE). He marches a regiment there and says who feeds it, has the Marshal send the foot, or sends grain and no men | a march, supply | |
| five days on | **C0-01A Boots by the Door**: the Marshal asks once after an order that never came. Works still going up are late | | where men are there or on the way |
| the morning after men have halted there | **C0-01N Nobody Ran**: do they stay? To horse the doors were shut (C0-01NH), and the people like it less | a camp | where nobody is there within twenty days |
| once a mill or a granary stands, thirty days after C0-01N at the latest | **C0-01H The Same Question**: the men are still there. The Marshal says what feeds them and asks whether they come home (C0-01HS where nothing stands) | a camp costs stores for as long as it stands | where nobody is there any more |
| once a mill or a granary stands | **C0-01K One Key**: the Steward asks who keeps its key, and the Duke offers his ring. The answer is remembered (`c0_key_village`, `c0_key_tomas`), and nothing reads it yet | whom to trust | once C0-06 has settled the valley's keys |
| about 20 | **C0-01T The Month's Tax**: what a step of the tax brings and costs, and by which day it must be sealed. The Steward does not say which way it should go | the LAWS screen | where he has changed the tax |
| `horse_fair_day` | **The Marshal's letter of the horse fairs**: the open town of the western march, how long the roads are, what field pay comes to. He says that riders come for the manors and that men quartered in a town watch the town. He gives no order | garrisons, distance | |
| the month's end | **The first month's account**: in sentences, what the manors and the realm brought in, what his orders cost, what the building made. A sentence with nothing to say is left out | income | |

The letters are `FirstMonthLetters`' and each comes once. The council speaks of the crown's short stores from month 2 (`data/council/concerns.csv`): the first month has the thin ledger for it.

## 4. Act II · The Rising Wind (months 13–24)

Act II's beats are C0-2x and Act III's C0-3x and C0-40. Those that a faction brings (C0-23, C0-24, C0-32 to C0-37; §7.3), those that an ended arc brings (C0-38, C0-40) and the war beats (C0-28, C0-29) stand off the chain. The chain itself runs C0-20, C0-21, C0-22, C0-25, C0-30, C0-31, C0-39. The scenes of C0-30 and C0-31 say nothing of how the war went.

| Id | When | What it is for, and what decides it |
|---|---|---|
| **C0-20** The New Year's Council | m13 | Opens Act II in four texts by the act's close, each with a second where Ysolde is in the north. **The Queen's first appearance**: she comes unasked, with her family's reckoning. Founds the faction (§3.3) and opens Quill's report on the knife behind it (§3.7) |
| **C0-21** The Muster in the West | m14 | Quill has counted {raider_realm}'s tents, paid in foreign silver (C0-21S where the king has seen that silver). The king learns of the muster and may put his host under the articles of war (§6c) |
| **C0-22** The Princess Comes Home | m15 | **Nora's first appearance**, in her mother's colours (§6a). She asks why Malvern never meets her eyes, the plant for twist 2. The king promises her the west (`nora_west`), keeps her at court as heir (`nora_heir`), or sends her back to her own command (`nora_ranks`). The west is a promise for the day they come: until then she leads the one unit she has |
| **C0-22W** Forty Pounds of Wax, **C0-22E** The Empty Place | m17 | Two small matters that the past has left in the chests ([REALM_HISTORY.md](REALM_HISTORY.md) §6). They cost next to nothing, lead nowhere in the prologue, and explain nothing |
| **C0-23** The Formal Petition | the faction at petition, from m16 | The arc's clearest warning. Tomas, Corina and Edgar demand a law, by what stands already: a lower tax (C0-23), the Church's endowment (C0-23C), or, where they have both, the king's hand to it that neither will be taken back (C0-23P). He grants it, splits them by the meadow that Edgar and Corina quarrel over, or refuses. From then on Corina and Edgar are open members |
| **C0-24** Open Obstruction | the faction at obstruction, from m18 | Nobody refuses the king anything, and nothing is done ([COUNCIL_SYSTEM.md](COUNCIL_SYSTEM.md), "Obstruction"). He buys them with places, sends the crown's officers into their halls (`crown_officers`: dues and decrees are obeyed again, and the faction hardens), or names it before the council. C0-24W while a host of the second wave is in the realm |
| **C0-25** The Hungry Gap Again | m18 | **Arc 2 heats up.** Five texts by what Act I left of the Brotherhood: underground, a chartered guild, the shoes at the gate for a man who was tried, his list from the cells, or a society that no longer asks. Each leans one way: the crown feeds them (`gap_fed`), lets them feed themselves with its help (`gap_shared`), or stops it (`gap_shut`) |
| **C0-26** Sermons in the Market Towns | m19, where unrest or contentment is past its line once C0-25 is answered | Cassian draws crowds; where he is in the cells others read his sermon (C0-26H). Stop it, let the Church answer with bread, answer him in public, or let him preach |
| **C0-27** The Queen's Counting-House | m20, decided when C0-25 is answered | The eve of the second wave, and an army to feed. **The crown is short** (C0-27): the Weighhouse's money for the salt duty, the weavers', or what the Queen herself would do. **The third rider was theirs** (C0-27W): she shows him the line in the day-book and chooses as he asks her to, between her husband, her house, or both in secret (`queen_secret`, which C0-32 reads). C0-27K where he has seen her in the faction already. Where he has bought her away since, she says no more of it |
| **C0-28** The Spears Come | the first council after the main hosts cross (W-03) | The war opens, and the king chooses where he stands: he rides to the army (told, not shown on the map), stays with the council, sends Petra to ask the price, or stays and proclaims the articles of war (§6c). It decides no outcome. The text follows what Nora was given in C0-22, and whether the reserve stayed at home |
| **C0-29** After the Spears | once the last host has gone, at the latest m23 (W-04) | The aftermath, in the text the war earned (§4.1). **Arc 3 ends here**, and **twist 1** opens behind it |
| **C0-30** The Old Man's Last Night | m24 | Malvern dies, whatever is answered, and **Act III begins**. **Twist 2** (§6b): instead of a bequest, a confession |

### 4.1 The second wave

The main host and the reserve stand at their camps from the first day of month 13, a month before the council hears of the muster, and cross on days 595 and 598, at the end of month 20 (`raid_hosts.csv`), with a border rumour of their own a week before. Left alone they take a town some days later, so they cross just before a council sits, and C0-28 opens on the news and not after the loss.

They fight by the ordinary rules, and the main host comes again after a defeat ([GAME_RULES.md](GAME_RULES.md), "The enemy"). Nothing in the story moves them. A king who gives no order still has it in the realm in month 36, beside whatever Act III brings.

**C0-29 reads what happened since they crossed** (`war_br_after`). The first that holds wins, and every answer leaves its flag:

| Outcome | Read from the state | What the aftermath says |
|---|---|---|
| **The border lost** (`border_lost`) | the enemy still holds a town of the crown's (W-04L), or a host is still on the crown's land when the time is up (W-04S) | The war is not over; the council has to sit anyway. Tomas makes use of it |
| **The border burned** (`border_burned`) | a town fell and is the crown's again (W-04B), or the hosts carried off much plunder (W-04P) | Won, and it does not look like it |
| **The spears turned** (`spears_turned`) | no town fell, and they fought, besieged or raided | Glory, and whose it is. Where they left the crown a field it is the king's if he rode to his army (W-04TK), else Nora's if a unit of hers held it or he gave her the west (W-04TN), else the Marshal's (W-04TM). Where they left none it is nobody's (W-04T) |
| **They never came on** (`spears_never_came`) | they went home with no battle, siege or raid (W-04Q). A battle counts once a round of it was fought, also one called off because its town fell | The quietest outcome, and the hardest to tell. The Steward has the cost of it |

- **The time is up** `war_aftermath_days` after the last host crossed, so C0-29 opens in month 23 at the latest, before Malvern dies.
- **What the king had prepared is named** (`WarPreparation`, the `prepared_*` lines of `data/council/templates.csv`). Behind the scene and before the answers, the Marshal, or whoever speaks for his chair, says one thing more: the first of these that is true of that war. Where none is, nobody says anything.
  1. A wall the crown paid for, to which a host came and whose town did not fall.
  2. A regiment the crown raised, or a company it hired, still standing on a field the crown kept; of several, the one that cost the enemy most.
  3. A house summoned before the first host crossed, whose men fought on that service, while they still serve.
  4. The articles of war, where men who follow them fought after the couriers had brought them.
- **Every outcome is survivable.** A town still held stays held and can be retaken in Act III (§5.3).
- **Readiness is what the player does on the map**: recruiting, garrisons, works, supply, laws. No order exists only to raise it.
- **The reserve is the north's silver.** Where the king closed the river road (`c0_smuggling_cut`) it does not come, and C0-28 says so: one column short of the muster Quill counted. Tribute can keep it home too ([ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §7.2).

## 5. Act III · The Reckoning (months 25–36)

### 5.1 Beats

The scenes of the Duke's party are looked for each month, in the order and within the months of `data/council/faction_beats.csv`.

| Id | When | What it is for, and what decides it |
|---|---|---|
| **C0-31** The Funeral | m25 | Malvern is buried in the text C0-30 earned: with his honours, with Nora told, or without them; each again where Ysolde comes home from the north. The council realigns. Behind it **Corvin first appears** and sings the lament, which shows where the crowds stand (C0-31F, C0-31G, C0-31C). A month later a Spymaster in his seat reports that Tomas spoke with Nora alone at the graveside (C0-31Q, the plant for twist 3); an empty seat says nothing |
| **C0-32** The Conspiracy | m25 to m35, the faction at conspiracy, **and somebody has found it out** | The king was to be taken ill at the hunt at Ashvale, and to resign the crown to his brother. It comes from a seated Spymaster who holds the war chest as evidence (C0-32C), from the Queen, where she went on dining at Tomas's table (C0-32Q), or from a seated Spymaster who was sent out in the last six months (C0-32). Otherwise nothing is said, and the next beat comes without warning. The king **arrests** Tomas (arc 1 crushed), goes and **confronts** him (`conspiracy_named`), **strikes first** at his friends (`struck_first`), or **concedes** half of the crown (`tomas_regent`) |
| **C0-32S** Two Sets of Shoes | m28 to m30, the faction at obstruction or past it, C0-24 answered, no conspiracy found out; after any other scene of the faction's | The sign before the rising. Without it nothing is told of the party between C0-31Q and a war the story forces. Hale could not get his horse shod on the Ashvale road: the smiths have four hundred horses before his. Hire the smiths, have the king's own horses shod, or ask Tomas what he means to hunt |
| **C0-33** Cousins | m27 to m35, the faction stands and either `aymer_resentful` or it is at conspiracy; never once the revolt is open | **Twist 3** (§6b): Tomas has sent Aymer to Nora with an offer. The text follows how she learned of her mother's death. Then the king decides about Aymer: he goes home, he is held at court, which weakens the faction and later its host waits for him, or he is asked what he wants and stays with the king |
| **C0-36** Between Brothers | m27 to m35, Tomas's opinion of the king at 20 or more, no promise to him broken, Nora not gone over | One candle again, answering C0-12: he has done the sum, and it no longer comes out in his favour. It is rare: a king has to choose for his brother nearly every time. Where the knife still lies between them he says what he knew (C0-36K). Peace (arc 1 **reconciled**), or he is sent home, thinks far worse of the king, and does not come again |
| **C0-37** The Duke Alone | m27 to m35, the petition answered or the first blow struck, the faction in name only, Nora not gone over | He asks the king what becomes of him, since there is nobody else left to ask. The text follows how his friends went, and which of them can still sit on the bench. Sent home, kept at court without a party, or set to mend the valley's bridges: arc 1 **marginalized** |
| **C0-34** Open Revolt | the faction at revolt | Civil war, fought on the map; below |
| **C0-35** Deposition | the revolt lost, or the crown signed away in C0-34 | **The lost game.** It comes on the day the war is lost, before any other scene that waits, in the text for a war lost, for one in which Nora stood with Tomas (C0-35N), or for a king who signed (C0-35S). Nothing of the chapter follows it |
| **C0-38** The Valley's Answer | m26 to m36, the first council after arc 2 has ended | Eight texts, by how the arc ended, where Cassian is and what the king did: fed (F, FH), co-opted by the guild's scales, the Church's trestle or the market cross (G, B, D), suppressed (S, SH, and W where only the last month settled it). The arc keeps its outcome whatever is answered |
| **C0-39** A Letter from the North | m31, two months before the party can be forced to rise (§5.2) | **The hook for the next chapter.** {neighbor_realm}'s queen has made herself Protector of {empire_realm}, and expects her neighbours to come in the spring and kneel. The Emperor's plight is in one small line under his name. The text follows the war chest (C0-39S) and the river road (C0-39C). Greet the Protector, write to the Emperor alone, or send no answer. Petra goes home |
| **C0-40** The Chapter's Close | from m34, the first council after all three arcs have ended, once no beat of the chain is still to come | The Steward reads the crown's roll of the three years: five pages in one council, for Act I, Tomas, the valley, the west and the north, each in the text the reign earned (`c0_br_close*`). No answer changes a figure. The last sets `chapter_closed`, the card follows, and the reign plays on. **The west is read as it stands that day**, whatever C0-29 judged. Not before m34, because its last page tells what came of the answer to C0-39 |

**The revolt's scenes.** The war's rules are in [COUNCIL_SYSTEM.md](COUNCIL_SYSTEM.md), "Open revolt".

- **It opens** in one of four texts (`c0_br_revolt`). Where nobody found the plot out, the king wakes at Ashvale (C0-34), and signs, walks out (the rebels have some days' start), or, where Tomas thinks well enough of him, asks what he means to do with the crown; or he had ridden to his army when the invasion came, and a rider finds him there (C0-34A). Where he had named the plot, Tomas sends him the pen (C0-34K). C0-34O is any other way.
- **Behind it**, whoever it touches: the Marshal, whose brother is out with Tomas (C0-34M) or who has gone over himself (C0-34B); the Queen's list, where she has gone over (C0-34Q, C0-34QC); Nora's sword, where she did (C0-34D), or her asking for the vanguard (C0-34N).
- **The son** (C0-34S, SH, SG). Where the king holds Aymer the host does not move for a month. Then Tomas sends for him: he is given back for a house of the rebels', or for gold where there is only one, or kept. The host sets out either way.
- **Terms** (C0-34T, C0-34TA), a month after the opening, only where truce days and inviolable envoys are the law: everybody goes home (`revolt_terms`, arc 1 *marginalized*), Tomas is given half (*conceded*), or the war goes on.
- **Won** (C0-34V, C0-34VA): arc 1 **crushed**, by the block, a cell or the border. Then those who had gone over come back, and the king keeps them, sends them away or has them answer for it: the Queen, Ser Brandt, Nora. After terms nobody is made to answer for it.
- **Lost** brings C0-35. Not over by month 40, arc 1 is *unsettled*, with a page of its own in the close (C0-40TO).

### 5.2 The deadline rule

- **From month 33 to month 35 the rising is forced** (`forced_*`, `data/council/factions.csv`): a faction that has stood at obstruction or past it for three months makes its move, strong enough or not, so the chapter ends on its climax. The three months are the king's warning: one who first hears of the obstruction in month 33 is not at war in month 34. A party without a landed house in it cannot rise.
- **At month 36 anything unresolved resolves**, by the last rows of each arc in `chapter_arcs.csv`:
  - arc 1: *marginalized* where the faction stands at petition or below, *unsettled* at obstruction or beyond;
  - arc 2: *fed* if over its lines that month, else *suppressed*, told as a crowd quiet because it has to be;
  - arc 3: *they never came on*, where no host ever crossed.
- **A war with the Duke holds arc 1 open.** The war's end settles it, once the king has answered its scene. One still fought in month 40 is *unsettled*. The close comes in the council after the one that heard of the war's end, so in month 41 at the latest. It never comes on the morning of a day on which the war is about to be lost: the deposition does.
- **Fairness.** The crown can be lost only in Act III, and only after the king has seen the petition and the obstruction. A conspiracy he never hears of is the price of an empty Spymaster's seat, or of one never sent out. Nora's going over adds to the faction's power and never by itself costs the crown.

### 5.3 A lost town beside the revolt

A town still held in Act III changes nothing about the revolt: it is forced all the same, no terms are offered for the town, and neither side of that war counts it.

- **Who gets there.** A king who calls his houses when the host crosses can win the first town back within weeks. One who leaves the war alone reaches Act III with towns lost, and so may one who drives the host off the field and besieges nothing, for it comes again.
- **What the close says.** Its page of the west has a text for a town the enemy holds (C0-40WL), read however the war was judged: a town can fall after C0-29 to a king who had driven the enemy out. A town held for six months is the enemy's for good ([ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §3) and counts as still held.
- **Open**: how hard this king's war with the Duke may be. It is measured in #1232. If it is too much, the first thing to try is that the lost town counts against Tomas as well as the king.

## 6. The cast across the chapter

Every one of the 21 characters, and Aymer, has a part:

| Who | Act I | Act II | Act III |
|---|---|---|---|
| the king | every beat | every beat | every beat |
| Tomas | the Warden; the bond; the last reckoning | faction founded; petition; obstruction | conspiracy, revolt / reconciliation / isolation |
| Queen Victoria | — | **first appears** C0-20; C0-22; her choice in C0-27 | the conspiracy; the revolt |
| Princess Nora | — | **first appears** C0-22 (§6a); the second wave | the funeral; **twist 3** (C0-33); the revolt, on either side |
| Lady Ysolde | the ledger's margin; the betrothal | in the north, if betrothed | the funeral; the valley's answer |
| Aymer | the corridor; the act close | — | **C0-33**, Tomas's messenger to Nora; the hostage |
| Chancellor | the smuggler; the knife's paymaster | gone, or taken, or Tomas's insider | — |
| Marshal | the riders; the foray; the withheld grain | the muster; the second wave | the revolt |
| Steward | the ledger; the gap; the harvest | the second gap; the counting-house | the roll of the close |
| Spymaster | the investigation; the hunt | the answer on the knife; the muster | the conspiracy |
| Chaplain | the prisoner | the sermons | the valley's answer |
| Corina, Edgar | — | the riders; petition; obstruction; Edgar in the second wave | conspiracy; isolation; revolt |
| Malvern | the tutor | **dies** C0-30, confessing (twist 2) | the funeral, with or without his honours |
| Hale | the side chamber | the second wave | the horses on the Ashvale road (C0-32S); the revolt |
| Cassian | the Brotherhood's voice | the second gap; the sermons | the valley's answer |
| Tessa | the charter | the second gap; the counting-house | the valley's answer |
| Corvin | — | — | **first appears** C0-31 |
| Osric | the foray (report) | the muster (report); the second wave | — |
| Petra | the betrothal | the inquiry (C0-21) | the letter |
| Elene O-kala (dead) | — | named in C0-22 | the confession (C0-30); Tomas's offer (C0-33) |
| Isabeau, the Emperor | behind the ledger's seal | — | the letter (C0-39) |

## 6a. Nora's background

- **Her mother** was the king's first wife, **Elene O-kala**, of the house that holds Dunsbury; the court calls her the late queen. She died at Dunsbury six winters before the reign, of what the court was told was a winter fever. Nora was thirteen.
- **Within the year her father married Victoria of the Weighhouse.** The match brought the loans that paid for the northern war. To Nora, her father remarried for money with her mother barely buried.
- She went to the army at fifteen, half to be away from the court. She wears the O-kala colours, never the Valorin, and has never called Victoria queen. She is the heir to Dunsbury. How she stands to each of them is in `data/council/relationships.csv`.
- **The Queen did not know** what twist 2 reveals: Nora's grudge against her is real and misplaced, which keeps the stepmother sympathetic and the stepdaughter's anger tragic.

## 6b. Three twists

Each twist reverses something the player believes, is planted in advance so that it reads as fair on a second look, and turns on the player's own earlier choices, never on a hidden die. None of them alone ends a campaign.

| | Twist 1 · The war's paymaster | Twist 2 · The late queen's death | Twist 3 · The princess goes over |
|---|---|---|---|
| **Where** | behind C0-29 (W-05), by m23 | C0-30, m24 | C0-33, Act III |
| **The reveal** | The raiders' war chest is sealed with {neighbor_realm}'s silver sickle, and came west on the Louthton's river barges, the Chancellor's and Tomas's smuggling road. The north bought the war. | Malvern confesses: he had the court physician stop Elene's medicine, so that the prince could marry the Weighhouse money that paid for the war. He did it for the crown; the king never knew. | Tomas knows the secret too, for the physician later served in his household. Through Aymer he offers Nora justice for her mother, and the crown after him. |
| **What decides it** | **C0-09**: a king who closed the river road (`c0_smuggling_cut`) finds no chest, for the silver never came. Otherwise it is found by a king who **beat** one of the hosts (`war_br_chest`). One who did not has only Quill's word for the silver. | Nothing before it; the choice is here: **tell Nora** (`nora_told`), **let it go to the grave** (`malvern_secret_buried`), or **have it read out and take back his honours** (`malvern_shamed`). | **C0-30**, and Nora's opinion of her father. The secret buried **and** her opinion below the line in `c0_br_cousins`: she goes over (`nora_defected`), leaves the court and her command, and stands in the faction. Otherwise she brings the offer to her father (`offer_exposed`), and the faction is weaker. |
| **What it gives** | Evidence (`war_silver_found`). Kept whole (`war_chest_kept`), it makes C0-32 certain with a Spymaster seated. | The heaviest choice of the chapter, with no right answer. | The player's strongest piece may turn against them. |
| **The plant** | The foray's silver (§3.5); Quill's word in C0-21. | C0-06: Malvern writes the four figures twice, his hand shaking. C0-22: Nora asks why he never meets her eyes. | Nora's opinion of the king is always on screen. C0-31Q. |

The secret is the fact `fact_elene_death` (`data/intel/facts.csv`), which only Malvern and Tomas know at first. Elene is dead and has no row in `roles.csv`.

## 6c. The law thread

The chapter is the tutorial, so it teaches the laws. They are woven into existing beats, and no beat exists for a law alone.

| Beat | Law | How |
|---|---|---|
| **C0-06**, C0-06P | tax rate | As the bond is written down, the Steward says that the first figure need not wait on the valley: the rate of the tax is the king's to give, and she points at the LAWS screen |
| **C0-07**, the laws tutorial | grain policy | The three choices are the law's three values: relief is `release`, selling is `market`, shutting the stores is `ration`. Each **decrees** it, and the outcome says how many couriers ride and for how long. The law takes effect in the valley when its courier gets there, before the harvest on every path. It brings its own contentment, so the choice's own line is smaller by as much |
| **C0-04S, C0-08S** | severity of justice | At severity 4 or 5 the answer that holds or tries Cassian gives way to one *by the law*, which surprises nobody at court and costs more contentment. Both lead to the same place. A law is standing state that events read |
| **C0-21** | obey command, no unauthorised Havoc, wear badges | One answer decrees all three: readiness includes the host's articles of war |
| **C0-23** | tax rate, church policy | The demand is a law; granting it is decreeing it yourself |
| **C0-25, C0-26** | grain policy, church policy, severity of justice | Opening the stores decrees `release`, shutting them `ration`; clearing the shoes from the gate (C0-25M) decrees harsher justice, or uses it where it is that harsh already; the Church's bread is its endowment |
| **C0-28** | obey command, quarter | The last answer proclaims the articles, or, where obey command is the law already, refuses quarter |
| **C0-29**, where the spears turned | plunder | What the licence to plunder comes to now: allowed where it was forbidden, forbidden where it was allowed |
| **C0-34** | truce days, inviolable envoys | With both decreed, Tomas may come for terms |

The articles of war act through the simulation and not through the scenes. W-02 teaches no law of prisoners: no condition says whether a rider was taken, and a scene that reads a roll is false where none was.

## 7. What the story needs from the systems

### 7.1 Event system

A beat is a row of `data/story/chapter_events.csv`, with the columns, operations and conditions of the random pool (`game_story/RANDOM_EVENTS.md`, "Event anatomy"). This section holds what the prologue adds. `EventEffects` runs the operations and `TriggerDsl` reads the conditions; both say in the code what each one takes.

**When a beat opens**

- **Behind another.** `schedule:<id>:0`, or a branch rule with no delay, opens a beat in the same council as soon as the answer is given, before any war beat.
- **On a day.** `schedule_day:<id>:<days>` opens it so many days from today. Where the beat's row names what it `awaits`, it opens on the first day that this holds, and the days are the longest it waits; `await:<id>` sets no last day. One such beat opens a day, `beat_gap_days` lie between two of them, and none opens while another scene of the story waits for its answer.
- **A branch may open nothing**: a rule with an empty `event_id` ends it there.
- **A branch named as a beat** is read when that beat opens, and names the beat itself, another in its place, or nothing.

**What an answer can do besides**

| Operation | What it does |
|---|---|
| `manor_work:<building>` | begins a building at the crown's best site for it (its grain manor with the most people that can take it), its goods paid by the lord's stores |
| `show_manor:<building>`, `show_regiment:<arm>`, `show_law:<law>` | open the card of that manor, the orders of the king's nearest regiment of that arm, or the LAWS screen on that law. They change nothing, and the clock stands until the player starts it |
| `harvest_works:<reason>` | adds the crown's mills and granaries to the harvest (§3.4) |
| `send_men:<arm>`, `camp_men`, `call_men_home` | an army order. The answer only names it: `AnswerOrders` checks it, takes its price and sends it as if the king had given it on the map, and the answer's price as shown counts it |
| `works_delay:<days>:<reason>` | makes the story's works, still going up, take longer |
| `bond:<branch\|branch>` | writes the king's bond down as a page of the MISSIVE board, with the lines of those branches ([CHAPTER_0.md](CHAPTER_0.md) §7) |
| `hazard:<kind>` | lays a hazard over the player realm's manors whose chief good is one of the kind's `goods`, for its months. The lean year needs none: the reign begins under it |
| `go_over:<who>:<faction>:<commitment>:<reason>` | takes a person from the court as `leave_court` does and stands them openly in a faction, which counts them although they are gone |
| `faction_*`, `revolt_*`, `seat` | §7.3 |

- **The story's works** (`StoryWorks`): the mill or granary the first month is told about is the one that stands on the crown's grain land, else the one begun first, else none, and then only the grain manor with the most people. A text calls them `{works_manor}` and `{works_building}`. The conditions `works_begun`, `works_going_up`, `grain_works>=`, `men_at_works`, `men_bound`, `men_to_send=` and `men_can_camp` ask about them and the men there; near is `works_men_km`.
- **Who is held** is a mark on the person (`hold`, `free`, `held=`), and nothing else says so. One who is in a cell has left the court as well; one who is held without it stays at court under the king's eye, as Aymer does.
- **A death** (`die`) is of age or illness and nobody's fault. The dead no longer speak for their house, and Malvern's passes to Ser Dorian.
- **A decree by an answer** is the answer to a matter before the council, so nothing refuses it: not the law's cooldown, which starts again, and not a short treasury. A value that already stands is proclaimed again: the couriers are paid, the law's own cost is not.
- **Conditions on the war** take a host's role, or several (`main|reserve`): `host_beaten=`, `host_plunder=`, `host_out=`, `host_came_on=`, `town_lost=`, `town_held=`, `field_held_by=`.
- **Conditions on what the king knows**: `heard=` (he has answered one of these scenes), `faction_told=` (the stage he was last told of), `faction_seen=` (he has seen that person in it). `faction>=`, `faction_in=`, `faction_was=`, `faction_left=` and `faction_spent=` ask how it is, whether he knows it or not.
- **Conditions on people**: `at_court=`, `opinion>=`, `promises_kept=`, `dead=`. **On a story**: `arc=<arc>:<outcome>`.

### 7.2 Chapter framework

**The CHRONICLE** (`Chronicle`) is a tab of the bottom bar with a column for each arc that has opened: the stage it has come to and since when, how things stand, one line of help, and what moved it, the newest first. An arc that has ended says why instead, and asks for nothing.

- A stage's two texts are rows of `data/story/arc_texts.csv`; the first whose `requires` holds is said. **The help says what the arc wants of the king and what he can do about it, never what comes next.** A figure in it is its ending's own.
- **Only what the king knows is on the page.** A text's `requires` asks only what he has heard, said or decreed, whom he holds, and the year. Who came to his brother's party and who left it are read from the lines of its log he knows of.

**The cards** are the opening title, Act I's close, the chapter's close and the lost game. Acts II and III open with their first beats, not with cards.

- Each is one or more rows of `data/story/chapter_cards.csv`: when it is due, the last month it may still come, a title, a line and a picture. One screen shows them all (`ChapterCard`), over the court, once the talk that brought the card is over. No day runs behind it, and it does not come twice (`card_<card_id>`).
- A card without a picture stands on a dark ground, as all four do until their pictures are painted (#1767).
- **The lost game's card ends the reign** (`ends`). From the answer to C0-35 on no day runs, every order is refused and no other matter comes. The card offers the saved reign, where there is one, and the title; the pause menu over it offers no saving.

### 7.3 Factions

How a faction lives from month to month, what each stage does and how a revolt is fought are in [COUNCIL_SYSTEM.md](COUNCIL_SYSTEM.md), "Factions" and "Open revolt". This is what the story does with them.

- **An answer founds, moves and ends one**: `faction_found:<faction>:<stage>:<commitment>:<members>`, with a `?` before a member hidden from the player; `faction_join`, `faction_leave`, `faction_commit` and `faction_end`.
- **How far it goes by its power** is its `stage_cap` (`data/council/factions.csv`): open revolt for the Duke's. Deposition is C0-35's to set (`faction_depose`).
- **Dwell times** (`min_ticks_at_stage`, `data/council/faction_escalation.csv`) keep the story's windows whatever the faction's power. The earliest month of each stage, for one founded in month 13 (`tests/kernel/realm/test_faction_escalation.gd`):

  | Founded at | Petition | Obstruction | Conspiracy | Revolt |
  |---|---|---|---|---|
  | petition (C0-16) | m13 | m18 | m25 | m28 |
  | grumbling (the other closes) | m15 | m20 | m27 | m30 |

  After C0-16 the faction stands at petition from its founding, but its demand is not put before the council earlier than month 16, the first month the chain leaves free.
- **The revolt's operations**: `revolt_open` begins it, `revolt_start` gives the rebels so many days' start, `revolt_end:<won|lost|terms>` ends it by an answer. `revolt_go_home` sends a person's house home with its land and men, or the house that goes least far where theirs is not in arms, and never the last. `revolt_march` ends the wait of a host that spares the king's hostage. `seat:<character>:<seat>` gives a council seat to somebody at court, whoever held it.
- **Its conditions**: `revolt=<faction>:<open|won|lost|terms>[:<months>]`, `rebel_houses>=`, `revolt_due=<won|lost>` (as things stand it ends so tonight), `realm_waits_no_longer`, and the words of `data/council/revolt_ends.csv`.

### 7.4 The invasion

- **The story's people come through the war.** The council's scenes speak of the people who lead regiments as present, so until the story is done with somebody, war can wound them and neither kill nor take them (`StoryPeople`). `data/council/story_people.csv` says from which month and on what that is, a row for each way it can come; its `taken_when` says from when the king's own order can take a minister all the same ([COUNCIL_SYSTEM.md](COUNCIL_SYSTEM.md), "Arrest and exile"). **A new scene that names somebody gives them a row** (`test_story_people.gd`), and a beat that means somebody to fall in battle changes theirs.
- **The two waves** are rows of the map pack's `raid_hosts.csv`: units, camp day, crossing day, and the flag that keeps the reserve at home. Each has its own border rumour.
- **The realms' opening stances.** {neighbor_realm} is an independent kingdom, no one's vassal. {raider_realm} opens Neutral and pays its tolls; it is an Enemy from the day the foray crosses the border ([ECONOMY_SYSTEM.md](ECONOMY_SYSTEM.md) §7).
- **A test that fights the invasion** sets its own host rows (`tests/invasion_play.gd`) and does not lean on the pack's.

### 7.5 Content and art

- **Texts**: the scenes in `game_story/chapter_0/`; choices, branches and presenters in `data/story/`; the outcome lines in `data/council/templates.csv`.
- **Pictures**: `data/story/event_art.csv` says which picture a beat has, and a beat's variants share one. A picture that is not painted leaves the talk without its banner. Still to come: the rest of Acts II and III (#1639), the cards' (#1767) and Aymer's portrait (#1769).

## 9. Testing

`tests/kernel/council/test_chapter_zero.gd` walks every path of the chain. `tests/simulation/test_chapter_run.gd`, `test_foray.gd`, `test_invasion_beats_run.gd` and `test_hungry_year.gd` play the days. Between them and the suites beside them, this has to hold:

- every beat and every variant is reachable, and no path plays a scene whose stated facts are false for it;
- every outcome of every arc is reachable, and every path closes the chapter by month 36, or by month 41 where there is a war with the Duke, or ends in the deposition;
- no crown is lost before month 25, and never before the petition and the obstruction were heard;
- a war beat opens no later than the first council after its cause;
- the foray never besieges or holds a town, for several seeds with no order given, and is gone before C0-07;
- each row of §4.1's table, from a state built for it;
- the knife is answered on every path that saw it, and never mentioned on one that did not;
- C0-07's decree reaches the valley before the harvest on every path;
- each twist both ways;
- the balance statements of §3.4;
- same save and same inputs, same chapter.
