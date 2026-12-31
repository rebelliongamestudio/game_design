# Chapter 0 — The Bond of the Louthton

Status: Built — the 22 beats of Act I and their eight variants (C0-06P, C0-12P, C0-13K, C0-14P, C0-14L, C0-14LH, C0-15P, C0-16P), the first eight beats of Act II (C0-20 to C0-27 in 28 entries), the two small matters behind C0-22 (C0-22W and C0-22E), the two beats that turn it into Act III (C0-30 and C0-31 in 11 entries) C0-32 (in 3), C0-36 and C0-37 (in 4), C0-38 (in 8), and the chapter's close, C0-40 (in 25), are live (`data/story/chapter_events.csv`, `data/story/chapter_event_choices.csv`, `data/story/chapter_branches.csv`, `EventSystem`). Design docs: `docs/design/CHAPTER_0.md` (Act I) and `docs/design/PROLOGUE_ACTS.md` (the three acts).

**This file is loaded at runtime.** `StorySource` reads each `### C0-NN` heading — the title after the `·` and the prose after the `**Scene:**` label on the Trigger line — and the game shows both verbatim. Keep the headings and the labels intact. The `**Choices:**` line is design description only; the implemented choices are the CSV's.

Chapter 0 is the tutorial. It is **entirely free of the model**: every scene is fixed authored prose (`Voicer.voice_event` has no path to the API), every choice is a button, every number is engine arithmetic. A player with no API key plays the whole chapter exactly as a player with one.

**The prologue never names a kingdom** (architecture invariant 5): `{player_realm}`, `{neighbor_realm}`, `{raider_realm}`, `{empire_realm}` are filled from `data/maps/<id>/realm_bindings.csv` at load. It *does* name provinces, manors and rivers, because those are the pack's own labels and a re-export keeps them.

---

## How the chapter runs

The chapter is a **chain**, not a pool. `GameState.new_campaign` schedules `c0_01` for tick 1; every choice either schedules the next entry a month or two out (`schedule:<id>:<ticks>`; 0 opens it behind the answer, in the same council) or hands the decision to a branch table (`branch:<branch_id>`, `data/story/chapter_branches.csv`, first matching rule wins; a rule of 0 ticks opens its beat in the same council too, and one that names no event opens nothing). An entry can also be laid for a day of the month, or wait for something to be done (`schedule_day:`, `await:`; `docs/design/PROLOGUE_ACTS.md` §7.1). Chained events fire before the monthly random roll, so a chapter beat always takes its month — and the months the chain leaves empty belong to the ordinary pool.

A tick is a month of 30 days (`Calendar`). The reign opens in **Spring, Year 1** and Act I is settled at the **autumn harvest**, tick 9, with the last reckoning in the first month of winter. Act II opens with the new year.

| Tick | Date | Beat |
|---|---|---|
| 1 | Spring 1 | C0-01 The First Council; through the month, C0-01M A Thin Ledger (day 2), C0-01R People on the Road (day 7), C0-01N Nobody Ran, C0-01K One Key, C0-01H The Same Question (once the works stand) and C0-01T The Month's Tax (about day 20) |
| 2 | Spring 31 | C0-02 The Brotherhood of the Sheaf |
| 3 | Spring 61 | C0-03S/L/A or C0-04S/A — the path taken |
| 4 | Summer 1 | C0-05 The Ledger |
| 5 | Summer 31 | C0-06 The Duke's Offer (or C0-06P) — the bond is set — and behind it, in the same council, C0-06M The Steward's Accounts |
| 6 | Summer 61 | C0-07 The Hungry Gap |
| 7 | Autumn 1 | C0-08 The Weavers' Charter *or* C0-08S The Prisoner |
| 8 | Autumn 31 | C0-09 The Northern Betrothal |
| 9 | Autumn 61 | C0-11H/C0-11T Harvest Day — **or** C0-10 The Withheld Grain, if the Warden kept the keys |
| 10 | Winter 1 | C0-11HK/C0-11TK Harvest Day counted late, if the carts were held |
| 11 | Winter 31 | C0-12 or C0-12P The Last Reckoning, on every road |
| 12 | Winter 61 | the ending, on the long road |
| 13 | Spring 1, Year 2 | C0-20 The New Year's Council, in the text the ending earned — and behind it, where the hunt was paid for, C0-20K or C0-20KC Who Paid for the Knife |
| 14 | Spring 31 | C0-21 The Muster in the West (or C0-21S) |
| 15 | Spring 61 | C0-22 The Princess Comes Home |
| 16 | Summer 1 | C0-23 The Formal Petition, in the text the law as it stands earns: the first council from this month on at which Tomas's faction stands at petition. Another matter due that month goes first |
| 17 | Summer 31 | C0-22W Forty Pounds of Wax — and behind it, in the same council, C0-22E The Empty Place |
| 18 | Summer 61 | C0-24 Open Obstruction, or C0-24W while a host of the second wave is in the realm: the first council from this month on at which the faction stands at obstruction. Another matter due that month goes first |
| 18 | Summer 61 | C0-25 The Hungry Gap Again, in the text that what became of the Brotherhood earned |
| 19 | Autumn 1 | C0-26 or C0-26H Sermons in the Market Towns, where the realm is past its line |
| 20 | Autumn 31 | C0-27, C0-27W or C0-27K The Queen's Counting-House, where the crown is short or the third rider was the Weighhouse's |
| 24 | Winter 61 | C0-30 The Old Man's Last Night: Act III begins |
| 25 | Spring 1, Year 3 | C0-31 The Funeral, in the text the king's answer earned — and behind it, in the same council, the lament: C0-31F, C0-31G or C0-31C |
| 25 | Spring 1, Year 3 | C0-32 The Conspiracy, C0-32C or C0-32Q, by who found it out (C0-32G and C0-32CG where Lady Corina is gone): the first council from this month on at which the faction stands at conspiracy and somebody has. Nobody may. Another matter due that month goes first |
| 26 | Spring 31 | C0-31Q At the Churchyard Gate, where a Spymaster sits in his seat |
| 26 | Spring 31 | C0-38 The Valley's Answer, in the text that the end of the hungry crowd's story earned: the first council from this month on once the story has ended (`chapter_arcs.csv`), the last of them in month 36. Another matter due that month goes first |
| 27 | Spring 61 | C0-36 Between Brothers or C0-36K, by whether the knife is still between them: the first council from this month on at which Tomas thinks well of the king and has had no promise broken |
| 27 | Spring 61 | C0-37 The Duke Alone or C0-37S, by how his friends went (C0-37G, C0-37SE and C0-37SC where Lady Corina or Lord Edgar is gone): the first council from this month on at which his party stands in name only. Where both may come, C0-36 does |
| 28 | Summer 1 | C0-32S Two Sets of Shoes: the first council from this month to month 30 at which Tomas's faction stands at obstruction, once C0-24 is answered and while no conspiracy has been found out. Any other scene of the faction's goes first |
| 31 | Autumn 1 | C0-39 A Letter from the North, in the text the river road and the war chest earned |
| 34 | Winter 1 | C0-40 The Chapter's Close, five pages in one council: Act I, the king's brother, the valley, the west and the north, each in the text the reign earned. The first council from this month on once all three stories have ended (`chapter_arcs.csv`), the last of them in month 36, or in month 40 where the war with the Duke is still being fought; a war that has ended is heard of one council earlier. Another matter due that month goes first. It never follows the deposition (C0-35) |

Obstruction costs a month: hold the king's tax carts and every beat after it lands a month later, and the year is read out in the first week of winter instead of on the threshing floor. The two shortcuts through C0-03 that never open the ledger (burning it, leaving it in Quill's box) wait two months instead of one, so the chapter keeps its calendar whichever way it is played.

## The bond

C0-06 puts four numbers on the table. They are checked once, in the last reckoning's branch, against the state the player actually has. From the answer to C0-06 on they stand on a page of the MISSIVE board, each with its line and where the realm is today, and the ending says which of them decided it (`CHAPTER_0.md` §7). No scene gives them:

| | condition | why it is the lesson |
|---|---|---|
| The purse | `treasury>13500` | the dues of the realm's houses, less the court |
| The stores | `grain>39600` (1,980 carts) | the civil pool: food, timber, cloth; the lean year keeps it low until the harvest, and the mills on the king's own land add to it there |
| The peace | `unrest<25` | repression is the fastest way to lose this |
| The people | `peasant_contentment>45` | relief costs goods and buys quiet |

The reign opens on a lean year (`docs/design/PROLOGUE_ACTS.md` §3.4) and a granary a quarter of a month deep. Answering every beat with no order on the map, the reckoning finds 11,520–22,320 gold and 34,642–43,792 in stores (`tools/balance/chapter0_balance.gd`), so the bond is not a grind — it is a budget. Every choice below is priced against that trajectory, and the dearest answers break the purse.

## Who is who

Everyone in the chapter is a character the game already has (`data/council/roles.csv`, `data/council/founding_council.csv`); no one was invented for it.

| In the story | Character | Why them |
|---|---|---|
| The king | `you` — King Aldric Valorin, 40 | the player |
| The Warden of the Louthton | `char_duke_tomas` — Duke Tomas Valorin, 44 | the half-brother who openly covets the throne; `amb_ruthless`, `silver_tongued` |
| The king's cousin | `char_lady_ysolde` — Lady Ysolde Valorin, 27 | `beloved_of_crowds`, `trusting`: the one who would fund a bread guild and not say so |
| The Brotherhood's voice | `char_prophet_cassian` — Cassian the Barefoot, 33 | already the man rallying the hungry (`game_start.md`); `firebrand_preacher`, `compassionate`, `lowborn` |
| The Spymaster | `char_spymaster` — Quill | the seat; the investigation's branch is `chapter_branches.csv` `c0_br_spy`: a council that was heard first (C0-01) gets C0-03L, else a `schemer` Quill (the founding one is) makes C0-03A |
| The Chancellor | `char_chancellor` — Aldwin Reeve | `venal`, `schemer`: the internal-affairs minister with something hanging over him |
| The Steward | `char_steward` — Mirella of the Weighhouse | `blunt`, `shrewd_trader`: the one who knows what Reeve did, and detests him for it |
| The captain at the door | `char_captain_hale` — Captain Hale Fenwick | his `veteran` trait is what offers "let Hale strip the hall first" at C0-02; taking it is what makes C0-04S rather than C0-04A |
| The old counsellor | `char_lord_malvern` — Lord Malvern, 71 | `sickly`, opinion 70: the tutor who will not see Act III (he dies in C0-30) |
| The northern envoy | `char_envoy_petra` — Envoy Petra Kolev | already `{neighbor_realm}`'s envoy; `schemer`, `silver_tongued` |

Places are the pack's own: **Binton Province**, the small grain-and-river province that borders the capital's Walborough; the **Louthton**, the river through it; **Wickleby** and **Mandford**, its two grain manors; **Binton**, its walled river port. The grain went north to `{neighbor_realm}`, whose arms are a silver sickle on red — the same mark that seals the smuggler's tallies.

---

## The chain

### C0-01 · The First Council — `chapter · template`
**Trigger:** scheduled at campaign start, tick 1. **Scene:** The table is older than the kingdom and every seat at it was filled by your father. Lord Malvern rises last and slowest, one hand flat on the oak to carry his weight, and says what none of the others will: that the treasury holds what it holds, that your own province pays into your house's purse and the rest of the realm pays a share into the crown's, that the two are not the same coin and a king who confuses them is poor by midsummer. He adds, looking at nobody, that a man who is not asked what he knows decides for himself what his king ought to hear. Then he sits, out of breath, and the hall waits to learn what kind of king asks the first question.

**Choices:** ① Let every office speak before I do — the whole council warms to a king who listens. ② Show me the books before the speeches — the Steward is delighted, the Chancellor considerably less so. ③ Swear them to the crown, then let them talk — the Marshal and the Chaplain approve; the Spymaster notes who hesitated.

### C0-01M · A Thin Ledger — `chapter · template`
**Trigger:** the day after C0-01, unless the king has already begun a mill or a granary on his own land. **Scene:** On the second morning the Steward does not wait to be announced. She has a thin book under her arm with dust on its cover, and she wipes it with her sleeve before she lays it in front of you. Everything said at the table yesterday was about the crown's money, she says: what the realm sends up, to keep a court and an army. This one is your own land. Twelve manors in Walborough came to you with the crown, and seven of them grow grain. She turns to the seven and lets you read the last column. Mill, none. Granary, none. It says none all the way down. This is a lean year, and a field brings in a quarter of what it should. A manor with a granary brings in half, she says, because wet grain has somewhere to dry and the seed is under lock and is not eaten in the spring. The timber and the stone are in your own stores already, and twenty days will see it finished. Every one that stands by the harvest will be counted in it. She lays the pen beside the book and does not hand it to you. The land is yours, and where the first one goes is for you to go and see.

**Choices:** ① Show me the land — the map opens on the card of the grain manor with the most people, and the clock stands. ② Build it for me, you choose where — a granary there, 100 goods (5 carts) from the lord's stores. ③ Another day — the book comes back in month 5 (C0-06M).

### C0-01R · People on the Road — `chapter · template`
**Trigger:** the sixth day after C0-01, where the king has begun a mill or a granary on his own land. **Scene:** The Marshal gives his report standing; he seldom sits in this room. The carts taking timber to {works_manor} have stopped halfway, he says, and have been there two days. There are some two hundred people sitting in the road, old men among them, and women with children. Nobody has raised a hand and nobody has touched what is on the carts. They sit, and they do not go. The carters asked them what they wanted, and they asked the carters how big the lock on the new {works_building} was to be. Nobody in the room answers that. The barefoot man in the market towns has been saying that the granaries are full and only locked, and now the words have walked as far as your own works. The Marshal lays his hand on the map, on the camp outside the capital. Let them see your banner and the road will clear, he says. Which men go is for you to say. When horse ride into a village every door shuts; when foot come walking, people still dare to stand in the doorway and look. He gets as far as the door and stops. Men who arrive must also eat. How many days they carry, and which town sends them more, is better thought of today than when they are standing at the end of somebody's village. The Chaplain raises his head, looks at you, and swallows what he was going to say.

**Choices:** ① Show me the men outside the city — the map opens on the foot nearest to the works, and the clock stands; if no men are bound there five days on, the Marshal asks. ② You pick the foot, and they go today — they march, fed from the capital. ③ No men; take grain from my own stores — 200 goods (10 carts).

### C0-01RE · People at the Old Granary — `chapter · template`
**Trigger:** the same day, where he has begun none. **Scene:** The Marshal gives his report standing; he seldom sits in this room. There are some two hundred people sitting at the door of the old granary in {works_manor}, he says, and have been for two days, old men among them, and women with children. Nobody has raised a hand and nobody has touched the door. They sit, and they do not go. The old man who keeps it told them that it is empty and has been since last winter, and they asked him why an empty one is locked. Nobody in the room answers that. The barefoot man in the market towns has been saying that the granaries are full and only locked, and now the words have walked as far as your own manor. The Marshal lays his hand on the map, on the camp outside the capital. Let them see your banner and they will go home, he says. Which men go is for you to say. When horse ride into a village every door shuts; when foot come walking, people still dare to stand in the doorway and look. He gets as far as the door and stops. Men who arrive must also eat. How many days they carry, and which town sends them more, is better thought of today than when they are standing at the end of somebody's village. The Chaplain raises his head, looks at you, and swallows what he was going to say.

**Choices:** as C0-01R.

### C0-01A · Boots by the Door — `chapter · template`
**Trigger:** five days after the king said that he would send men and sent none, while the works still go up. **Scene:** The Marshal does not sit down, and he does not raise his voice. They are still in the road, he says, some dozens more than last week. You said that you would send men, and every morning the men in the camp have their boots on and wait, and nobody comes to tell them to go. The timber at the works has been rained on twice, and the master mason says five days late. He turns his hat half round in his hands. If you have changed your mind, tell me that too, and I will let them take their boots off.

**Choices:** ① I give the order now — the regiment's card again. ② You pick the foot, and they go today. ③ I have changed my mind — nobody goes. The works are five days late whatever he says.

### C0-01AE · Boots by the Door — `chapter · template`
**Trigger:** the same, with no works that wait. **Scene:** The Marshal does not sit down, and he does not raise his voice. They are still at the granary door, he says, some dozens more than last week. You said that you would send men, and every morning the men in the camp have their boots on and wait, and nobody comes to tell them to go. He turns his hat half round in his hands. If you have changed your mind, tell me that too, and I will let them take their boots off.

**Choices:** as C0-01A, with no works to be late.

### C0-01N · Nobody Ran — `chapter · template`
**Trigger:** the morning after a regiment of the king's has halted by the manor, within twenty days of C0-01R. **Scene:** The Marshal brings a letter from the captain. He has read it himself already, and the folds are still fresh. He reads it out without colour. Nobody ran, it says. They looked at the banner for a while, and then they stood up and let us through, and a woman passed water to the men in the front rank. Somebody asked me who is to keep the lock. I said that I did not know. In the night the sentries saw two people set a sack of grain at a widow's door, knock once, and go. There is a sheaf of wheat cut into the doorpost, and the cuts are new. I had nobody follow them. The Marshal stops there and looks at the Spymaster. Quill asks whether it was barley or wheat. Nobody knows, and he says that he will go and ask. The last line of the letter is a question for you: do we stay here, or do we come back? If they stay they must make a camp, the Marshal says. A month of sleeping in a field will ruin men who never see a fight.

**Choices:** Whichever keeps men there brings C0-01H later. ① Take me to them — the map opens on those who went. ② Let them make a camp and watch until it is finished (or, with nothing going up, stay and watch). ③ They have gone home; call them back.

### C0-01NH · Shut Doors — `chapter · template`
**Trigger:** the same, where those who came are horse. **Scene:** The Marshal brings a letter from the captain. He has read it himself already, and the folds are still fresh. He reads it out without colour. They have gone, it says. By the time we came round the foot of the hill there was nobody left, all but a few old ones who could not walk. Every door is shut, and there is nobody to tell us where the well is to water the horses. In the night the sentries saw two people set a sack of grain at a widow's door, knock once, and go. There is a sheaf of wheat cut into the doorpost, and the cuts are new. I had nobody follow them. The Marshal stops there and looks at the Spymaster. Quill asks whether it was barley or wheat. Nobody knows, and he says that he will go and ask. The last line of the letter is a question for you: do we stay here, or do we come back? If they stay they must make a camp, the Marshal says. A month of sleeping in a field will ruin men who never see a fight.

**Choices:** as C0-01N.

### C0-01H · The Same Question — `chapter · template`
**Trigger:** once a mill or a granary stands on the king's grain land, or thirty days after C0-01N or C0-01NH at the latest, while men of the king's still stand by the manor. **Scene:** The Marshal brings a second letter from the captain, shorter than the first. The {works_building} at {works_manor} is finished, it says. The roof is on and the door is hung, and nobody has come back to sit outside. The children of the village know the sentries by name. The last line is the same question as before: do we stay here, or do we come back? The Marshal lays the letter on the table and says what is not in it. Men who stand in a field are fed by cart, he says, out of the stores of some town, and every store has a floor. If they come home, nobody has to drive a cart. If they stay, he would like it to be because you said so, and not because nobody thought of them.

**Choices:** ① Take me to them — the map opens on those who are there. ② Bring them home — they march to the capital. ③ Let them stay where they are — nothing changes, and the Marshal writes when the town that feeds them runs low.

### C0-01HS · The Same Question — `chapter · template`
**Trigger:** the same thirty days, where nothing stands. **Scene:** The Marshal brings a second letter from the captain, shorter than the first. All is quiet at {works_manor}, it says. Nobody has come back to sit outside, and for weeks there has been nothing to watch. The children of the village know the sentries by name. The last line is the same question as before: do we stay here, or do we come back? The Marshal lays the letter on the table and says what is not in it. Men who stand in a field are fed by cart, he says, out of the stores of some town, and every store has a floor. If they come home, nobody has to drive a cart. If they stay, he would like it to be because you said so, and not because nobody thought of them.

**Choices:** as C0-01H.

### C0-01K · One Key — `chapter · template`
**Trigger:** once a mill or a granary stands on the king's grain land, while nobody has settled yet who keeps the valley's keys and the Duke is at court. **Scene:** It is the Steward who lays the key on the table. It is iron, newly forged, and as long as a hand. The {works_building} at {works_manor} is finished, she says, and stouter than she expected. There is only the one key, and she has come to ask who is to have it. At the end of the long table your brother laughs. He unhooks his own ring from his belt and lays it on the oak, all nine granaries of the valley on it, worn bright. One more would be no weight, he says; why should you be troubled over a door? Nobody takes that up. Lord Malvern looks at the two things on the table for a long time. The people in the road asked about the lock, the Steward says. Sooner or later they will ask whose hand the key is in.

**Choices:** ① It stays with me. ② The people of the manor choose who keeps it. ③ Put it on my brother's ring.

### C0-01T · The Month's Tax — `chapter · template`
**Trigger:** about the twentieth day (nineteen days after C0-01, or as soon after as no other scene stands in the way), unless the king has already changed the tax. **Scene:** The Steward brings the tax rolls, and opened out they cover half the table. The taxes come in at the month's end, she says, and it is your first time. The rate stands at five. Your father set it in the years of his war, and nobody has moved it since. She draws a line with her fingernail down the edge of the book. A step up, and the treasury has three hundred gold and more beyond it every month, and your own manors seventy. But wherever the decree arrives the people's contentment falls, and after that each month is harder to keep quiet than the last. A step down is the same sum less, and some of the contentment comes back, half of what a step up takes. It is easily raised, she says, and when you take it back they only believe half of it. She does not say which way it should go. She says only that a decree rides no faster than a horse. The farthest town is six or seven days off. Sealed by the twenty-third it is there by the month's end, and later than that she will promise nothing. And one thing more, she says as she shuts the book: once it is sealed it cannot be changed again for two months. Whichever way it goes the rolls must be written out again, and it is her people who will sit up over them.

**Choices:** ① Bring me the laws, I will set it myself — LAWS opens on the tax, and the clock stands. ② Leave it as it is — the rate stays.

### C0-02 · The Brotherhood of the Sheaf — `chapter · template`
**Trigger:** chained from C0-01. **Scene:** Quill does not wait to be asked. In Binton, he says, in the mill manors along the Louthton, there is a society — the Brotherhood of the Sheaf. Millers and weavers, a bound sheaf scratched on doorposts, and an intercepted letter that reads: when the wheat is cut, the granary belongs to those who sowed it. He puts the letter on the table. At the far end, the Warden of the Louthton — your half-brother, who has held the valley's granary keys since your father's war — turns his ring once and says, with great warmth, that he will deal with it himself and the crown need never hear the word again. He is far too calm.

**Choices:** ① Send the Marshal's riders to Wickleby — obedience bought with mills. ② Quill, find out who feeds them — fifteen hundred gold to the informers. ③ Bring their voice to me under safe conduct — the hall does not like it. ④ *(a veteran captain at the door)* Bring him, and let Captain Hale strip the hall first — the only thing standing between C0-04S and C0-04A, and the player is the one who decides it.

### C0-03S · Ashes on the Louthton — `chapter · template`
**Trigger:** chained from C0-02, suppression. **Scene:** It took two nights. The riders came back with the sheaf-marked doorposts hacked out and carried behind the saddles like trophies, and behind them, over the valley, a smear of smoke where the Wickleby mills had been. Nobody was killed, which the Marshal reports as though it were a victory. In the ash of the counting-house a sergeant found something that would not burn through: a ledger, hand-copied, bound in cracked leather, three years of the valley's harvest set down in a clerk's careful hand. He has laid it on your table and is waiting to be dismissed.

**Choices:** ① Burn it with the rest — the Chancellor sleeps well tonight. ② Read it.

### C0-03L · What the Spy Brought Back — `chapter · template`
**Trigger:** chained from C0-02, investigation, loyal Spymaster. **Scene:** Quill comes back thinner and will not sit. The Brotherhood is nine millers, two weavers and a widow who keeps the list, he says; they have been pooling grain for two hungry winters so that the oldest households eat, and there is no plot in it beyond that. Then he sets down a thick hand-copied ledger, bows his head lower than he ever has, and says the part that costs him: this has been going on for three years under his own watch, and he did not see it because he was not looking at the granary. He asks for no credit and offers no excuse.

**Choices:** ① Thank him for bringing it. ② Three years, and you saw nothing.

### C0-03A · Quill's Offer — `chapter · template`
**Trigger:** chained from C0-02, investigation, ambitious Spymaster. **Scene:** Quill finds you in a corridor rather than the council chamber, which is itself an answer. There is a ledger, he says. It is safe. It is very much safer where it is than in a king's hand, because a king must do something with what he holds, and a spymaster need only keep it. You did not ask him what he knew, that first day, he says, and so he has had to decide for himself what you ought to hear. He lets the offer sit in the candlelight without naming a price, half-smiling, one hand open toward the brazier as though the whole question could be settled by a small fire and a good night's sleep.

**Choices:** ① Keep it in your strongbox — I may want it. ② I will send my own clerk — two thousand gold and a cold silence.

### C0-04S · The Preacher at the Door — `chapter · template`
**Trigger:** chained from C0-02, summons, a vigilant captain. **Scene:** Captain Hale takes the safe conduct to mean the walls as well as the road. He has the side chamber emptied, the hangings pulled back off the stone, and the barefoot preacher searched twice at the door before he is let through — which is how the second man, in the same road-dirt and the same borrowed coat, is stopped in the corridor with a short knife under his sleeve and no answers at all. So Cassian comes in alone. He does not kneel. He sets a hand-copied ledger on the table between you and says he has been waiting three years for someone to ask.

**Choices:** ① Hear him out. ② Safe conduct ends at my door — hold him (where justice is decreed at 4 or harsher: *the law will hold him*, quieter at court and dearer with the people).

### C0-04A · The Knife in the Side Chamber — `chapter · template`
**Trigger:** chained from C0-02, summons, no veteran at the door. **Scene:** The barefoot preacher is halfway through his first sentence when the second man comes off the wall. It is very fast and very quiet: a chair goes over, the candle goes over, and the preacher is somehow between you and the blade with both hands closed around a wrist, shouting at you to get back, which is not how either of you imagined this audience. The guards take the man in the doorway. In the mess on the floor, fallen out of the preacher's coat, there is a thick hand-copied ledger, and Cassian is looking at it rather than at his own hands.

**Choices:** ① No reprisals — find who paid him. ② Close Wickleby until the payer is found.

### C0-05 · The Ledger — `chapter · template`
**Trigger:** chained from the path taken. **Scene:** It is not a conspiracy. It is arithmetic. Three years of the Louthton valley's harvest, entered twice: once as it came off the fields, once as it was reported to the crown, and the second column is short of the first by nearly two fifths every autumn. The difference went north by river in the Chancellor's hand, sold to a queen your father died fighting, and the tallies are sealed with a silver sickle on red. The Brotherhood stole nothing. They pooled what was left. And in the margin, in a small elegant hand you have known since childhood, there are notes in blue-black ink — your cousin Ysolde has been quietly paying for the millers' grain out of her own dowry, and never once told you.

**Choices:** ① Put it before the whole council. ② The strongbox — not a word. ③ Send for my cousin first.

### C0-06 · The Duke's Offer — `chapter · template`
**Trigger:** chained from C0-05 or C0-03S/C0-03A. **Scene:** Your half-brother asks for the floor and gets it, because he always does. He has held the valley's granary keys since the northern war and he proposes, reasonably, warmly, with one open palm, to go on holding them — a crown does not count sacks, he says, a warden counts sacks. Then he gives you the way out, and the way out is a number. Let him keep the keys, or take them back and prove by this autumn's harvest that the crown counts better than he does: a full treasury, full stores, a quiet valley and a fed one. The council writes the four figures down. The Steward remarks, without looking up from the page, that the first of them does not wait on the valley: the rate of the tax is a law, the laws are yours to give, and the people will know whose it was. Malvern, who can barely hold the pen, writes them down twice.

**Choices:** ① Keep the wardenship — and show me a better ledger this autumn. ② The granaries answer to the crown from today — four and a half thousand gold to install the crown's own officers. ③ Half the keys — the Steward holds the other half.

### C0-06P · The Duke's Offer — `chapter · template`
**Trigger:** chained from C0-05, the book read to the council. **Scene:** The book is still on the table when your half-brother asks for the floor, and he gets it, because he always does. This room has heard both columns read aloud, and nobody looks at him while he speaks. He makes the offer all the same, in the same warm voice, with the same open palm: he has held the valley's granary keys since the northern war and he proposes to go on holding them. Let him, or take them back and prove by this autumn's harvest that the crown counts better than he does: a full treasury, full stores, a quiet valley and a fed one. The Chancellor does not speak. The Steward speaks for him, and says that he keeps his chair until the harvest is counted, because nobody else can read his entries, and not a day longer. Then she says, for herself, that the first of the four figures does not wait on the valley: the rate of the tax is a law, the laws are yours to give, and the people will know whose it was. The council writes the four figures down. Malvern, who can barely hold the pen, writes them down twice.

**Choices:** the three of C0-06. Leaving him the keys now costs legitimacy: the council has heard what he did with them.

### C0-06M · The Steward's Accounts — `chapter · template`
**Trigger:** the same council, behind C0-06 or C0-06P, while the king has begun no mill and no granary on his own land; where he has, C0-07 follows without it. **Scene:** The Steward waits until the four figures are sanded and dry, and then she sets a second book down on top of them. It is the thin one she showed you in the spring, and the last column still says none all the way down. Your brother has been talking about the valley, she says, and the valley is not yours to plough. These are. Twelve manors in Walborough came to you with the crown. Seven of them are grain land, and on the day you were crowned there was not a mill or a granary standing on any of the seven. A mill is timber, stone and a month's work, and your own stores can bear it. Every one that stands by the harvest will be in the tally. Before a crown tells anybody that it can count sacks, she says, it might go and look at its own.

**Choices:** ① Show me the land — the talk closes and the map opens on the MANORS layer, with the card of one of the king's grain manors; the clock stops there, and what comes next waits until he has closed the card. ② Build me a mill, you choose where — 125 goods (6.25 carts) from the lord's stores. ③ Another day.

### C0-07 · The Hungry Gap — `chapter · template`
**Trigger:** chained from C0-06M, or from C0-06 and C0-06P where it is left out, the last weeks before the harvest. **Scene:** The wheat is standing and green and six weeks off, and this is the stretch of the year the valley calls the gap: last autumn's grain eaten, this autumn's not yet cut, and two hungry winters behind them with nothing put by. A letter comes up from the Louthton in a schoolroom hand. It does not ask for alms. It asks for three hundred carts of grain out of the crown's stores to be carried down and handed out in the mill yards, and promises it back out of the harvest with a tenth on top. The Steward says the part that matters in one sentence: a valley that cannot stand up cannot cut its own wheat, and a field left standing in October is worth nothing to anybody. Then she says how it is done, whichever it is to be. The stores are opened, or sold from, or kept on the ration, by a law, and a law goes no faster than the man who carries it. What you say in this room is the law in Binton from the hour his horse is in the yard there, and not before.

**Choices:** ① Open the stores — a valley that cannot stand cannot reap (decrees the grain policy `release`). ② They may buy it at the market price (decrees `market`). ③ The stores are the crown's, and the realm is on the ration (decrees `ration`). Each decree rides by courier, and pays the LAWS screen's price.

### C0-08 · The Weavers' Charter — `chapter · template`
**Trigger:** chained from C0-07, Cassian at liberty. **Scene:** They come up the road in their own clothes and wait to be announced, which is new. The petition is a yard of parchment carrying two hundred and eleven marks — signatures, thumbprints, and a great many careful crosses — and it asks for something duller and more dangerous than bread: a charter. Let the millers and weavers of the Louthton hold their pooled grain as a chartered guild, under the crown's seal, with a warehouse and a book anyone may read. Granting it fixes the valley's trade in a season. It also says, in front of the whole court and in writing, that your brother could not keep the valley fed.

**Choices:** ① Grant the charter — fifteen hundred gold for the guild's warehouse. ② A charter, and a tenth of it to the crown. ③ Refuse — they are a society, not a guild.

### C0-08S · The Prisoner — `chapter · template`
**Trigger:** chained from C0-07, Cassian held. **Scene:** They bring the petition anyway, and it is a yard of parchment with two hundred and eleven marks on it, and the man who would have carried it is in your cells writing names on cheap paper with the sheets stacked at his knee. Not a confession — a list of every household in the valley the Brotherhood fed, with what each was owed, so that if he does not come out somebody else can settle the accounts. The Chaplain has been to see him twice and will not say what was said. The charter is still the question. It is simply being asked through a grate.

**Choices:** ① Release him and grant the charter — fifteen hundred gold for the guild's warehouse. ② Grant nothing; he stays where he is. ③ Try him for sedition (where justice is decreed at 4 or harsher: *the law is already written*, no legitimacy lost and dearer with the people).

### C0-09 · The Northern Betrothal — `chapter · template`
**Trigger:** chained from the charter. **Scene:** Envoy Petra Kolev arrives with a treaty, a compliment and a coffer. Her queen offers a grain accord, two thousand five hundred gold as a marriage portion, and a match for your cousin Ysolde — a small northern lordship, a mild husband, a long road. It is a good offer and it is meant to be. The seal on the accord is a silver sickle on red, and if you have read the valley's ledger you have seen that seal before, at the foot of every tally of grain that left your kingdom in the dark.

**Choices:** ① Accept the match and the coffer (dearer to her, and remembered, if she was asked about the ledger first); she leaves the court for the north. ② Refuse — she is not a coin. ③ Take the treaty, and name the sickle at the foot of the tallies.

### C0-10 · The Withheld Grain — `chapter · template`
**Trigger:** chained from C0-09, only while the Duke holds the keys. **Scene:** The autumn carts do not come. They are loaded, they are standing in the road outside the valley castle with the oxen unharnessed and the drivers sitting in the shade, and the spearmen at the gate are in the Warden's livery, not yours. The message that comes up instead of the grain is courteous. The valley is anxious about the winter, it says; the Warden judges it prudent to hold the tax grain where it is until the crown has settled certain questions about how the valley is to be governed. Nobody in your council will say the word out loud. The word is rebellion.

**Choices:** ① The Marshal rides — three thousand gold, and the carts move. ② Treat with him — two and a half thousand gold to make the road open again. ③ Send a fair copy of the ledger to every lord in the valley.

### C0-11H · Harvest Day — `chapter · template`
**Trigger:** chained, the harvest, the valley fed through the gap. **Scene:** The carts are coming in heavy, and the bond will be read against the year in the second month of winter. The long table is cleared for the tallies of the four figures your brother made the council write down in the summer: the crown's purse, the crown's stores, the temper of the valley and the state of the people in it. Out in the Louthton they are cutting from first light with every hand that can hold a sickle, which is the difference the stores made and everybody at this table knows it. The Steward has been at the figures since before dawn and reads without looking up, the way she reads everything.

**Choices:** ① Read it out — every column. ② Walk the fields first; the figures will keep. ③ Let the Steward read it to the council without me.

### C0-11T · Harvest Day — `chapter · template`
**Trigger:** chained, the harvest, the valley left to its own gap. **Scene:** There are not many carts, and the bond will be read against the year in the second month of winter. The long table is cleared for the tallies of the four figures your brother made the council write down in the summer: the crown's purse, the crown's stores, the temper of the valley and the state of the people in it. Out in the Louthton the wheat stood a week longer than it should have because there were not enough hands upright to cut it, and a field left standing in October is worth nothing to anybody. The Steward has been at the figures since before dawn and reads without looking up, the way she reads everything.

**Choices:** ① Read it out — every column. ② Walk the fields first; the figures will keep. ③ Let the Steward read it to the council without me.

### C0-11HK · Harvest Day, Counted Late — `chapter · template`
**Trigger:** chained from C0-10, the carts held, the valley fed through the gap. **Scene:** The carts that stood in the valley road are in at last, and snow has come down behind them. The long table is cleared for the tallies of the four figures your brother made the council write down in the summer: the crown's purse, the crown's stores, the temper of the valley and the state of the people in it. It is a heavy count: in the Louthton they cut from first light with every hand that could hold a sickle, which is the difference the stores made and everybody at this table knows it. The bond is not read off today's tallies; it is read in the second month of winter, against the figures as that month opens. The Steward has been at the columns since before dawn and reads without looking up, the way she reads everything.

**Choices:** ① Read it out — every column. ② Ride the valley road first; the figures will keep. ③ Let the Steward read it to the council without me.

### C0-11TK · Harvest Day, Counted Late — `chapter · template`
**Trigger:** chained from C0-10, the carts held, the valley left to its own gap. **Scene:** The carts that stood in the valley road are in at last, and snow has come down behind them. The long table is cleared for the tallies of the four figures your brother made the council write down in the summer: the crown's purse, the crown's stores, the temper of the valley and the state of the people in it. It is a thin count: in the Louthton the wheat stood a week longer than it should have because there were not enough hands upright to cut it, and what was left standing is under the snow now. The bond is not read off today's tallies; it is read in the second month of winter, against the figures as that month opens. The Steward has been at the columns since before dawn and reads without looking up, the way she reads everything.

**Choices:** ① Read it out — every column. ② Ride the valley road first; the figures will keep. ③ Let the Steward read it to the council without me.

### C0-12 · The Last Reckoning — `chapter · template`
**Trigger:** chained from C0-11, the second month of winter on every road. **Scene:** Your brother comes to you privately, which he has not done since you were boys. There is one candle on the table between you, and his hand with the ring on it lies beside it, not quite still. He does not deny the arithmetic, whether or not you have ever read it. He says — and this is the part you will remember — that he took the valley's grain because somebody had to feed the valley through your father's war, that he sold it because coin keeps and grain does not, and that if that book is ever put on the council table you will be right — and his son, who is seventeen and standing in the corridor outside, will inherit the grudge along with nothing else.

**Choices:** ① Put it on the table in the morning (the Chancellor is gone before it gets there). ② Settle it between us — fifteen hundred gold and his resignation. ③ There is nothing left to settle.

### C0-12P · The Last Reckoning — `chapter · template`
**Trigger:** chained from C0-11, the book already known: read to the council (C0-05) or sent round the valley (C0-10). **Scene:** The harvest is counted, and so are the Chancellor's days. His boxes stand packed at the foot of the back stair, and when this evening's business is done he goes with them. Your brother comes to you privately, which he has not done since you were boys. There is one candle on the table between you and the book beside it, shut, because neither of you needs to open it. He says that he took the valley's grain because somebody had to feed the valley through your father's war, and that he sold it because coin keeps and grain does not. He does not ask for your silence; there is nobody left to keep it from. He asks what you mean to do with him. His son, who is seventeen, is standing in the corridor outside, where he can hear the answer.

**Choices:** ① You will answer for it before the council. ② Resign, and keep your lands. ③ Say nothing. No silver is offered, for there is nothing left to hush. Whatever the king answers, the Chancellor has lost his seat.

### C0-13 · A Just Beginning — `chapter · template`
**Trigger:** ending, the bond kept and the ledger shown. **Scene:** The book goes down the long table hand to hand and nobody speaks. The Warden sits very straight while it passes him, and when it reaches the end of the table he takes off the chain of his office and sets it on the oak himself, which spares everyone the guards. Aldwin Reeve's chair is empty already. In the valley they toll the mill bells for an hour and nobody can say who started it. By the door, half in the shadow of a pillar, your brother's son watches you with a still, cold, careful face, and says nothing at all, and remembers everything.

**Choices:** ① The reign goes on.

### C0-13K · A Just Beginning — `chapter · template`
**Trigger:** ending, the bond kept and the ledger shown, the crown already holding the keys. **Scene:** The book goes down the long table hand to hand and nobody speaks. Your brother sits very straight while it passes him. He has no chain of office to take off; the granaries have answered to the crown since the summer. What he has left is a chair at this table, and when the book reaches the end of it he stands up, lifts the chair, and sets it against the wall himself, which spares everyone the guards. Aldwin Reeve's chair is empty already. In the valley they toll the mill bells for an hour and nobody can say who started it. By the door, half in the shadow of a pillar, your brother's son watches you with a still, cold, careful face, and says nothing at all, and remembers everything.

**Choices:** ① The reign goes on.

### C0-14 · The Compromising King — `chapter · template`
**Trigger:** ending, the bond kept, the truth buried. **Scene:** It is done quietly and it is done well. Your brother retires to his estates in good health and better standing, the valley is fed, the accounts balance, and the winter passes without a single hard word. In the last week of it a woman from the Louthton comes up with the guild's book to be sealed, and Cassian walks in behind her, and he looks at you for a long moment across an almost empty hall before he asks the only question he has ever asked you: whether the men who did it are still in the room. You seal the book. He thanks you for the book.

**Choices:** ① The reign goes on.

### C0-14P · The Compromising King — `chapter · template`
**Trigger:** ending, the bond kept, the book known and Tomas let go. **Scene:** Everyone in the hall knows, and by midwinter everyone in the hall has agreed to have forgotten. Your brother goes home to his estates with his lands and his health, and the men who heard the figures ride out with him as far as the bridge and ask after his horses. Nobody says the word grain to him, or to you. In the last week of the winter a woman from the Louthton comes up with the guild's book to be sealed, and Cassian walks in behind her. He looks down the long table from face to face, taking his time, and he does not ask his question, because he can see that they have all been asked already. You seal the book. He thanks you for the book.

**Choices:** ① The reign goes on.

### C0-14L · The Compromising King — `chapter · template`
**Trigger:** ending, the bond kept, no charter granted. Wins over C0-14P. **Scene:** Your brother goes home to his estates before the roads close, in good health, and the accounts balance, and the winter passes without a single hard word. In the last week of it a woman from the Louthton comes up alone. She is the widow who keeps the Brotherhood's list: every household they fed, and what each is owed. It came up to the crown with the petition in the autumn, and the petition was answered, and the list was never sent back. She does not ask about the charter. She asks for the list. You have it found and brought to her, and she counts the pages standing up, in an almost empty hall, before she thanks you for it.

**Choices:** ① The reign goes on.

### C0-14LH · The Compromising King — `chapter · template`
**Trigger:** ending, the bond kept, no charter granted, Cassian held. **Scene:** Your brother goes home to his estates before the roads close, in good health, and the accounts balance, and the winter passes without a single hard word. In the last week of it a woman from the Louthton comes up alone. She is the widow who keeps the Brotherhood's accounts, and she has come for the list that Cassian wrote in your cells: every household they fed, and what each is owed. You have it found and brought to her, and she counts the pages standing up, in an almost empty hall. Then she asks for Cassian. She does not raise her voice, and she does not say in what condition she expects to find him. You tell her that the crown has not finished with him. She thanks you for the list.

**Choices:** ① The reign goes on.

### C0-15 · The Iron Crown — `chapter · template`
**Trigger:** ending, the bond kept from behind a line of spears. **Scene:** The purse is full and the stores are full, and nobody at the table reads out the other two figures. The mills are rebuilt in stone at the crown's expense, the tax grain comes in on the day it is due, and the valley is as quiet as a church. Your column rides through Wickleby in the spring and not one door opens; a child watches it from behind a half-shut shutter and is pulled back by the shoulder. On the wall of the rebuilt counting-house somebody has scratched out the bound sheaf, and beside it, low down where a man would have to kneel to cut it, somebody else has scratched a new one.

**Choices:** ① The reign goes on.

### C0-15P · The Iron Crown — `chapter · template`
**Trigger:** ending, the bond kept from behind a line of spears, the book on the council table. **Scene:** The purse is full and the stores are full, and so the book is heard. It goes down the long table hand to hand, and your brother sits through it with his hands folded, and when it is done he asks, quite courteously, which of the two of you burned the mills. Nobody finds an answer, and nobody asks for the book again. The mills are rebuilt in stone at the crown's expense, the tax grain comes in on the day it is due, and the valley is as quiet as a church. Your column rides through Wickleby in the spring and not one door opens; a child watches it from behind a half-shut shutter and is pulled back by the shoulder. On the wall of the rebuilt counting-house somebody has scratched out the bound sheaf, and beside it, low down where a man would have to kneel to cut it, somebody else has scratched a new one.

**Choices:** ① The reign goes on.

### C0-16 · The Empty Winter — `chapter · template`
**Trigger:** ending, the bond broken. **Scene:** The bond was four figures and you are short. It is not a catastrophe and nobody says a word about it, which is worse: the council simply stops bringing you things. In the last week of the year three riders go out from your brother's town house in the snow under lantern light, each with a different lord's colours on the saddle cloth, and an upper window stays lit long after the horses are gone. Malvern, who can no longer come down to the hall, sends word that you should sleep in the keep this winter and not the lodge.

**Choices:** ① The reign goes on.

### C0-16P · The Empty Winter — `chapter · template`
**Trigger:** ending, the bond broken, the book on the council table. **Scene:** The book goes down the long table, and then the four figures go down after it, and the council looks longer at the figures. A king who could keep his own count, somebody says at the far end, might be let to judge another man's. Your brother is not made to answer. The judgment is put off until the thaw, which is how a council says no, and after that they simply stop bringing you things. In the last week of the year three riders go out from his town house in the snow under lantern light, each with a different lord's colours on the saddle cloth, and an upper window stays lit long after the horses are gone. Malvern, who can no longer come down to the hall, sends word that you should sleep in the keep this winter and not the lodge.

**Choices:** ① The reign goes on.

## Act II · The Rising Wind

The endings close the act and not the chain. The next council sits in month 13, the first of the new year.

### C0-20J · The New Year's Council — `chapter · template`
**Trigger:** chained from the ending, month 13: the act closed on A Just Beginning. **Scene:** The new year opens with a council, and the table is emptier than it was. Aldwin Reeve's chair is empty. Your brother holds no office now; he has sent his good wishes in a clerk's hand, and has not come. The lords who have come sit straighter than they did last spring, because they have all seen what this king will do to his own blood. Malvern gets halfway through the greeting on one breath and has to wait for another. Then the side door opens and Queen Victoria walks in, with the Weighhouse's reckoning of the year under her arm. She has never come to a council before, and she does not ask to sit. Her house has read about the winter, she says, and it finds the crown a better risk than it was. Then she looks along the table, politely, as one looks for a chair.

**Choices:** ① Set a chair for the Queen (the Queen +12, the Steward +5, Lady Corina −5; Nora holds it against her). ② The table stays as my father left it (the Queen −8, legitimacy +1). ③ Write to my brother's son (the Duke +6, legitimacy −1).

### C0-20JN · The New Year's Council — `chapter · template`
**Trigger:** chained from the ending, month 13: the act closed on A Just Beginning, and Ysolde was sent north. **Scene:** The new year opens with a council, and the table is emptier than it was. Aldwin Reeve's chair is empty. Your brother holds no office now; he has sent his good wishes in a clerk's hand, and has not come. Lady Ysolde's place is empty, down at the end where she used to listen and say nothing. She writes from the north, short letters, and they come to you already opened. The lords who have come sit straighter than they did last spring, because they have all seen what this king will do to his own blood. Malvern gets halfway through the greeting on one breath and has to wait for another. Then the side door opens and Queen Victoria walks in, with the Weighhouse's reckoning of the year under her arm. She has never come to a council before, and she does not ask to sit. Her house has read about the winter, she says, and it finds the crown a better risk than it was. Then she looks along the table, politely, as one looks for a chair.

**Choices:** ① Set a chair for the Queen (the Queen +12, the Steward +5, Lady Corina −5; Nora holds it against her). ② The table stays as my father left it (the Queen −8, legitimacy +1). ③ Write to my brother's son (the Duke +6, legitimacy −1).

### C0-20C · The New Year's Council — `chapter · template`
**Trigger:** chained from the ending, month 13: the act closed on The Compromising King. **Scene:** The new year opens with a council, and it is a civil one. The accounts balance. Your brother is on his estates in good health, and three of the lords at this table have been to wish him a good year before they came to wish you one; the mud on their boots is the wrong colour. Nobody mentions it. This council learned over the winter how a thing is not mentioned, and it does it very well. Malvern has fallen asleep with the pen in his hand, and nobody mentions that either. Then the side door opens and Queen Victoria walks in, with the Weighhouse's reckoning of the year under her arm. She has never come to a council before, and she does not ask to sit. A house that lends money, she says, likes to know which table it is lending to, and this winter the realm has seemed to have two.

**Choices:** ① Set a chair for the Queen (the Queen +12, the Steward +5, Lady Corina −5; Nora holds it against her). ② The table stays as my father left it (the Queen −8, legitimacy +1). ③ Send my brother a New Year's gift, and a man to count his guests (300 gold).

### C0-20CN · The New Year's Council — `chapter · template`
**Trigger:** chained from the ending, month 13: the act closed on The Compromising King, and Ysolde was sent north. **Scene:** The new year opens with a council, and it is a civil one. The accounts balance. Your brother is on his estates in good health, and three of the lords at this table have been to wish him a good year before they came to wish you one; the mud on their boots is the wrong colour. Nobody mentions it. This council learned over the winter how a thing is not mentioned, and it does it very well. Malvern has fallen asleep with the pen in his hand, and nobody mentions that either. Lady Ysolde's place is empty, down at the end where she used to listen and say nothing. She writes from the north, short letters, and they come to you already opened. Then the side door opens and Queen Victoria walks in, with the Weighhouse's reckoning of the year under her arm. She has never come to a council before, and she does not ask to sit. A house that lends money, she says, likes to know which table it is lending to, and this winter the realm has seemed to have two.

**Choices:** ① Set a chair for the Queen (the Queen +12, the Steward +5, Lady Corina −5; Nora holds it against her). ② The table stays as my father left it (the Queen −8, legitimacy +1). ③ Send my brother a New Year's gift, and a man to count his guests (300 gold).

### C0-20I · The New Year's Council — `chapter · template`
**Trigger:** chained from the ending, month 13: the act closed on The Iron Crown. **Scene:** The new year opens with a council, and everybody is punctual. The Marshal has the valley's report, and it is one word long. Quiet, he reads, and then, being an honest man, he turns the page over to see whether there is any more. On the stair up to this room somebody has scratched a sheaf into the wall, low down. The servants scoured it off last night, and this morning it was there again. It was Malvern who found it, because he can no longer climb that stair without stopping, and that is where he stops. Then the side door opens and Queen Victoria walks in, with the Weighhouse's reckoning of the year under her arm. She has never come to a council before, and she does not ask to sit. Her house has lent to quiet kingdoms before, she says, and it has always asked them for a little more.

**Choices:** ① Set a chair for the Queen (the Queen +12, the Steward +5, Lady Corina −5; Nora holds it against her). ② The table stays as my father left it (the Queen −8, legitimacy +1). ③ Bring the column home from the valley (contentment up, unrest up a little, the Marshal −5).

### C0-20IN · The New Year's Council — `chapter · template`
**Trigger:** chained from the ending, month 13: the act closed on The Iron Crown, and Ysolde was sent north. **Scene:** The new year opens with a council, and everybody is punctual. The Marshal has the valley's report, and it is one word long. Quiet, he reads, and then, being an honest man, he turns the page over to see whether there is any more. On the stair up to this room somebody has scratched a sheaf into the wall, low down. The servants scoured it off last night, and this morning it was there again. It was Malvern who found it, because he can no longer climb that stair without stopping, and that is where he stops. Lady Ysolde's place is empty, down at the end where she used to listen and say nothing. She writes from the north, short letters, and they come to you already opened. Then the side door opens and Queen Victoria walks in, with the Weighhouse's reckoning of the year under her arm. She has never come to a council before, and she does not ask to sit. Her house has lent to quiet kingdoms before, she says, and it has always asked them for a little more.

**Choices:** ① Set a chair for the Queen (the Queen +12, the Steward +5, Lady Corina −5; Nora holds it against her). ② The table stays as my father left it (the Queen −8, legitimacy +1). ③ Bring the column home from the valley (contentment up, unrest up a little, the Marshal −5).

### C0-20W · The New Year's Council — `chapter · template`
**Trigger:** chained from the ending, month 13: the act closed on The Empty Winter. **Scene:** The new year opens with a council, and nobody has brought you anything to decide. The four figures your brother made them write down are not mentioned. Lady Corina wishes you a good year, and so does Lord Edgar, who has not agreed with her about anything since their fathers quarrelled over a meadow, and they do it in very nearly the same words. Malvern has been carried down in a chair by two footmen, against his physician's orders, and he watches the pair of them over his furs and does not blink. Then the side door opens and Queen Victoria walks in, with the Weighhouse's reckoning of the year under her arm. She has never come to a council before, and she does not ask to sit. She asks what the crown means to do with the year. It is the first plain question anybody has put to you since the snow.

**Choices:** ① Set a chair for the Queen (the Queen +12, the Steward +5, Lady Corina −5; Nora holds it against her). ② The table stays as my father left it (the Queen −8, legitimacy +1). ③ Find out whose colours the three riders wore (400 gold).

### C0-20WN · The New Year's Council — `chapter · template`
**Trigger:** chained from the ending, month 13: the act closed on The Empty Winter, and Ysolde was sent north. **Scene:** The new year opens with a council, and nobody has brought you anything to decide. The four figures your brother made them write down are not mentioned. Lady Corina wishes you a good year, and so does Lord Edgar, who has not agreed with her about anything since their fathers quarrelled over a meadow, and they do it in very nearly the same words. Malvern has been carried down in a chair by two footmen, against his physician's orders, and he watches the pair of them over his furs and does not blink. Lady Ysolde's place is empty, down at the end where she used to listen and say nothing. She writes from the north, short letters, and they come to you already opened. Then the side door opens and Queen Victoria walks in, with the Weighhouse's reckoning of the year under her arm. She has never come to a council before, and she does not ask to sit. She asks what the crown means to do with the year. It is the first plain question anybody has put to you since the snow.

**Choices:** ① Set a chair for the Queen (the Queen +12, the Steward +5, Lady Corina −5; Nora holds it against her). ② The table stays as my father left it (the Queen −8, legitimacy +1). ③ Find out whose colours the three riders wore (400 gold).

### C0-20K · Who Paid for the Knife — `chapter · template`
**Trigger:** the same council, behind C0-20, where the hunt was paid for (C0-04A ①) and the Chancellor still sits. **Scene:** Quill stays when the others go. You paid him once to look for a man instead of hanging a few, and it has taken him ten months. The knife was bought in the capital, he says, by a clerk, and the clerk was paid out of a counting-house. He lays one sheet on the oak and turns it round so that you can read it. The counting-house is the Chancellor's. The ledger was coming to you in a preacher's coat, and it was his hand in the ledger, and he would have given a good deal for it not to arrive. Quill has the clerk, and he has the receipt, because a man who has kept accounts all his life cannot help keeping that one. An hour ago Aldwin Reeve wished you a good year across this table. His cup is still on it.

**Choices:** ① Take him from his chair tonight (he leaves the court for a cell and his seat is vacant; legitimacy +2, the Duke −8). ② Lock it away; he keeps his chair (the king holds the proof; the Spymaster −4).

### C0-20KC · Who Paid for the Knife — `chapter · template`
**Trigger:** the same council, behind C0-20, where the hunt was paid for (C0-04A ①) and the Chancellor has left the court. **Scene:** Quill stays when the others go, and asks you to come down some stairs with him. You paid him once to look for a man instead of hanging a few, and it has taken him ten months. The knife was bought in the capital, he says, by a clerk, and the clerk was paid out of Aldwin Reeve's counting-house, and a week ago Quill's people took Aldwin Reeve off a ferry on the river road. He is in the last cell. He has asked for a better candle. He does not trouble to deny it: the ledger was coming to you in a preacher's coat, it was his hand in the ledger, and any man would have done as much for his own handwriting. Quill asks him who else knew. It is the first question he takes any care over. Nobody knew beforehand, he says, and then he asks for some water.

**Choices:** ① The council will hear it from his own mouth (legitimacy +2, the Duke −6). ② I have heard it; shut the door (the Spymaster +4).

### C0-21 · The Muster in the West — `chapter · template`
**Trigger:** chained from C0-20 or Quill's answer, month 14; the king never saw the riders' silver. **Scene:** Quill lays five ribbons side by side on the oak. Each is a colour his people have counted over tents beyond the western march: five regiments, foot and bows and horse, and bakers with them. You do not take bakers on a raid, the Marshal says. What came over the border last summer was a hand put into a purse to feel the weight of it, and this is the man coming back. Warchief Osric has sent for all of them and he is feeding them, and Quill does not expect them before the harvest is in, because an army that size waits for somebody else's harvest. He has one thing more, and he likes it less. The riders who came last summer had been paid, and not in cattle, which is how a warchief pays. They were paid in foreign silver, all of it new, with no mint's mark. He would like to know whose it was.

**Choices:** ① Scouts to the west (500 gold; the king is surer of the muster than Quill is; the Spymaster +4). ② Ask Envoy Kolev what her queen knows (Petra −8, the Spymaster −4, legitimacy +1). ③ Drill the regiments (1,200 gold, army quality +5, the Marshal +5, contentment −2). ④ Write the articles of war: decrees `obey_command`, `no_havoc` and `wear_badges` (the Marshal +3). Every answer teaches the king `fact_raider_muster`.

### C0-21S · The Muster in the West — `chapter · template`
**Trigger:** as C0-21, where the king saw the saddlebag turned out (`foray_silver_seen`, W-02T). **Scene:** Quill lays five ribbons side by side on the oak. Each is a colour his people have counted over tents beyond the western march: five regiments, foot and bows and horse, and bakers with them. You do not take bakers on a raid, the Marshal says. What came over the border last summer was a hand put into a purse to feel the weight of it, and this is the man coming back. Warchief Osric has sent for all of them and he is feeding them, and Quill does not expect them before the harvest is in, because an army that size waits for somebody else's harvest. He has one thing more, but the Marshal is there before him, and puts a coin down at the end of the row of ribbons. You do not need to pick it up. You have seen forty like it on this table: foreign silver, all of it new, with no mint's mark. That is what the riders were paid in, Quill says, and not in cattle, which is how a warchief pays. Somebody has spent a great deal on this and would sooner not put a name to it.

**Choices:** the four of C0-21; the envoy is shown the coin.

### C0-22 · The Princess Comes Home — `chapter · template`
**Trigger:** chained from C0-21, month 15. **Scene:** She comes in by the stable door with the road still on her, in the colours of her mother's house and not in yours, and half the war council is on its feet before it has decided to be. Princess Nora is nineteen and has been four years with the army, and she looks at the map before she looks at anybody. Your brother, called up with the other lords who owe the crown men, admires her boots. The Queen says that she is welcome home, and Nora thanks her and calls her my lady. Malvern, who has had himself carried down for this, studies the table. When the rest have gone she stays, and what she asks about is not the war. She asks why Malvern never meets her eyes. He has not done it since she was thirteen, she says, the winter that Elene O-kala died of a fever at Dunsbury; she remembers who looked at her that winter and who did not. It is the first time in years that she has said her mother's name to you. You have no answer. She nods, as if that were one, and pulls her gloves on again, and asks which command you mean to give her.

**Choices:** ① The west: when they come, its regiments are yours (`nora_west`; Nora +15, the Marshal +4, the Duke −8, Lord Edgar −4). ② The place beside mine; you are my heir (`nora_heir`; legitimacy +3, Nora −8, the Duke −10, the Queen −4). ③ The one you have earned: go back to it (`nora_ranks`; Nora −4, the Marshal +5, the Duke +4).

### C0-22W · Forty Pounds of Wax — `chapter · template`
**Trigger:** chained from every answer to C0-22, month 17. The first of two small matters that the past has left in the chests (`docs/design/REALM_HISTORY.md` §6). **Scene:** The Steward is reading you the half-year's payments, which is dull work, and she does it quickly. Then she stops, with her finger on a line. To the monastery, wax, forty pounds, as always, it says. It falls due at midsummer and it comes to twenty gold, she tells you, and she has paid it every year since she had the books, and she would like to know what it is. There are seventeen monasteries in your realm. The line does not say which. The carter knows the road, and his father drove it before him, and all that either of them was ever told is to go round to the kitchen door. So this year she has had the old books brought up from under the stairs, to find where it begins. It does not begin. The oldest that she has is thirty years old, and it says as always, too. It is not the money, she says. She asks whether it is still to be paid.

**Choices:** ① Pay it, as always (20 gold; `wax_paid`; the Chaplain +2). ② Strike it out (`wax_stopped`; the Steward +3, the Chaplain −3). ③ Pay it, and send somebody with the cart (20 gold; `wax_asked`; the Steward +4). Nobody finds out what it is for.

### C0-22E · The Empty Place — `chapter · template`
**Trigger:** the same council, behind C0-22W. **Scene:** With the old books the clerks have carried up something that is not a book. It is a roll as long as a man's arm, in a linen bag, and the Steward has the string off before she sees what it is, and then she does not quite like to put it on again. It is the deed by which the last king before your father put off his crown. Everybody knows what it says. You have never seen it unrolled. Having no child, and under no constraint, says a line near the top, in a good plain hand, and along the foot hang the seals of the great houses, a whole row of them, red and green and brown. Nora has come up from the mustering field to talk about boots. She does not read the words. She goes along the seals as a soldier goes along banners, and near the end she puts a finger down. There is a slit there for a cord, and a name written small above it, and no cord, and no seal. The name is O-kala. So it is true, she says. Her grandmother told her once that O-kala had not sealed. She asked why, and her grandmother asked her whether she was eating enough.

**Choices:** ① Write to O-kala, and ask them (`seal_asked`; Nora +4). ② Nora, you are O-kala's daughter: seal it for them (`seal_offered`; Nora +2). ③ Put it back in its bag (`seal_left`; Nora −3). The place stays empty, whatever the answer.

### C0-23 · The Formal Petition — `chapter · template`
**Trigger:** the first council in or after month 16 at which Tomas's faction stands at petition (`c0_br_petition`), the tax decreed at four or more. **Scene:** The paper has been read aloud at a number of dinner tables before it reaches yours. Your brother has not brought it himself; he mentions that it exists, and a clerk comes in with it on a cushion. Lady Corina wrote it. You can tell, because there is not an ill-tempered word in it from one end to the other. The lords of {player_realm}, it says, ask their king to bring the tax down to three. They ask it as loyal men, for the sake of their people, whom they have not consulted. There are two seals at the foot of it, Ashvale's and Harrow's, and they have been set as far apart as the sheet allows. Lord Edgar says that he does not care for writing, but he has signed it. It is only a petition, your brother says, and he says it very pleasantly. It is what one sends first.
**Choices:** ① Decree a tax of three (`petition_granted`; the faction's commitment −30, Lady Corina +8, Lord Edgar +6, legitimacy −3). ② Give Lord Edgar the meadow Harrow and Ashvale quarrel over (`petition_split`; Edgar's commitment −35, Edgar +12, Lady Corina −8, and she holds it against him). ③ Refuse (`petition_refused`; the faction's commitment +15, Lady Corina −6, Lord Edgar −6, legitimacy +3). Whatever the answer, both are open members of the faction from now on.

### C0-23C · The Formal Petition — `chapter · template`
**Trigger:** the first council in or after month 16 at which Tomas's faction stands at petition (`c0_br_petition`), the tax at three or less and the Church not endowed. **Scene:** The paper has been read aloud at a number of dinner tables before it reaches yours. Your brother has not brought it himself; he mentions that it exists, and a clerk comes in with it on a cushion. Lady Corina wrote it. You can tell, because there is not an ill-tempered word in it from one end to the other. The tax is already as low as they could decently ask for, so they have thought of something else. The lords of {player_realm} ask their king to endow the Church, out of the crown's own purse. A good many of them have second sons. There are two seals at the foot of it, Ashvale's and Harrow's, and they have been set as far apart as the sheet allows. Lord Edgar says that he does not care for writing, but he has signed it. It is only a petition, your brother says, and he says it very pleasantly. It is what one sends first.
**Choices:** ① Decree the Church's endowment (`petition_granted`; the faction's commitment −30, Lady Corina +8, Lord Edgar +6, legitimacy −3). ② Give Lord Edgar the meadow Harrow and Ashvale quarrel over (`petition_split`; Edgar's commitment −35, Edgar +12, Lady Corina −8, and she holds it against him). ③ Refuse (`petition_refused`; the faction's commitment +15, Lady Corina −6, Lord Edgar −6, legitimacy +3). Whatever the answer, both are open members of the faction from now on.

### C0-23P · The Formal Petition — `chapter · template`
**Trigger:** the first council in or after month 16 at which Tomas's faction stands at petition (`c0_br_petition`), the tax at three or less and the Church endowed. **Scene:** The paper has been read aloud at a number of dinner tables before it reaches yours. Your brother has not brought it himself; he mentions that it exists, and a clerk comes in with it on a cushion. Lady Corina wrote it. You can tell, because there is not an ill-tempered word in it from one end to the other. It asks for nothing that they do not have. The tax is low, and the Church has its endowment, and the lords of {player_realm} are grateful for both. They would only like to have it in writing, in their king's own hand, that neither will ever be taken back. There are two seals at the foot of it, Ashvale's and Harrow's, and they have been set as far apart as the sheet allows. Lord Edgar says that he does not care for writing, but he has signed it. It is only a petition, your brother says, and he says it very pleasantly. It is what one sends first.
**Choices:** ① Sign it; nothing is decreed (`petition_granted`; the faction's commitment −30, Lady Corina +8, Lord Edgar +6, legitimacy −3). ② Give Lord Edgar the meadow Harrow and Ashvale quarrel over (`petition_split`; Edgar's commitment −35, Edgar +12, Lady Corina −8, and she holds it against him). ③ Refuse (`petition_refused`; the faction's commitment +15, Lady Corina −6, Lord Edgar −6, legitimacy +3). Whatever the answer, both are open members of the faction from now on.

### C0-24 · Open Obstruction — `chapter · template`
**Trigger:** the first council in or after month 18 at which Tomas's faction stands at obstruction (`c0_br_obstruction`), no host of the second wave being in the realm. **Scene:** Nobody has refused you anything. {The_marshal} wants that understood before going any further. Sixty men were sent for from the lords' lands, to mend the road that the army would use, and sixty men set out in very good order. They have been standing for nine days at the wrong bridge, because the letter said the bridge, and did not say which. The dues are promised, half of them this month and the rest when the roads are better. Any decree that you care to send will be given every consideration. {The_marshal} has it all in writing, and lays the letters on the oak one beside another, and they are beautiful letters. Your brother says that he is shocked. He says it to each of you in turn, so that nobody is left out. The next time anybody comes over the border, says {the_marshal}, nobody is going to stop and ask which bridge.
**Choices:** ① Find places for them (`obstruction_bought`; 2,000 gold, the faction's commitment −15, Lady Corina +8, Lord Edgar +8, the Steward −5, legitimacy −3). ② Send the crown's officers into their halls (`crown_officers`; 800 gold; from then on the houses hold back no dues and lay no decree aside, whatever the faction's stage; its commitment +12, the Marshal +5, Lady Corina −8, Lord Edgar −8, legitimacy +2). ③ Say it to Tomas before the council (`obstruction_named`; the others' commitment −8, his +12, Tomas −10, legitimacy +4).

### C0-24W · Open Obstruction — `chapter · template`
**Trigger:** the first council in or after month 18 at which Tomas's faction stands at obstruction (`c0_br_obstruction`), a host of the second wave being in the realm. **Scene:** Nobody has refused you anything. {The_marshal} wants that understood before going any further. Sixty men were sent for from the lords' lands, to mend the road that the army would use, and sixty men set out in very good order. They have been standing for nine days at the wrong bridge, because the letter said the bridge, and did not say which. The dues are promised, half of them this month and the rest when the roads are better. Any decree that you care to send will be given every consideration. {The_marshal} has it all in writing, and lays the letters on the oak one beside another, and they are beautiful letters. Your brother says that he is shocked. He says it to each of you in turn, so that nobody is left out. There are spears in the country tonight, says {the_marshal}, and not one of them has stopped to ask which bridge.
**Choices:** ① Find places for them (`obstruction_bought`; 2,000 gold, the faction's commitment −15, Lady Corina +8, Lord Edgar +8, the Steward −5, legitimacy −3). ② Send the crown's officers into their halls (`crown_officers`; 800 gold; from then on the houses hold back no dues and lay no decree aside, whatever the faction's stage; its commitment +12, the Marshal +5, Lady Corina −8, Lord Edgar −8, legitimacy +2). ③ Say it to Tomas before the council (`obstruction_named`; the others' commitment −8, his +12, Tomas −10, legitimacy +4).

### C0-25 · The Hungry Gap Again — `chapter · template`
**Trigger:** chained from C0-22, month 18: the charter was refused, and Cassian is at liberty. **Scene:** The letter is in the same schoolroom hand. Last summer it asked for three hundred carts out of your stores, and in the autumn it asked for a charter, and was told that these people were a society and not a guild. This summer it asks for nothing. The wheat is standing and green, it says, and the gap has come round again, and the Brotherhood of the Sheaf will carry the valley through it: whoever has grain will put in, whoever has none will draw, and a widow will keep the list, as she did before. It tells you so that the crown's officers need not wonder about the carts. It is signed, which the others never were: Cassian, for the society. The Steward reads it twice. It is courteous, she says, and she can find no law against it, and if she wore a crown she would sooner be begged.

**Choices:** ① Open the stores (12,000 grain (600 carts), decrees the grain policy `release`; `gap_fed`). ② Send three hundred carts to the widow (6,000 grain (300 carts), Cassian +12; `gap_shared`). ③ Nobody gathers grain but the crown (the carts are taken, 1,500 grain (75 carts); decrees `ration`; `gap_shut`).

### C0-25G · The Hungry Gap Again — `chapter · template`
**Trigger:** chained from C0-22, month 18: the Louthton guild holds its charter. **Scene:** The wheat is standing and green, the gap has come round again, and this year it comes with a book. A woman from the Louthton sets it in front of the Steward, and Guildmaster Tessa Marden has walked over from the Guildhall with her to see that it is read properly. It is all there, who put in and who drew out, and it carries every household in the valley to within three weeks of the harvest, and then the columns stop. They did the sum right, the Steward says. It was the doors they counted wrong. Word went round last winter that there was a place on the Louthton where nobody was turned away, and people walked to it. The guild does not want alms. It wants to buy three hundred carts out of the crown's stores, at the autumn's price and not this month's, and it has brought the money: forty-five hundred gold, in a flour bag.

**Choices:** ① Open the stores to the valley and to whoever walked there (12,000 grain (600 carts), decrees `release`; `gap_fed`). ② Sell it to them (6,000 grain (300 carts) for 4,500 gold; `gap_shared`). ③ The warehouse is the crown's until the harvest (3,000 grain (150 carts) taken; decrees `ration`; `gap_shut`).

### C0-25L · The Hungry Gap Again — `chapter · template`
**Trigger:** chained from C0-22, month 18: Cassian is in the cells and was never tried. **Scene:** The Chaplain brings it up from the cells himself. The wheat is standing and green, the gap has come round again, and Cassian has written this summer's list. He had no letters to work from, and no book. He wrote it out of his head, lane by lane: every household in the valley that will run out of bread before the harvest, how many sit down at the table, and beside each name the day on which it will be bare. The Steward has had forty of the names looked into. He is right about thirty-nine, she says, and in the other house the old man had died. The first date on the list is Thursday. He has not asked to be let out, says the Chaplain, and he has not asked for anything else either. He only wants to know who is going to carry it.

**Choices:** ① The crown will carry it (12,000 grain (600 carts), decrees `release`; `gap_fed`). ② Let him out to carry it himself (he is let go; 6,000 grain (300 carts), legitimacy −2; `gap_shared`). ③ The list stays here, and so does he (decrees `ration`; `gap_shut`).

### C0-25M · The Hungry Gap Again — `chapter · template`
**Trigger:** chained from C0-22, month 18: Cassian was tried for sedition. **Scene:** It began with one pair of shoes. Somebody left them at the gate of the keep on a Monday, side by side, toes to the wall, and the guard took them for a drunkard's. By Friday there were two hundred pairs, and nobody had seen them come. The wheat is standing and green and the gap has come round again, and nobody from the Louthton has written to you about it, because the crown has shown them what it does with a man who asks. They are walking barefoot to the fields and to church, the Chaplain says, the old women too, in the hungriest weeks of the year, until you let go of the man you tried. They do not shout. Cassian cannot see the gate from his cell. He has asked twice why it is so quiet, and nobody has liked to tell him.

**Choices:** ① Open the stores, and leave the shoes (12,000 grain (600 carts), decrees `release`; `gap_fed`). ② Pardon him, and let him carry the bread (he is let go; 6,000 grain (300 carts), legitimacy −2; `gap_shared`). ③ Clear the gate, and write a harder law (decrees `justice_severity` 4; `gap_shut`); where justice is decreed at 4 or harsher already: *the law is hard enough*, quieter and dearer with the people.

### C0-25U · The Hungry Gap Again — `chapter · template`
**Trigger:** chained from C0-22, month 18: the act closed on The Iron Crown. Wins over C0-25G. **Scene:** No letter has come. The wheat is standing and green and the gap has come round again, and by the Steward's reckoning the valley ran out of bread three weeks ago, and nobody has asked, and nobody has stolen, and nobody has died. She does not like a sum that comes out better than it should. Quill waits until she has finished. There is a chapel at Mandford, he says, with a cellar under it that nobody will admit to, and sacks in the cellar. One household comes for one every night, and no two households ever meet. On the underside of the trapdoor, where a man would have to be on the ladder to see it, somebody has cut a sheaf. He has found eleven such cellars. He has not touched them. He thought that you would want to be asked.

**Choices:** ① Open the stores, and ask nothing about the cellars (12,000 grain (600 carts), decrees `release`; `gap_fed`). ② Leave three hundred carts by the chapel (6,000 grain (300 carts), Cassian +15, legitimacy −1; `gap_shared`). ③ Open the cellars, all eleven, in one night (2,500 grain (125 carts) taken; decrees `ration`; `gap_shut`).

### C0-26 · Sermons in the Market Towns — `chapter · template`
**Trigger:** chained from C0-25, month 19, where unrest is above 30 or contentment below 35 once the gap is answered, and Cassian is at liberty. **Scene:** It is not the mill yards now, it is the market towns. Cassian the Barefoot takes one a day, and by the time the bailiffs have written to say that he is coming he has been. He stands on the steps of the market cross, where the people who sell grain and the people who cannot buy it have to look at one another, and he says one thing. God made the harvest, so who exactly does the crown think it is taxing? The stores may be open or they may be shut, he says; he is not asking about the door, he is asking whose hand is on it. The Chaplain wants him arrested. A third of his own pews were empty on Sunday. Then, because he is an honest man, he adds that he had been to hear the fellow himself, at the back, with his hood up, and that it was a good sermon.

**Choices:** ① Arrest him (he is held; `sermons_stopped`; unrest up, contentment down). ② Let the Church answer him with bread (1,000 gold, decrees `church_policy` `endow`; `church_bread`). ③ Go and answer him yourself (legitimacy +3; `prophet_debated`). ④ Let him preach (`prophet_grievance`).

### C0-26H · Sermons in the Market Towns — `chapter · template`
**Trigger:** as C0-26, where Cassian is in the cells. **Scene:** Cassian has not left his cell, and he has preached in five market towns since Sunday. He writes it down, and somebody takes it out under the straw, and on market day whoever can read climbs the steps of the market cross, takes off their shoes, and reads it. It was a weaver in one town and an alewife in the next. It is always the same sermon. God made the harvest, so who exactly does the crown think it is taxing? The stores may be open or they may be shut, it says; the question is not about the door, it is about whose hand is on it. The Chaplain wants it stopped. A third of his own pews were empty on Sunday. The Marshal wants to know where a man in the cells gets so much paper. There is a silence, and then the Chaplain says that a prisoner has to have something to pray from.

**Choices:** ① Take up everyone who climbs the steps (`sermons_stopped`; unrest up, contentment down). ② Let the Church answer with bread (as C0-26). ③ Bring him up, and answer him at the market cross (he is let go; `prophet_debated`). ④ Let them read (`prophet_grievance`).

### C0-27 · The Queen's Counting-House — `chapter · template`
**Trigger:** chained from C0-25 (`c0_br_counting`), month 20, where the treasury was below 4,000 when C0-25 was answered; or in the place of C0-27W, where the king found the Queen in Tomas's faction and has bought her away, and the treasury is below 4,000 as it opens. **Scene:** Queen Victoria takes you across the square herself, after dark, with one lantern, to the house she was married out of. The head of her family has had a fire lit and gone to bed, which is his way of saying that he was never in the room. On the table there is a page of figures in her own neat hand. It is your chest, and it is right to the penny. The Steward looks at the page, and then at the fire. There will be an army to feed before the leaves are down, the Queen says, and you cannot feed it on that. Her family can. They would like the salt duty for six years, and they would like Guildmaster Marden to stop asking people what salt costs. She says it as she might read out somebody else's letter. She does not say what she would do in your place. She waits a moment, in case you should ask.
**Choices:** ① Take the money for the salt duty (`weighhouse_salt`; 5,000 gold, the Queen +4, Guildmaster Tessa −12, contentment −4, legitimacy −2). ② Borrow of the weavers (`guild_money`; 2,500 gold, Tessa +10, the Queen −6, legitimacy +1). ③ Ask the Queen what she would do (`queen_asked`; 800 gold, the Queen +14, the Steward +4, legitimacy +2).

### C0-27W · The Queen's Counting-House — `chapter · template`
**Trigger:** chained from C0-25 (`c0_br_counting`), month 20, where the act closed on The Empty Winter (`coup_pending`): the third rider was the Weighhouse's. **Scene:** Queen Victoria takes you across the square herself, after dark, with one lantern, to the house she was married out of. Nobody has lit a fire. She opens a day-book on the table, turns back to the last week of the year, and puts her finger under a line. Oats for one horse, ridden by night, it says; one saddle cloth, to be returned clean. There were three riders in the snow that week and three colours, and you have had most of a year to wonder about them. The third was ours, she says. She did not send him. She was told of it at breakfast, and since then she has dined at your brother's table on the strength of it, and the dinners have been very good. There will be an army to feed before the leaves are down, and her family is in some doubt about lending money to a king it may have to bury. She says this quite steadily. Then she closes the book, and keeps her hand on it.
**Choices:** ① Keep her on the king's side (`queen_husband`; she leaves Tomas's faction, 1,500 gold, the Queen +15, Tomas −4, legitimacy +2). ② Let her house lend (`queen_house`; 4,000 gold, and she stands with the faction openly; the Queen −8, legitimacy −2). ③ Both in secret (`queen_secret`; she leaves the faction and keeps her chair at Tomas's table; the Queen −3, the Spymaster −3).

### C0-27K · The Queen's Counting-House — `chapter · template`
**Trigger:** as C0-27W, where the king has seen the Queen in Tomas's faction before it opens: his Spymaster found her there. **Scene:** Queen Victoria takes you across the square herself, after dark, with one lantern, to the house she was married out of. Nobody has lit a fire. You know already whose table she dines at. You have said nothing about it, and you had supposed that she had not noticed. She opens a day-book on the table, turns back to the last week of the year, and puts her finger under a line. Oats for one horse, ridden by night, it says; one saddle cloth, to be returned clean. You have had the dinners, she says, so you had better have the horse. There were three riders in the snow that week and three colours, and the third was ours. She did not send him. She was told of it at breakfast, and the dinners came after. There will be an army to feed before the leaves are down, and her family is in some doubt about lending money to a king it may have to bury. She says this quite steadily. Then she closes the book, and keeps her hand on it.
**Choices:** as C0-27W.

### C0-30 · The Old Man's Last Night — `chapter · template`
**Trigger:** chained from every answer to C0-25, month 24. **Act III begins.** **Scene:** The Chaplain comes out of Malvern's study and leaves the door open behind him, which is how you know. You pull the chair up to the bed. You think that he means to leave you something, and so does he. Elene would have lived, he says. It was a fever, and she was mending. He sent the court physician down to Dunsbury with an order, and the physician stopped her medicine, and it took nine days. You were a prince with a war in the north and nothing to pay for it, and the Weighhouse had the money and a daughter, and you had a wife. He did it for the crown. He says it as he used to say the four figures, to see whether you have them by heart. You never knew; he took care that you never knew. Victoria does not know to this day. He could not look at the girl, afterwards. He does not ask you for anything, except whether somebody would open the window. Toward morning you notice that you have been listening for some time to a room with one person breathing in it.

**Choices:** Malvern dies, whatever is answered (`die`), and the king knows `fact_elene_death`. ① Tell Nora yourself (`nora_told`; Nora +8, but her tie to her father −15; her tie to the Queen +10). ② Let him take it with him (`malvern_secret_buried`; the king's health −5, the Chaplain −3). ③ Have it read out in the hall, and take back his honours (`malvern_shamed`; legitimacy −6, Nora +12, the Queen −10, Ser Dorian Malvern, who speaks for the house after him, −25; the court learns the fact).

### C0-31 · The Funeral — `chapter · template`
**Trigger:** chained from C0-30, month 25: the secret went with him (`malvern_secret_buried`). **Scene:** They bury Malvern with everything that he was owed. There are black horses, and the banner of his house, and behind the bier a page carries the chain that he wore on the day he set the crown on your head. The council has come. It stands a little apart from itself, you notice, every one of them alone. There was always an old man whom they all had to go past to get to you, and now there is not. Nora has come, in her mother's colours, and she throws in her handful of earth like the rest. Then she says to you, quite quietly, that she supposes she will never know now why he could not look at her. Your brother stands at the edge of the grave longer than anybody, for a man who could not stand him. The Chaplain shuts his book, and looks round to see who is going to speak.

**Choices:** ① Speak over him yourself (legitimacy +2, his house +6, the Duke −4). ② Ask your brother to say the words (the Duke +8, the Marshal −4, his house −4, legitimacy −1). ③ Take the council in to supper, and share out his work (400 gold; the Marshal, the Steward, the Chaplain and the Spymaster +3 each, the Duke −4).

### C0-31N · The Funeral — `chapter · template`
**Trigger:** chained from C0-30, month 25: the secret went with him (`malvern_secret_buried`), and Ysolde comes home from the north. **Scene:** They bury Malvern with everything that he was owed. There are black horses, and the banner of his house, and behind the bier a page carries the chain that he wore on the day he set the crown on your head. The council has come. It stands a little apart from itself, you notice, every one of them alone. There was always an old man whom they all had to go past to get to you, and now there is not. Nora has come, in her mother's colours, and she throws in her handful of earth like the rest. Then she says to you, quite quietly, that she supposes she will never know now why he could not look at her. Your brother stands at the edge of the grave longer than anybody, for a man who could not stand him. Lady Ysolde has come home for it, eleven days on the road, with a northern cloak over her black. Her husband writes that she may stay as long as she is needed; he is a mild man, she says, and it was a mild letter. The Chaplain shuts his book, and looks round to see who is going to speak.

**Choices:** as C0-31, and each answer brings Lady Ysolde back to the court (`return_court`).

### C0-31T · The Funeral — `chapter · template`
**Trigger:** chained from C0-30, month 25: Nora was told (`nora_told`). **Scene:** They bury Malvern with everything that he was owed. There are black horses, and the banner of his house, and behind the bier a page carries the chain that he wore on the day he set the crown on your head. The council has come. It stands a little apart from itself, you notice, every one of them alone. There was always an old man whom they all had to go past to get to you, and now there is not. Nora has come, in her mother's colours, and she does not throw in any earth. She looks at the box as if it might still answer. The court thinks that she is cold. You are the only one in the churchyard who knows what she is, or you think that you are. Your brother stands at the edge of the grave longer than anybody, for a man who could not stand him. The Chaplain shuts his book, and looks round to see who is going to speak.

**Choices:** ① Speak over him yourself (legitimacy +2, his house +6, the Duke −4; Nora −8). ② Ask your brother to say the words (the Duke +8, the Marshal −4, his house −4, legitimacy −1). ③ Take the council in to supper, and share out his work (400 gold; the Marshal, the Steward, the Chaplain and the Spymaster +3 each, the Duke −4).

### C0-31TN · The Funeral — `chapter · template`
**Trigger:** chained from C0-30, month 25: Nora was told (`nora_told`), and Ysolde comes home from the north. **Scene:** They bury Malvern with everything that he was owed. There are black horses, and the banner of his house, and behind the bier a page carries the chain that he wore on the day he set the crown on your head. The council has come. It stands a little apart from itself, you notice, every one of them alone. There was always an old man whom they all had to go past to get to you, and now there is not. Nora has come, in her mother's colours, and she does not throw in any earth. She looks at the box as if it might still answer. The court thinks that she is cold. You are the only one in the churchyard who knows what she is, or you think that you are. Your brother stands at the edge of the grave longer than anybody, for a man who could not stand him. Lady Ysolde has come home for it, eleven days on the road, with a northern cloak over her black. Her husband writes that she may stay as long as she is needed; he is a mild man, she says, and it was a mild letter. The Chaplain shuts his book, and looks round to see who is going to speak.

**Choices:** as C0-31T, and each answer brings Lady Ysolde back to the court (`return_court`).

### C0-31S · The Funeral — `chapter · template`
**Trigger:** chained from C0-30, month 25: his honours were taken back (`malvern_shamed`). **Scene:** There are no horses, and no bell. A plain box has been set down beside a hole on the north side of the churchyard, and the Chaplain is there, and six men who have been paid. Nobody told the council to come. It has come, and it stands where it can be seen to have come, and not near. Nora is at the front, in her mother's colours. She has brought nothing, and she says nothing. Somebody has laid a sprig of rosemary on the lid, and nobody will say who. Your brother stands at the edge of the grave longer than anybody, for a man who could not stand him. A few of the old lord's own people are waiting at the gate with a cart, bareheaded, in case they are let have him.

**Choices:** ① Stay until the grave is filled (his house +8, the Chaplain +4, Nora −4). ② Let his own people take him home (his house +12, Nora −6, legitimacy −1). ③ The supper, as in C0-31.

### C0-31SN · The Funeral — `chapter · template`
**Trigger:** chained from C0-30, month 25: his honours were taken back (`malvern_shamed`), and Ysolde comes home from the north. **Scene:** There are no horses, and no bell. A plain box has been set down beside a hole on the north side of the churchyard, and the Chaplain is there, and six men who have been paid. Nobody told the council to come. It has come, and it stands where it can be seen to have come, and not near. Nora is at the front, in her mother's colours. She has brought nothing, and she says nothing. Somebody has laid a sprig of rosemary on the lid, and nobody will say who. Your brother stands at the edge of the grave longer than anybody, for a man who could not stand him. Lady Ysolde has come home for it, eleven days on the road, with a northern cloak over her black. Her husband writes that she may stay as long as she is needed; he is a mild man, she says, and it was a mild letter. A few of the old lord's own people are waiting at the gate with a cart, bareheaded, in case they are let have him.

**Choices:** as C0-31S, and each answer brings Lady Ysolde back to the court (`return_court`).

### C0-31F · The Lament — `chapter · template`
**Trigger:** behind the funeral, in the same council, where the crown opened its stores in the second gap (`gap_fed`) and did not stop the sermons. **Scene:** On the way back the High Street is too full to ride through. Nobody at court asked Master Corvin Lute for a lament, so he is singing one here, standing on a cooper's block, for nothing. He is Lady Ysolde's bard, and half the realm's, and he is thirty-one and very well dressed, and he knows all of it. Half of the song is about Malvern. There is an old verse in that half, older than the singer. With his own two hands he laid it down, it goes, and forty swords to hold the light. The street has been humming along, and for as long as that verse lasts it does not. The other half is about the second summer, when the doors of the stores stood open, and nobody in the line was asked whose man he was. The street has that half by heart already, which means that he has been singing it for some time. When he sees you he bows without losing the note, and several hundred people turn round to see who it is for, and go on singing.

**Choices:** ① Throw him a purse, and ride on (50 gold; Corvin +6, contentment +2). ② Ask him to sing it at your table (Corvin +10, Ysolde +5, legitimacy +1, the Duke −4).

### C0-31G · The Lament — `chapter · template`
**Trigger:** as C0-31F, where the people carried the gap themselves with the crown's help (`gap_shared`). **Scene:** On the way back the High Street is too full to ride through. Nobody at court asked Master Corvin Lute for a lament, so he is singing one here, standing on a cooper's block, for nothing. He is Lady Ysolde's bard, and half the realm's, and he is thirty-one and very well dressed, and he knows all of it. Half of the song is about Malvern. There is an old verse in that half, older than the singer. With his own two hands he laid it down, it goes, and forty swords to hold the light. The street has been humming along, and for as long as that verse lasts it does not. The other half is about the second summer, and people who counted their own sacks and carried their own bread. There is one line in it about the crown's grain. It is a fair line. The street sings all the rest to itself. When it comes to that one it turns round and sings it to you, quite politely, and then it turns back.

**Choices:** ① and ② as in C0-31F, with their own words.

### C0-31C · The Lament — `chapter · template`
**Trigger:** as C0-31F, where the crown shut its stores or stopped the sermons (`gap_shut`, `sermons_stopped`). **Scene:** On the way back the High Street is too full to ride through. Nobody at court asked Master Corvin Lute for a lament, so he is singing one here, standing on a cooper's block, for nothing. He is Lady Ysolde's bard, and half the realm's, and he is thirty-one and very well dressed, and he knows all of it. Half of the song is about Malvern. There is an old verse in that half, older than the singer. With his own two hands he laid it down, it goes, and forty swords to hold the light. People look at their shoes for it. When he has finished that half he looks at the guard on the corner, and then at you, and he plays the rest without the words. The street knows the words. Nobody sings them. They stand there with their mouths shut, some hundreds of them, until the tune is done. It is the loudest thing that you have heard from this city since they crowned you.

**Choices:** ① Get down, and ask him for the words (Corvin +12, contentment +4, legitimacy −2, the Marshal −4). ② Ride on, and let them stand (Corvin −4, unrest +3). ③ Clear the street (Corvin −15, the Marshal +3, contentment −8, unrest +6).

### C0-31Q · At the Churchyard Gate — `chapter · template`
**Trigger:** chained from the lament, month 26, where a Spymaster sits in his seat; with none, the king never hears of it. **Scene:** Your Spymaster has taken a month to decide whether to trouble you with this, he says, so you may judge what he thinks of it. After the funeral, when everybody had gone in, the Duke walked as far as the churchyard gate with Princess Nora, and they stood under it and talked. It took about as long as a prayer, said slowly. Nobody was near enough to hear. The man who saw them says that the Duke did the talking, with his hat in his hand, and that she looked at the road. At the end he offered her his arm, and she did not take it. She did not walk away either. That is all there is. It may be nothing, he says. A man may speak to his niece at a funeral. He has only noticed that it was the first time.

**Choices:** ① Ask her what he wanted (Nora −5, the Spymaster −4). ② Have the two of them watched (300 gold; the Spymaster +4). ③ Leave it (the Spymaster −3).

### C0-32 · The Conspiracy — `chapter · template`
**Trigger:** the first council from month 25 to month 35 at which Tomas's faction stands at conspiracy and somebody has found it out (`c0_br_conspiracy`): a Spymaster sits and has been sent out in the last six months. **Scene:** The Spymaster shuts the door himself, and then opens it again to see who was behind it. His people have been listening at your brother's kitchens for weeks. It is to be done at Ashvale, at the hunt, on the first clear morning. You are to be taken ill. A coach is ordered, with blinds. A physician has already written down what is the matter with you, and there is a paper in which you resign the crown to your brother, with real affection. Only your own name is wanting. The date has been filled in, to save you the trouble. Lady Corina has sent the usual invitation. She hopes that you will bring a warm cloak.
**Choices:** ① Take Tomas tonight (`arc1_crushed`; the faction is over and he leaves the court for a cell; Lady Corina −15, Lord Edgar −10, legitimacy −4). Where the ledger lies in Quill's strongbox, and he still sits at the council, it is read out (`ledger_answered`; legitimacy +3 instead), for 500 gold where he thinks well of the king (20 or more), else 2,000. ② Go to Ashvale and ask him for the pen, or, where the knife was seen, about the knife (`conspiracy_named`, and `knife_answered`; the faction's commitment −15, Tomas +6 or +12, legitimacy +1). ③ Strike first at Ashvale and Harrow (`struck_first`; 1,500 gold, both lords leave the faction for good, Lady Corina −20, Lord Edgar −15, legitimacy −5). Where only one of the two is at court, at that house alone (`struck_ashvale_only` or `struck_harrow_only` as well; 750 gold, legitimacy −3). ④ Give him half of the crown (`tomas_regent`; the faction is over, Tomas +35, Princess Nora −15, Lady Corina +8, legitimacy −10; Nora comes back to court if she had gone over).

### C0-32G · The Conspiracy — `chapter · template`
**Trigger:** as C0-32, and Lady Corina has left the court or is dead. **Scene:** The Spymaster shuts the door himself, and then opens it again to see who was behind it. His people have been listening at your brother's kitchens for weeks. It is to be done at Ashvale, at the hunt, on the first clear morning. You are to be taken ill. A coach is ordered, with blinds. A physician has already written down what is the matter with you, and there is a paper in which you resign the crown to your brother, with real affection. Only your own name is wanting. The date has been filled in, to save you the trouble. Lady Corina is not there to send the usual invitation, so her steward has sent it. He hopes that you will bring a warm cloak.
**Choices:** as C0-32, but ③ only at Harrow (`struck_first`, `struck_harrow_only`; 750 gold, Lord Edgar leaves the faction for good, Lord Edgar −15, legitimacy −3), and not where Lord Edgar is gone too.

### C0-32C · The Conspiracy — `chapter · template`
**Trigger:** the first council from month 25 to month 35 at which Tomas's faction stands at conspiracy and somebody has found it out (`c0_br_conspiracy`): a Spymaster sits and the war chest was kept as it was found (`war_chest_kept`). **Scene:** The Spymaster has the war chest carried up, and sets a candle beside the seal. Silver of the same casting has paid for eleven horses, a closed coach and a physician, all within a mile of your brother's house. It is to be done at Ashvale, at the hunt, on the first clear morning. You are to be taken ill. The physician has already written down what is the matter with you, and there is a paper in which you resign the crown to your brother, with real affection. Only your own name is wanting. Lady Corina has sent the usual invitation. She hopes that you will bring a warm cloak.
**Choices:** ① Take Tomas tonight (`arc1_crushed`; the faction is over and he leaves the court for a cell; Lady Corina −15, Lord Edgar −10, legitimacy +2). Where the ledger lies in Quill's strongbox, and he still sits at the council, it is read out (`ledger_answered`; legitimacy +5 instead), for 500 gold where he thinks well of the king (20 or more), else 2,000. ② Go to Ashvale and ask him for the pen, or, where the knife was seen, about the knife (`conspiracy_named`, and `knife_answered`; the faction's commitment −15, Tomas +6 or +12, legitimacy +1). ③ Strike first at Ashvale and Harrow (`struck_first`; 1,500 gold, both lords leave the faction for good, Lady Corina −20, Lord Edgar −15, legitimacy −5). Where only one of the two is at court, at that house alone (`struck_ashvale_only` or `struck_harrow_only` as well; 750 gold, legitimacy −3). ④ Give him half of the crown (`tomas_regent`; the faction is over, Tomas +35, Princess Nora −15, Lady Corina +8, legitimacy −10; Nora comes back to court if she had gone over).

### C0-32CG · The Conspiracy — `chapter · template`
**Trigger:** as C0-32C, and Lady Corina has left the court or is dead. **Scene:** The Spymaster has the war chest carried up, and sets a candle beside the seal. Silver of the same casting has paid for eleven horses, a closed coach and a physician, all within a mile of your brother's house. It is to be done at Ashvale, at the hunt, on the first clear morning. You are to be taken ill. The physician has already written down what is the matter with you, and there is a paper in which you resign the crown to your brother, with real affection. Only your own name is wanting. Lady Corina is not there to send the usual invitation, so her steward has sent it. He hopes that you will bring a warm cloak.
**Choices:** as C0-32C, but ③ only at Harrow (`struck_first`, `struck_harrow_only`; 750 gold, Lord Edgar leaves the faction for good, Lord Edgar −15, legitimacy −3), and not where Lord Edgar is gone too.

### C0-32Q · The Conspiracy — `chapter · template`
**Trigger:** the first council from month 25 to month 35 at which Tomas's faction stands at conspiracy and somebody has found it out (`c0_br_conspiracy`): the Queen went on dining at Tomas's table (`queen_secret`). **Scene:** Queen Victoria comes back early from your brother's table, and does not take off her gloves. She has kept her chair there, as you asked, and tonight, over the pears, they forgot that she was in it. It is to be done at Ashvale, at the hunt, on the first clear morning. You are to be taken ill. A coach is ordered, with blinds. A physician has already written down what is the matter with you, and there is a paper in which you resign the crown to your brother, with real affection. Only your own name is wanting. The witnesses have signed. Then she takes off her gloves. They had put her down as a witness, she says.
**Choices:** ① Take Tomas tonight (`arc1_crushed`; the faction is over and he leaves the court for a cell; Lady Corina −15, Lord Edgar −10, legitimacy −4). ② Go to Ashvale and ask him for the pen, or, where the knife was seen, about the knife (`conspiracy_named`, and `knife_answered`; the faction's commitment −15, Tomas +6 or +12, legitimacy +1). ③ Strike first at Ashvale and Harrow (`struck_first`; 1,500 gold, both lords leave the faction for good, Lady Corina −20, Lord Edgar −15, legitimacy −5). Where only one of the two is at court, at that house alone (`struck_ashvale_only` or `struck_harrow_only` as well; 750 gold, legitimacy −3), and at neither where both are gone. ④ Give him half of the crown (`tomas_regent`; the faction is over, Tomas +35, Princess Nora −15, Lady Corina +8, legitimacy −10; Nora comes back to court if she had gone over).

### C0-32S · Two Sets of Shoes — `chapter · template`
**Trigger:** the first council from month 28 to month 30 at which Tomas's faction stands at obstruction or past it, the king has answered C0-24, and he has not found a conspiracy out (`c0_br_horses`). Any other scene of the faction's comes first. **Scene:** Captain Hale's horse was lame for three days. At any other time, he says, that would not be a thing to bring before you. The shoe had worked loose on the Ashvale road, and he wanted it nailed on there and then, and the smith would not take his money. It would have to be after the harvest. The fire had not been let out for days, and there were horses tied up from the forge all the way down to the bridge, good horses, and not one of them had ever pulled a cart. He asked whose they were. Several gentlemen's, said the smith. Each had sent his own and paid for his own, and none of them had said a word about the others. It was the same in the next town, and in the one after that. He counted as he rode, and at four hundred he stopped. It may only be for the autumn hunting, he says. But he has never known anybody go hunting with two sets of shoes, one on the hooves and one in the saddlebag.
**Choices:** ① Hire every smith along that road (1,000 gold; the faction's commitment −10). ② Have our own horses shod as well (600 gold; the training of the king's regiments +3). ③ I shall ask my brother what he means to hunt (Tomas +4; the faction's commitment −5; legitimacy −1).

### C0-33 · Cousins — `chapter · template`
**Trigger:** the first council from month 27 to month 35 at which Tomas's faction stands, and either his son saw him broken in open council (`aymer_resentful`) or the faction is at conspiracy (`c0_br_cousins`); the king told Nora how her mother died (`nora_told`). **Scene:** Princess Nora comes in unannounced, with her cousin Aymer by the sleeve. He is your brother's son, not yet twenty, and he waited for her this morning with a message from his father. She has him say it again, to the wall above your head. Elene O-kala did not die of a fever. Duke Tomas can prove it, and will see justice done, and after him the crown is to be Nora's. He had expected her to weep, Nora says. She has known it since the old man died, and did not have to hear it from an uncle. She gave her cousin her word that he would walk out of here. What are you going to do about that?
**Choices:** ① Send Aymer home (`aymer_home`; Nora +8, Tomas +4, Aymer +8, the faction's commitment −8). ② Keep him, and write to his father (he is held at court; Nora −14, Tomas −20, Aymer −20, Tomas's commitment −20, legitimacy −3). ③ Ask him what he wants (`aymer_kings`; 600 gold, Nora +3, the faction's commitment −10): where he was not wronged he stays with the king (Aymer +25, Tomas −14); where he saw his father broken he asks for his father's chair back (Aymer +15, Tomas +10, legitimacy −4). Whatever the answer, the king knows of the offer (`offer_exposed`), and the faction is weaker for it.

### C0-33S · Cousins — `chapter · template`
**Trigger:** the first council from month 27 to month 35 at which Tomas's faction stands, and either his son saw him broken in open council (`aymer_resentful`) or the faction is at conspiracy (`c0_br_cousins`); it was read out in the hall (`malvern_shamed`). **Scene:** Princess Nora comes in unannounced, with her cousin Aymer by the sleeve. He is your brother's son, not yet twenty, and he waited for her this morning with a message from his father. She has him say it again, to the wall above your head. Nobody has paid for Elene O-kala but a dead man, who lost his banner. Duke Tomas will see that somebody does, and after him the crown is to be Nora's. She thought about it as far as your door, Nora says. But you had it read out when you could have kept it, and her uncle never would have. She gave her cousin her word that he would walk out of here. What are you going to do about that?
**Choices:** as C0-33.

### C0-33D · Cousins — `chapter · template`
**Trigger:** the first council from month 27 to month 35 at which Tomas's faction stands, and either his son saw him broken in open council (`aymer_resentful`) or the faction is at conspiracy (`c0_br_cousins`); the secret was buried (`malvern_secret_buried`), and Nora's opinion of the king is 0 or more. **Scene:** Princess Nora comes in unannounced, with her cousin Aymer by the sleeve. He is your brother's son, not yet twenty, and he waited for her this morning with a message from his father. She has him say it again, to the wall above your head. Elene O-kala did not die of a fever. Old Malvern gave the order. Duke Tomas will see justice done, and after him the crown is to be Nora's. She does not look at her cousin. She looks at you, and has her answer before you have found one. She brought it to you all the same, she says, and you might remember that. She gave her cousin her word that he would walk out of here. What are you going to do about that?
**Choices:** as C0-33.

### C0-33N · Cousins — `chapter · template`
**Trigger:** the first council from month 27 to month 35 at which Tomas's faction stands, and either his son saw him broken in open council (`aymer_resentful`) or the faction is at conspiracy (`c0_br_cousins`); the secret was buried (`malvern_secret_buried`), and Nora's opinion of the king is below 0. **Scene:** Princess Nora's sword is on the council table, wrapped in a cloth. She left it with the armourer last night, and nobody has seen her since the gates were opened. Her cousin Aymer has come in her place. He is your brother's son, not yet twenty, and he stands quite still while you read her letter. Her uncle has told her how her mother died, and who gave the order. You have known it since the old man died. She waited, she writes, to see whether you would tell her. She has gone to your brother's house, and has not taken anything that was yours.
**Choices:** as C0-33 with Aymer, except that nothing is owed to Nora, the faction's other members do not cool, and sending him home costs legitimacy −2. Whatever the answer, she has gone over (`nora_defected`, `go_over`): she leaves the court and her command, and stands in the faction at commitment 70; Nora −30, and her tie to Tomas +60.

### C0-34 · Open Revolt — `chapter · template`
**Trigger:** the Duke's party reaches open revolt, nobody has found the plot out (C0-32 never played), Lady Corina is still in the party, and the king did not ride to his army when the invasion came. **Scene:** You remember the hunt, and a cup that Lady Corina had warmed for you herself. The ceiling is not one of yours. It is Ashvale's, and somebody has painted summer clouds on it. Your brother sits beside the bed. He has been there since yesterday, he says, because somebody had to be. You have been taken ill. The physician has written down what it is. On the table there is one candle, and a paper in which you resign the crown to your brother, with real affection. The date has been filled in. Only your own name is wanting. He lays the pen where you can reach it, and after a moment he moves it a little nearer. You are to take your time, he says. The lords have been told noon.
**Choices:** ① Give me the pen. Opens C0-35S. The game is lost. ② Get out of bed, and walk to the door. `revolt_fled`; legitimacy −4 (the king came home in a carter's coat); Hale +6 (he had waited two nights behind the stables with a second horse); the rebels have three days' start. ③ Ask him what he means to do with it. Only where Tomas thinks well enough of the king (10 or more). `tomas_let_go`; legitimacy −1; the faction's commitment −10 (the duke had the king in his house, and opened the gate); no start for the rebels.

### C0-34A · Open Revolt — `chapter · template`
**Trigger:** as C0-34, but the king rode to his army when the invasion came (`spears_rode`). **Scene:** Ever since the year that you rode to the army, you have gone back to the camp every so often for a few days. That is where the rider finds you. He has changed horses eleven times, and his shirt not once. He will not say it in front of the others, so you walk with him as far as the picket line. Ashvale has raised its banner. Your brother has been cried at the market crosses as Keeper of the Realm, the king being unwell. There was a coach for you, the rider says, with blinds, and a physician. When you did not come to the hunt they sent the physician home, and read out his paper without you. That was five days ago. It took them that long to agree on who should tell you. He looks you up and down with some care. He would like to be able to say, he says, that he has seen you on your feet.
**Choices:** ① Let the whole army see me on my feet. Legitimacy +3; unrest +2 (now everybody has heard of it). ② Not a word, until I know who is with him. The faction's commitment −10 (the king's men went round asking what each of them had been promised); legitimacy −2 (the camp had it from the cooks by supper). ③ Give him a clean shirt, and an answer for my brother. Tomas +6; the faction's commitment −5; legitimacy −1.

### C0-34K · Open Revolt — `chapter · template`
**Trigger:** the Duke's party reaches open revolt, and the king had named the plot to Tomas (`conspiracy_named`). It comes before every other opening. **Scene:** A parcel has come from Ashvale, addressed in your brother's hand. There is no letter in it. There is a pen. It has been cut, and it has never been dipped. You have read the paper that it was meant for. The rest comes by road, and is here by noon. Ashvale's banner is up, the gate is shut, and the men on the wall have been told that they are guarding the realm. For want of anything else to do, the council passes the pen round the table. It is a very good one, says {the_steward}. Nobody likes to be the one who puts it down. When it comes back to you, it is warm.
**Choices:** ① Call out the houses, and sign it with this. Legitimacy +3; 400 gold for the couriers; the faction's commitment +5. ② Send it back to him. Tomas +4; the faction's commitment −5; legitimacy −1. ③ Break it. Hale +4; Tomas −8; legitimacy +1.

### C0-34O · Open Revolt — `chapter · template`
**Trigger:** the Duke's party reaches open revolt on any other path, the forced revolt from month 33 among them. **Scene:** Your brother is not at the table this morning. He sent word last night, very properly, that he would be kept at home. Captain Hale has brought in what was nailed to the market cross, and the nail as well. The king is unwell, it says, and has been for some time. Those who love him will understand it if his brother takes the weight from him until he is mended. It is dated tomorrow. There is one like it in every market town along the road, and under some of them men are already falling in. Hale has been through it twice, and each time he looked up from it at you. You have read it standing, with a piece of bread in your other hand. He would like to know what he should say that you have got.
**Choices:** ① Let them come and look at me. Legitimacy +3; 300 gold (the doors stood open for a week, and so did the kitchens). ② Have every one of them pulled down. Unrest −2; legitimacy −2 (everybody went to see what had been there). ③ Nail one of mine up beside it. Legitimacy +1; the faction's commitment −5 (his own towns could read both).

### C0-34M · The Marshal's Brother — `chapter · template`
**Trigger:** the same council, behind the opening: Ser Brandt is Marshal and is not in the Duke's party, and Lord Edgar is. **Scene:** Ser Brandt has laid his baton on the oak and stepped back from it. Harrow is out with your brother, and Harrow is his brother. Edgar has written to him. It is four lines long, and he has never been known to write more. He is sorry about it, he writes, and Brandt had better know that the left of their line is weak. The Marshal has been up all night with that. Either it is true, he says, and then Edgar is a better man than he ever let anybody see. Or it is not. He would know which, if it were any other lord. He does not think that you should be served by a man who has to wonder.
**Choices:** ① Pick it up, Brandt. `marshal_kept`; Marshal +15; legitimacy −2 (one Harrow on each side of the field). ② Captain Hale will carry it. `marshal_stood_down`; Hale is Marshal; Marshal −5; Hale +8; legitimacy +2. ③ Write back to him. Edgar's commitment −20; Edgar +6; Marshal −8 (he wrote it, and did not read it over); legitimacy −1.

### C0-34B · The Password — `chapter · template`
**Trigger:** the same council, in place of C0-34M: Ser Brandt is Marshal, and is in the Duke's party himself, whether Lord Edgar is or not. **Scene:** Ser Brandt set the watch himself last night, as he does every night. Then he walked out through it and took the Harrow road. The sentry saluted him. Harrow is out with your brother, and he has gone to lead its men. He has left his baton on the table, and under it a sheet of paper. It has the new password on it, and the name of the sergeant who drinks. There is a gap behind the smithy, it says, wide enough for two men side by side, and he has been meaning to have it closed. He would be obliged if you would see to that before he comes back. He does not say why he has gone. He supposes that you know. Captain Hale has been down to look, and the gap is there. He has put two men in it. It would have been easier, he says, if there had been nothing.
**Choices:** ① The baton is yours, Captain. Hale is Marshal; Hale +8; legitimacy +1. ② Leave it where it is. He may want it again. The crown has no Marshal; Brandt +10; his commitment −15; legitimacy −2. ③ Strike his name off, in front of the men. `brandt_struck`; Brandt −15; his commitment +10; Hale −4; legitimacy +3. Whatever the answer: `brandt_over`.

### C0-34Q · The Queen's List — `chapter · template`
**Trigger:** the same council, behind that: the Queen is in the Duke's party, and Mirella is Steward. Not where the king has bought her away from it (`queen_husband`, `queen_secret`). **Scene:** The Queen left before it was light, by the road to her family's lands, and she has left everything in order. There is a list on the table in her own neat hand. It has two columns: what she brought with her when she was married, and what she found here. The first has gone with her. The second is all in its place. The Steward, who is her cousin, has been going from room to room with it since breakfast, hoping to find a mistake. It is right to the last spoon. The Weighhouse is out with your brother. It has gone into the matter, and it finds him the better risk. The last line of the list is you. It runs across both columns, and she has not said to which of them you belong. Where the figure ought to be there is only a small dot, where the pen has rested.
**Choices:** ① Write and ask her which column. `queen_column`; the Queen +12; her commitment −20; legitimacy −2 (the king wrote to a rebel house before he had answered it). ② Sign it as correct, and send it after her. `queen_signed`; the Queen −4; legitimacy +2. ③ Put my seal on her family's house across the square. `queen_sealed`; 3,000 gold; the Queen −15; her commitment +10; the Steward −8.

### C0-34QC · The Queen's List — `chapter · template`
**Trigger:** as C0-34Q, where Mirella does not sit in the Steward's seat, whoever does. **Scene:** The Queen left before it was light, by the road to her family's lands, and she has left everything in order. There is a list on the table in her own neat hand. It has two columns: what she brought with her when she was married, and what she found here. The first has gone with her. The second is all in its place. {The_steward} has been going from room to room with it since breakfast, hoping to find a mistake. It is right to the last spoon. The Weighhouse is out with your brother. It has gone into the matter, and it finds him the better risk. The last line of the list is you. It runs across both columns, and she has not said to which of them you belong. Where the figure ought to be there is only a small dot, where the pen has rested.
**Choices:** as C0-34Q, but ③ costs nobody's cousin anything.

### C0-34D · The Sword in the Cloth — `chapter · template`
**Trigger:** the same council, behind that: Princess Nora has gone over (`nora_defected`). **Scene:** Nobody wants to be the one to say it, so Captain Hale does. Your daughter has the right of your brother's line. He saw her from the hill, and knew her before he could see her face. She had the front rank standing to, and she was walking along it, looking at their boots. He taught her that, he says. The sword that she left behind has been in the armoury since, in the same cloth. She has some other man's now, and it is too long for her. He has brought hers up with him. He lays it on the table and does not say what it is for, because he does not know. It only seemed wrong to him that nobody had mentioned it.
**Choices:** ① Send it to her. `nora_sword_sent`; Nora +10; her commitment −15; legitimacy −3 (the king armed a rebel). ② It stays here until she comes for it. Nora +3; Hale +3. ③ Have it broken, and see that she hears. Nora −25; her commitment +10; Hale −8; legitimacy +3.

### C0-34N · The Vanguard — `chapter · template`
**Trigger:** the same council, in place of C0-34D: Princess Nora is at court. **Scene:** Princess Nora does not sit down. She has worked out where her uncle will have to cross, and on which day, and has drawn it for you on the back of somebody's petition. {The_steward} turns it over, to see whose. It is a good drawing. She wants the vanguard, and she asks for it so quietly that the whole table hears. He gave her her first pony, she says, as if one of you had asked. It bit. Then she says that there is one more thing, and that she would sooner it were settled here than on the day. If somebody has to take him, she would like to know now who it is to be.
**Choices:** ① You will. The vanguard is yours. `nora_vanguard`; Nora +12; Marshal −4, unless she is Marshal herself; legitimacy −1. ② Somebody else. You stay by me. Nora −10; legitimacy +2 (the heir was kept out of it). ③ I will. He is my brother. Nora +4; legitimacy +3.

### C0-34S · The Son — `chapter · template`
**Trigger:** a month after the opening, the war not over, and the king still holds Aymer (`held=char_aymer`); Lord Edgar is in the Duke's party, and Harrow is not the only house in arms (`rebel_houses>=2`). It comes before the parley (C0-34T, C0-34TA), which then waits for the next month. The host has not moved until now, and it sets out whatever is answered. **Scene:** Lord Edgar has come for the boy himself. He stands in the yard with a led horse, saddled, and a fur cloak over his arm, and he does not look at either of them. The cloak is your brother's. Aymer is to have it whether he comes or not, because the rooms on that side of your house were always cold. Edgar has learned the rest by heart, and he says it to the horse. Your brother wants his son back. For him you may have Harrow: the land, the men, and Edgar, who would go home tonight and not come out again. That last part was his own idea, he says. He has cattle to see to. Up in the room with the good chimney the chess has stopped. Aymer does not call down. When you look again there is only the guard at the window, with a chessman in his hand.
**Choices:** ① Put him on the horse. Aymer is let go, and goes to his father; House Harrow goes home, with its land and its men, and Lord Edgar leaves the party, and so does Ser Brandt if he is in it; Tomas +10; Aymer +10; Nora +8. ② Give him the cloak. He stays. He is held still; Aymer −10; Tomas −10; Nora −8; the faction's commitment +10.

### C0-34SH · The Son — `chapter · template`
**Trigger:** as C0-34S, where Lord Edgar is not in the party and more than one house is in arms (`rebel_houses>=2`). The house that is offered is the one whose most committed member is the least committed of all. **Scene:** An old servant of your brother's has come for the boy. He stands in the yard with a led horse, saddled, and a fur cloak over his arm. The cloak is your brother's. Aymer is to have it whether he comes or not, the old man says, because the rooms on that side of your house were always cold. There is a letter as well. Your brother wants his son back, and he will pay for him with a house: its land, and every man that it has sent him. He gives you the name of it. It is not the one that he would miss the most, he writes, and he would sooner tell you so than have you find it out. Up in the room with the good chimney the chess has stopped. Aymer does not call down. When you look again there is only the guard at the window, with a chessman in his hand.
**Choices:** ① Put him on the horse. Aymer is let go, and goes to his father; that house goes home, with its land and its men, and its members leave the party; Tomas +10; Aymer +10; Nora +8. ② Give him the cloak. He stays. He is held still; Aymer −10; Tomas −10; Nora −8; the faction's commitment +10.

### C0-34SG · The Son — `chapter · template`
**Trigger:** as C0-34S, where only one house is in arms (`!rebel_houses>=2`), and Tomas cannot spare it. **Scene:** An old servant of your brother's has come for the boy. He stands in the yard with a led horse, saddled, and a fur cloak over his arm. The cloak is your brother's. Aymer is to have it whether he comes or not, the old man says, because the rooms on that side of your house were always cold. There is a letter as well. Your brother wants his son back. He cannot pay for him in men, he writes, because he has only the one house, and without it he would be sitting in a field by himself. So he has sold his silver. It came to two thousand, and it is in the saddlebags. He would be obliged if you counted it, because he had to do it in a hurry. Up in the room with the good chimney the chess has stopped. Aymer does not call down. When you look again there is only the guard at the window, with a chessman in his hand.
**Choices:** ① Put him on the horse. Aymer is let go, and goes to his father; 2,000 gold; Tomas +10; Aymer +10; Nora +8. ② Give him the cloak. He stays. He is held still; Aymer −10; Tomas −10; Nora −8; the faction's commitment +10.

### C0-34T · Under a White Cloth — `chapter · template`
**Trigger:** a month after the opening, the war not over, and truce days and inviolable envoys both decreed (`truce_days`, `envoys`). **Scene:** It is your own law that a man who comes under a white cloth is not to be touched, and your brother has come to see whether you meant it. He has brought one servant, a folding table and two stools. They have set it up in the wet grass, where both armies can see it. He has thought of a candle as well, but there is a wind. He tries it three times, and then he puts it back in his pocket. He had thought that it would be quicker, he says. He has a book with him, with the names of the men on his side who will not be going home. He wonders whether you keep one. What he would like to know is what it would cost to stop.
**Choices:** ① Go home, all of you. Nobody will be asked where he was. `revolt_terms`; the war is over; Tomas leaves the court; Corina and Edgar +10; contentment +2; legitimacy −6. Arc 1 *marginalized*. ② Half of it, then. Sit down. `tomas_regent`; the war is over; Tomas +25; Nora −15; legitimacy −12. Arc 1 *conceded*. ③ Take your table away. The war goes on; the faction's commitment +10; legitimacy +2.

### C0-34TA · Under a White Cloth — `chapter · template`
**Trigger:** as C0-34T, where the king holds Aymer (`held=char_aymer`). **Scene:** It is your own law that a man who comes under a white cloth is not to be touched, and your brother has come to see whether you meant it. He has brought one servant, a folding table and two stools. They have set it up in the wet grass, where both armies can see it. He has thought of a candle as well, but there is a wind. He tries it three times, and then he puts it back in his pocket. He had thought that it would be quicker, he says. He has a book with him, with the names of the men on his side who will not be going home. He wonders whether you keep one. There is a pair of thick woollen stockings on the table as well, for his son. Those are not part of the terms, he says. What he would like to know is what it would cost to stop.
**Choices:** as C0-34T. After ① and ② Aymer is no longer held; after ③ he stays where he is.

### C0-34V · A Pair of Boots — `chapter · template`
**Trigger:** the war is won. **Scene:** They found your brother in a barn, sitting on a sack, with his boots off. It was the boots, he says, not the war. Nobody has tied his hands, because nobody cared to be the one to ask him for them. The council got up when he came in, and now it does not know how to sit down again. He looks about for a chair, and there is none free but yours. He would like it written down that the lords came because he asked them, and that their men came because they were told to. {The_steward} writes it down. After that he does not say anything clever. He stands there in his stockings and asks where his son is.
**Choices:** ① In the morning, on the block. `tomas_executed`; he dies; Aymer −40; Corina and Edgar −15; Nora −5; unrest −4; contentment −2; legitimacy +5. ② A cell. He may have his boots. He is held (`hold`); he leaves the court; Aymer −10; legitimacy +3. ③ A horse, and the road over the border. `tomas_exiled`; he leaves the court; Tomas +10; Aymer +8; Nora −4; legitimacy −3. Whatever the answer: `revolt_won`, and the faction is over. Arc 1 *crushed*.

### C0-34VA · A Pair of Boots — `chapter · template`
**Trigger:** as C0-34V, where the king holds Aymer (`held=char_aymer`). **Scene:** They found your brother in a barn, sitting on a sack, with his boots off. It was the boots, he says, not the war. Nobody has tied his hands, because nobody cared to be the one to ask him for them. The council got up when he came in, and now it does not know how to sit down again. He would like it written down that the lords came because he asked them, and that their men came because they were told to. {The_steward} writes it down. Then he stands there in his stockings and asks where his son is, and you send for him. Aymer comes down with the guard behind him, and stops inside the door. Your brother asks him whether he has been warm enough. He says that he has. He looks at his father's feet. Then he sits down on the floor, in front of the whole council, and pulls off his own boots, and holds them out. They are much too small. Your brother takes them, and stands there with one in each hand.
**Choices:** as C0-34V, and Aymer is no longer held.

### C0-34QA · The Last Line — `chapter · template`
**Trigger:** the same council, behind the end by victory (C0-34V, C0-34VA) or by terms (C0-34T and C0-34TA, ① and ②), and before C0-34VN: the Queen went over (C0-34Q), and the king wrote to ask which column (`queen_column`). It holds as well where her house came home before the end. **Scene:** The Queen comes in by the side door, with the list under her arm. She lays it in front of you, open at the last line, and turns it round so that you can read it. The dot is still there. Your letter is pinned beside it, the one in which you asked her which column. She did not answer it, she says, because it was a poor question. She ought to have ruled a third. One does not leave a space in an account, she says. She has gone through a whole war with it, and it has annoyed her every day. She has brought her own pen. She would like to know what she is to put.
**Choices:** ① Leave it empty, and stay. `queen_home`; she comes back to court; the Queen +25; the Steward +6; legitimacy −4. ② Take it home with you. `queen_away`; she stays with her family; the Queen −8; legitimacy +2. ③ What it cost. You will answer for it. Not after terms. `queen_tried`; she is held (`hold`); 4,000 gold from her house; the Queen −30; the Steward −12; legitimacy +4.

### C0-34QS · The Last Line — `chapter · template`
**Trigger:** as C0-34QA, where the king signed the list (`queen_signed`). **Scene:** The Queen comes in by the side door, with the list under her arm. She lays it in front of you, open at the last line, and turns it round so that you can read it. The dot is still there. Beneath it is your name, where you signed the whole as correct. It was not, she says. There was a line in it without a figure, and it was your own, and you put your name under it. Nobody in her family has ever signed a thing that he had not read to the end. One does not leave a space in an account, she says. She has gone through a whole war with it, and it has annoyed her every day. She has brought her own pen. She would like to know what she is to put.
**Choices:** ① Leave it empty, and stay. `queen_home`; she comes back to court; the Queen +25; the Steward +6; legitimacy −4. ② Take it home with you. `queen_away`; she stays with her family; the Queen −8; legitimacy +2. ③ What it cost. You will answer for it. Not after terms. `queen_tried`; she is held (`hold`); 4,000 gold from her house; the Queen −30; the Steward −12; legitimacy +4.

### C0-34QH · The Last Line — `chapter · template`
**Trigger:** as C0-34QA, where the king sealed her family's house (`queen_sealed`). **Scene:** The Queen comes in by the side door, with the list under her arm. She lays it in front of you, open at the last line, and turns it round so that you can read it. The dot is still there. There is a new one above it, in fresh ink: one house across the square, with wax on the door. She has put it in the column of what she brought with her, she says, and she has made a note that it was not she who mislaid it. One does not leave a space in an account, she says. She has gone through a whole war with it, and it has annoyed her every day. She has brought her own pen. She would like to know what she is to put.
**Choices:** ① Leave it empty, and stay. `queen_home`; she comes back to court; the Queen +25; the Steward +6; legitimacy −4; the seal comes off the house. ② Take it home with you. `queen_away`; she stays with her family; the Queen −8; legitimacy +2. ③ What it cost. You will answer for it. Not after terms. `queen_tried`; she is held (`hold`); 4,000 gold from her house; the Queen −30; the Steward −12; legitimacy +4.

### C0-34BM · The Gap Behind the Smithy — `chapter · template`
**Trigger:** the same council, behind the end by victory (C0-34V, C0-34VA) or by terms (C0-34T and C0-34TA, ① and ②), and before C0-34VN: Ser Brandt went over (C0-34B), and the crown has another Marshal. It holds as well where Harrow came home before the end. **Scene:** Ser Brandt has walked up from the gate by himself, without a sword. The sentry was the same one, and he saluted him again. He does not say that he is sorry. He asks whether the gap behind the smithy has been closed. It has, Captain Hale says. With stone? With stone. The baton is under somebody else's arm now, and he looks at it only once. It has been polished, he says. He never did that. Then he has nothing more to ask. He stands there with his hands behind his back and waits to be told where to go.
**Choices:** ① Nobody has set the watch tonight. See to it. `brandt_home`; he comes back to court, without an office; Brandt +20; Hale +5; legitimacy −4. ② Go home to Harrow. `brandt_away`; he stays away from the court; Brandt −5; legitimacy +1. ③ You took an oath. You will answer for it. Not after terms. `brandt_tried`; he is held (`hold`); Brandt −30; Hale −12; Edgar −12; legitimacy +4.

### C0-34BL · The Gap Behind the Smithy — `chapter · template`
**Trigger:** as C0-34BM, where the crown has no Marshal. **Scene:** Ser Brandt has walked up from the gate by himself, without a sword. The sentry was the same one, and he saluted him again. He does not say that he is sorry. He asks whether the gap behind the smithy has been closed. It has, Captain Hale says. With stone? With stone. The baton is on the table, where he left it. It has lain there for the whole of the war, and the servants have dusted round it. He looks at it for some time, and nobody helps him. Then he has nothing more to ask. He stands there with his hands behind his back and waits to be told where to go.
**Choices:** ① Nobody has set the watch tonight. See to it. `brandt_home`; he comes back to court, and is Marshal again; Brandt +20; Hale +5; legitimacy −4. ② Go home to Harrow. `brandt_away`; he stays away from the court; Brandt −5; legitimacy +1. ③ You took an oath. You will answer for it. Not after terms. `brandt_tried`; he is held (`hold`); Brandt −30; Hale −12; Edgar −12; legitimacy +4.

### C0-34BX · The Gap Behind the Smithy — `chapter · template`
**Trigger:** as C0-34BM, where the king had struck off his name (`brandt_struck`), whoever is Marshal. **Scene:** Ser Brandt has walked up from the gate by himself, without a sword. The sentry was the same one, and he saluted him again. The clerk could not find him on the roll, so he has put him down as a visitor, and Brandt has the slip of paper in his hand. He does not say that he is sorry. He asks whether the gap behind the smithy has been closed. It has, Captain Hale says. With stone? With stone. He does not look at the baton. Then he has nothing more to ask. He holds on to his slip, and waits to be told where to go.
**Choices:** ① Nobody has set the watch tonight. See to it. `brandt_home`; he comes back to court, and his name goes back on the roll; without an office; Brandt +20; Hale +5; legitimacy −4. ② Go home to Harrow. `brandt_away`; he stays away from the court; Brandt −5; legitimacy +1. ③ You took an oath. You will answer for it. Not after terms. `brandt_tried`; he is held (`hold`); Brandt −30; Hale −12; Edgar −12; legitimacy +4.

### C0-34VN · Nora Comes In — `chapter · template`
**Trigger:** the same council, behind the end by victory (C0-34V, C0-34VA) or by terms (C0-34T and C0-34TA, ① and ②): Nora had gone over (`nora_defected`). **Scene:** Your daughter has come in by herself, on foot, leading her horse. There is a cut over one of her eyes, and somebody has sewn it badly. She gave her sword to the first sentry that she met. He did not know what to do with it, and he is standing behind her in the doorway, still holding it out. You let me wait, she says. She has had a whole war in which to think of something longer. Captain Hale looks at the wall. She does not mention her uncle, and she does not ask what will become of her. There is a gate to the churchyard on the north side, where her mother is, and she would like to know whether she may still use it.
**Choices:** ① I ought to have told you. `nora_home`; she comes back to court; Nora +35; Hale +6; legitimacy −4. ② You may. And you will live near it. `nora_housed`; she stays away from the court; Nora +8; legitimacy +1. ③ You will answer for it, like the others. Not after terms, where nobody is to be asked. `nora_tried`; she is held; Nora −30; Hale −15; legitimacy +5.

### C0-35 · Deposition — `chapter · template`
**Trigger:** the war is lost: the same day, in the middle of a month too. Never before month 25, and never without the petition and the obstruction before it. **Scene:** They do it in your own council room, because the table is there. The lords come in by twos, and find something to look at. Nobody is rude to you. Your brother waits beside the chair until it is empty, and you discover that the only way to empty it is to get up. Everybody else is standing too. It is not clear for which of you. He has picked out a house for you himself, he says, low, so that it stays between the two of you. It has a garden. Then he sits down. He puts his hands on the arms of it, one and then the other, as if it might be hot. For a moment he looks round the table for somebody to ask.
**Choices:** ① Leave by the door you came in by. The game is lost.

### C0-35N · Deposition — `chapter · template`
**Trigger:** as C0-35, where Nora had gone over (`nora_defected`). **Scene:** They do it in your own council room, because the table is there. The lords come in by twos, and find something to look at. Nobody is rude to you. Your brother waits beside the chair until it is empty, and you discover that the only way to empty it is to get up. He has picked out a house for you himself, he says. It has a garden. Then he sits down, and tells your daughter that it will be hers one day, as he promised. She is at the window, with her back to the room. She has just seen how it is done. When you come to the door she is there before you, and she holds it open. It is a heavy door. She does not say anything, and she does not let go of it until you are through.
**Choices:** ① Go through it. The game is lost.

### C0-35S · Deposition — `chapter · template`
**Trigger:** the same council, behind C0-34 ①: the king signed. **Scene:** It is a good pen, and it takes no time at all. Your brother blots the paper for you, and reads it through to see whether you have spelled him right. Then there is nothing left for him to do with his hands. It is nearly noon, and he puts out the candle. You are looking better already, he says. There is to be a house for you, with a garden, and he will come on Sundays. You can see that he means to. The coach is at the door, with its blinds down. On the stairs the lords get to their feet for you, one after another, out of habit. Then they remember, and sit down again.
**Choices:** ① Put on the warm cloak. The game is lost.

### C0-36 · Between Brothers — `chapter · template`
**Trigger:** the first council from month 27 to month 35 at which Tomas thinks well enough of the king (his opinion 20 or more), no promise made to him has been broken, and the faction keeps no secret that the king has yet to hear (`c0_br_brothers`); the knife was never seen, or he has answered for it. **Scene:** It is late, and you have sent the servants to bed, when your brother knocks. He has brought the candle himself. He sets it on the table between you and sits down where he sat the last time, and this time he keeps both his hands where you can see them. He has been doing some arithmetic, he says. He put down what he was owed on one side and what he was given on the other, and it will no longer come out in his favour, which is a great nuisance, because he had got used to it. Whoever still dines with him will go home if he tells them to. He would have made a good king, he says. He looks at the candle for a while. You are not a bad one.
**Choices:** ① Let it be finished (`arc1_reconciled`; the faction is over, Tomas +15, Lady Corina −6, Princess Nora −4, legitimacy +2). ② Have him say it to the council (`arc1_reconciled`; the faction is over, Tomas +5, Lady Corina −8, legitimacy +5). ③ Send him home (`brother_refused`; the faction's commitment +15, Tomas −25, Princess Nora +4); he does not come again.

### C0-36K · Between Brothers — `chapter · template`
**Trigger:** the first council from month 27 to month 35 at which Tomas thinks well enough of the king (his opinion 20 or more), no promise made to him has been broken, and the faction keeps no secret that the king has yet to hear (`c0_br_brothers`); the knife was seen (`c0_attempt`) and he has not answered for it. **Scene:** It is late, and you have sent the servants to bed, when your brother knocks. He has brought the candle himself. He sets it on the table between you and sits down where he sat the last time, and this time he keeps both his hands where you can see them. The knife that came in with the preacher was Aldwin Reeve's, he says. You may know that much already. He did not send it. He heard of it a week too late to stop it, and he said nothing to you, that week or any week since, because then he would have had to say how he knew. He has carried it about with him for two years. He would like to put it down here, he says, if there is room on the table.
**Choices:** as C0-36; whatever the answer, he has told it (`knife_answered`).

### C0-37 · The Duke Alone — `chapter · template`
**Trigger:** the first council from month 27 to month 35 at which Tomas's faction stands in name only: nobody is in it but himself, or it has fallen back to grumbling (`c0_br_alone`), the petition having been put and answered. **Scene:** {The_steward} has noticed it by the wine. Your brother used to order for twenty, and this quarter he has sent most of it back. Lady Corina now has Thursdays of her own, and Lord Edgar finds that he is wanted at home on that day, by his cattle. Each of them has been to see you, on different mornings, to mention how seldom they ever went. This evening your brother asks you for an hour. He has brought no paper, and nobody with him. He would like to know what you mean to do with him, he says, because he finds that there is no longer anybody else he can ask.
**Choices:** ① Send him home (`tomas_sent_home`; he leaves the court, Tomas −8, legitimacy +3). ② Keep him at court (`tomas_kept_near`; his influence −15, Tomas +4, legitimacy +1). ③ Set him to mend the valley's bridges (`tomas_put_to_work`; 800 gold, Tomas +14, contentment +2, legitimacy −1). Whatever the answer, the faction is over and the first arc is settled (`arc1_marginalized`).

### C0-37G · The Duke Alone — `chapter · template`
**Trigger:** as C0-37 or C0-37S, and Lady Corina or Lord Edgar has left the court or is dead, where neither C0-37SE nor C0-37SC says it. **Scene:** {The_steward} has noticed it by the wine. Your brother used to order for twenty, and this quarter he has sent most of it back. Some of those who drank it are no longer at court, and at his table nobody asks where they are. The others now have Thursdays of their own. Each of them has been to see you, on different mornings, to mention how seldom they ever went. This evening your brother asks you for an hour. He has brought no paper, and nobody with him. He would like to know what you mean to do with him, he says, because he finds that there is no longer anybody else he can ask.
**Choices:** as C0-37.

### C0-37S · The Duke Alone — `chapter · template`
**Trigger:** the first council from month 27 to month 35 at which Tomas's faction stands in name only: nobody is in it but himself, or it has fallen back to grumbling (`c0_br_alone`), the king having struck first (`struck_first`), and Lady Corina not Chancellor. **Scene:** Since your men sat down to breakfast in their halls, Lady Corina and Lord Edgar have come to court every week, so that they may be seen here. They sit at the two ends of one bench. When your brother comes in, each of them finds something to look at. He wishes them good morning, by name, as he always has, and nobody takes the chair next to his. This evening your brother asks you for an hour. He has brought no paper, and nobody with him. He would like to know what you mean to do with him, he says, because he finds that there is no longer anybody else he can ask.
**Choices:** as C0-37.

### C0-37SE · The Duke Alone — `chapter · template`
**Trigger:** as C0-37S, and Lady Corina has left the court or is dead; the crown's men sat in Lord Edgar's hall, and he is at court. **Scene:** Since your men sat down to breakfast in his hall, Lord Edgar has come to court every week, so that he may be seen here. He sits at one end of a bench and leaves the rest of it empty, as if somebody were still coming. When your brother comes in, he finds something to look at. Your brother wishes him good morning, by name, as he always has, and nobody takes the chair next to your brother's. This evening your brother asks you for an hour. He has brought no paper, and nobody with him. He would like to know what you mean to do with him, he says, because he finds that there is no longer anybody else he can ask.
**Choices:** as C0-37.

### C0-37SC · The Duke Alone — `chapter · template`
**Trigger:** as C0-37S, and Lord Edgar has left the court or is dead; the crown's men sat in Lady Corina's hall, and she is at court. **Scene:** Since your men sat down to breakfast in her hall, Lady Corina has come to court every week, so that she may be seen here. She sits at one end of a bench and puts her gloves on the other, so that nobody will join her. When your brother comes in, she finds something to look at. Your brother wishes her good morning, by name, as he always has, and nobody takes the chair next to your brother's. This evening your brother asks you for an hour. He has brought no paper, and nobody with him. He would like to know what you mean to do with him, he says, because he finds that there is no longer anybody else he can ask.
**Choices:** as C0-37.

### C0-38F · The Valley's Answer — `chapter · template`
**Trigger:** the first council from month 26 on once the hungry crowd's story has ended (`c0_br_valley`): fed, and Cassian at liberty (`arc=hungry_crowd:fed`). **Scene:** Nobody has written to you from the Louthton about bread, and it is {the_steward} who mentions it, as one mentions a noise that has stopped. There is bread in the valley. It is there on a Saturday as well as on a Monday, and she has had it counted twice, because she did not care to be the first to say so. Lady Ysolde says that the mill children have begun to leave their crusts, and that she was never so glad to see good food wasted. The Chaplain's pews are full, and he would like to think that it was the preaching. And Cassian the Barefoot is standing in your yard with his hat in his hands. He used to know exactly what to ask you for. He has been there since the morning bell, trying to think of something.
**Choices:** ① Go down, and ask him what else there is (Cassian +12, contentment +3, legitimacy −1). ② Give him the keys, and let him count the stores (legitimacy +3, Cassian +6, the Steward −4). ③ Give the valley a day's holiday (2,000 grain (100 carts), contentment +6, unrest −3, the Steward −3).

### C0-38FH · The Valley's Answer — `chapter · template`
**Trigger:** the first council from month 26 on once the hungry crowd's story has ended (`c0_br_valley`): fed, and Cassian in the cells (`held=char_prophet_cassian`). **Scene:** Nobody has written to you from the Louthton about bread, and it is {the_steward} who mentions it, as one mentions a noise that has stopped. There is bread in the valley. It is there on a Saturday as well as on a Monday, and she has had it counted twice, because she did not care to be the first to say so. Lady Ysolde says that the mill children have begun to leave their crusts. The Chaplain went down to the cells to tell Cassian, because somebody had to. Cassian made him go through it town by town. He asked about the widows, and about the houses at the ends of the lanes. Then he sat for a while, the Chaplain says, with his hands on his knees, and wanted to know whether there was anything left that he was in here for. The Chaplain told him that he would ask.
**Choices:** ① There is nothing. Let him out (he is let go, Cassian +20, the Chaplain +6, unrest −4, contentment +3, legitimacy −1). ② There is. He broke the peace, and bread does not mend it (legitimacy +2, Cassian −12, the Chaplain −8, unrest +2).

### C0-38G · The Valley's Answer — `chapter · template`
**Trigger:** the first council from month 26 on once the hungry crowd's story has ended (`c0_br_valley`): co-opted, through the guild's charter alone. **Scene:** Tessa Marden has brought the Louthton guild's warden up to the council, and nobody can remember where a warden sits, so a chair has been fetched. It is about the scales. The guild fed its own people through the second summer, on some of the crown's grain and a good deal of its own, and ever since then the whole valley has wanted its grain weighed at the guild's warehouse and nowhere else, which makes them the crown's scales in everything but name. They would like the name. There is a new clerk to go with them, at fourpence a day. He had to be asked twice, the warden says, and he cannot be got to wear the shoes. Cassian spent years asking whose hand it was on the door of the stores. On Tuesdays, now, it is his.
**Choices:** ① They may have the name, and the crown's seal on the weights (300 gold, Tessa +8, Cassian +8, contentment +4, legitimacy +1). ② The crown's name, and the crown's man beside them (200 gold, legitimacy +3, Tessa −4, Cassian −4).

### C0-38B · The Valley's Answer — `chapter · template`
**Trigger:** the first council from month 26 on once the hungry crowd's story has ended (`c0_br_valley`): co-opted, through the Church's bread (`church_bread`). **Scene:** The Church has gone on giving bread at its doors in the market towns, and the Chaplain has found out that bread is the easy part. He did not know who needed it. He has therefore done what he swore that he would not do, and asked. Cassian the Barefoot had the list. The two of them now stand at the two ends of one trestle on market days, and hand out loaves, and they have not yet agreed about a single verse. The man is wrong on grace, the Chaplain tells you, and worse than wrong on tithes, and nobody goes home without. He has come to ask you for a licence, so that it may be preached indoors, under a roof, by somebody who can be found afterwards. Cassian will take it, he says. He will do everything that it asks of him except the shoes.
**Choices:** ① Then let him preach barefoot (Cassian +12, the Chaplain +2, contentment +4, unrest −3). ② A licence is a licence. With shoes on (the Chaplain +6, Cassian −4, legitimacy +2).

### C0-38D · The Valley's Answer — `chapter · template`
**Trigger:** the first council from month 26 on once the hungry crowd's story has ended (`c0_br_valley`): co-opted, through the king's answer at the market cross (`prophet_debated`). **Scene:** It began on the day when you stood at the market cross and answered him yourself. He came back the next month, to see whether you would. You did not, but {old_steward} was passing, and she could not let it stand, about the barley. Now it is the first Monday of every month. Cassian the Barefoot says what is wrong, and somebody of the crown's has to get up beside him and say why, and the town decides which of them to cheer. One of the captains lasted for four minutes. Guildmaster Tessa has put out benches. Lady Ysolde has not missed one yet. He would like it written down, Cassian says: that he may ask, and that somebody must come. He has begun to look forward to it, and he does not think that it can be good for him.
**Choices:** ① Write it down: he may ask, and somebody must come (Cassian +12, contentment +5, unrest −4, the Marshal −3, legitimacy −1). ② He may ask. The crown will not be sent for (legitimacy +2, Cassian −6, unrest +1).

### C0-38S · The Valley's Answer — `chapter · template`
**Trigger:** the first council from month 26 on once the hungry crowd's story has ended (`c0_br_valley`): suppressed, the stores having been shut (`gap_shut`), and Cassian at liberty. **Scene:** It is quiet in the valley. The captains report it as good news: no carts turned over, and nobody at the mill yards after dark. {The_steward} has a report as well. Since the stores were shut in the second summer the Louthton has lost forty hearths, and she would like to know whether to go on sending them the tax roll. Lady Ysolde drove down there, and they took off their hats to her, the whole street, and not one of them said good morning. Cassian the Barefoot has come back to the yard where he first preached. He stood there for an hour on Sunday, and nobody had forbidden it. They went past him with their eyes on the ground, as one goes past a man who may ask one for something. He did not have the heart to begin.
**Choices:** ① Open the stores. Late is still something (8,000 grain (400 carts), contentment +8, unrest −3, Cassian +4). ② Have the forty read out in the great church (legitimacy −3, contentment +5, the Chaplain +10, the Marshal −4). ③ Quiet is what the crown asked for (legitimacy +2, contentment −5, the Marshal +4, the Chaplain −8).

### C0-38SH · The Valley's Answer — `chapter · template`
**Trigger:** the first council from month 26 on once the hungry crowd's story has ended (`c0_br_valley`): suppressed, and Cassian in the cells (`held=char_prophet_cassian`). **Scene:** It is quiet in the valley, and in the market towns, and nobody has climbed the steps of a market cross for so long that there is grass between the stones. The captains report it as good news. Lady Ysolde drove down to the Louthton, and they took off their hats to her, the whole street, and not one of them said good morning. The Chaplain has something to report as well, and he does not know under what heading. He goes down to the cells on Mondays. He and Cassian have quarrelled there every Monday since the man was brought in, about grace, and tithes, and whose hand is on the door, and he has come to depend on it. Last Monday Cassian agreed with everything that he said. He came back up the stairs, he tells you, and tried to think what it was that he had won.
**Choices:** ① Let him out, before he agrees with me as well (he is let go, Cassian +10, the Chaplain +8, contentment +5, unrest +4, legitimacy −2). ② Leave him. It is what a cell is for (legitimacy +2, contentment −4, the Chaplain −8, the Marshal +3).

### C0-38W · The Valley's Answer — `chapter · template`
**Trigger:** the first council from month 26 on once the hungry crowd's story has ended (`c0_br_valley`): suppressed by the last month alone: the crown neither shut its stores nor stopped the sermons. **Scene:** It is the end of the third winter, and the valley is quiet. Nobody says that the crown gave nothing. It put grain on the road in the second summer, and the grain was eaten, and then there was another winter. {The_steward} has done the sum in three ways, and what she cannot get out of it is whose fault it is. Cassian the Barefoot has been round the market towns, and has come back by the same road. They heard him out, he says. They stood very close together, and when he had finished nobody cheered, and nobody threw anything, and he saw that they had come because it was warmer. Lady Ysolde asked a baker's wife how things were, and was told that they could not complain. She has been thinking about the word ever since. It is not peace, the Chaplain says. Shouting takes bread.
**Choices:** ① Send down what can be spared (6,000 grain (300 carts), contentment +6, unrest −3, the Steward −3). ② Go down there, and stand in the line (legitimacy +3, contentment +3, Cassian +6, the Marshal −2). ③ The spring will do it (contentment −3, unrest +2, the Chaplain −4).

### C0-39 · A Letter from the North — `chapter · template`
**Trigger:** chained from the lament, month 31: the river road was never closed, and no silver was found on it. **Scene:** Envoy Petra Kolev has asked for the small room and not the hall. {The_steward} has already been paid for the candles in the Envoys' Wing, to the last stub, and through the window you can see the trunks being roped on to a cart. She thanks you for two years of dinners, item by item, as if somebody were going to check it. The letter is from her queen, and it is beautifully written. The Emperor's health is delicate, it says, and he has gone to live in her winter palace, where the air is good. He has been pleased to name her Protector of {empire_realm}, and to let her sign for him in everything that might tire him. She is sure that all his neighbours will wish to come in the spring and kneel to him, and she looks forward to receiving them. The Emperor has put his own name to it, to show that he is content. Under the name, in the same ink and very small, he has added that every window in the palace looks on to the courtyard. Envoy Kolev has watched you read as far as that, and now she is looking at the fire. She has been called home, she says. Her queen does not need an envoy here any longer. She would like to have an answer to carry, and to be on the north road before the snow is.
**Choices:** ① Greet the Protector (`north_acknowledged`; Queen Isabeau +10, Petra +4, the Chaplain −4, legitimacy −3). ② Write to the Emperor, and to nobody else (`emperor_answered`; the Emperor +12, Queen Isabeau −12, the Chaplain +4, legitimacy +3). ③ Send no answer (`letter_unanswered`; Queen Isabeau −4, the Spymaster +4, Petra −3). Every answer sends Petra home (`leave_court`).

### C0-39C · A Letter from the North — `chapter · template`
**Trigger:** chained from the lament, month 31: the king named the sickle at C0-09 (`c0_smuggling_cut`). **Scene:** Envoy Petra Kolev has asked for the small room and not the hall. {The_steward} has already been paid for the candles in the Envoys' Wing, to the last stub, and through the window you can see the trunks being roped on to a cart. Two years ago, she says, you signed her treaty, and then you asked her about the sickle at the foot of the tallies. She has often thought about it since. You were the first king she had met who read to the bottom of the page. The letter is from her queen, and it is beautifully written. The Emperor's health is delicate, it says, and he has gone to live in her winter palace, where the air is good. He has been pleased to name her Protector of {empire_realm}, and to let her sign for him in everything that might tire him. She is sure that all his neighbours will wish to come in the spring and kneel to him, and she looks forward to receiving them. The Emperor has put his own name to it, to show that he is content. Under the name, in the same ink and very small, he has added that every window in the palace looks on to the courtyard. Envoy Kolev has watched you read as far as that, and now she is looking at the fire. She has been called home, she says. Her queen does not need an envoy here any longer. She would like to have an answer to carry, and to be on the north road before the snow is.
**Choices:** as C0-39.

### C0-39S · A Letter from the North — `chapter · template`
**Trigger:** chained from the lament, month 31: the raiders' war chest was found (`war_silver_found`, W-05). **Scene:** Envoy Petra Kolev has asked for the small room and not the hall. {The_steward} has already been paid for the candles in the Envoys' Wing, to the last stub, and through the window you can see the trunks being roped on to a cart. The wax on the letter is red, with a silver sickle pressed into it, and you have both seen it before. Nobody mentions a chest. The letter is from her queen, and it is beautifully written. The Emperor's health is delicate, it says, and he has gone to live in her winter palace, where the air is good. He has been pleased to name her Protector of {empire_realm}, and to let her sign for him in everything that might tire him. She is sure that all his neighbours will wish to come in the spring and kneel to him, and she looks forward to receiving them. The Emperor has put his own name to it, to show that he is content. Under the name, in the same ink and very small, he has added that every window in the palace looks on to the courtyard. Envoy Kolev has watched you read as far as that, and now she is looking at the fire. She has been called home, she says. Her queen does not need an envoy here any longer. She would like to have an answer to carry, and to be on the north road before the snow is.
**Choices:** as C0-39.

### C0-40J · The Chapter's Close — `chapter · template`
**Trigger:** the close of the chapter (`c0_br_close`), Act I having ended on A Just Beginning (`c0_end_just`). **Scene:** {Old_steward} has brought up the crown's roll. One is written every three years, for whoever sits here next, and she would like you to hear it before it is sewn. The first sheet is the year of the bond. It was kept, she reads, and the book went down the long table for everybody to see, and in the valley they tolled the mill bells for an hour. She never found out who started it, and she has put that down as well. Your brother's son was standing by the door. That is not on the sheet, she says, but she remembers his face.
**Choices:** ① And my brother? (the page of the king's brother opens in the same council (`c0_br_close_tomas`)).

### C0-40C · The Chapter's Close — `chapter · template`
**Trigger:** the same, Act I having ended on The Compromising King (`c0_end_compromise`). **Scene:** {Old_steward} has brought up the crown's roll. One is written every three years, for whoever sits here next, and she would like you to hear it before it is sewn. The first sheet is the year of the bond. It was kept, she reads, and the accounts balanced, and nobody was blamed for anything. The writing stops halfway down. She has left the rest of the sheet white, and she does not say why. You know what would go there. So does everybody who sat at this table that winter, and they have all been very civil about it ever since.
**Choices:** as C0-40J.

### C0-40I · The Chapter's Close — `chapter · template`
**Trigger:** the same, Act I having ended on The Iron Crown (`c0_end_iron`). **Scene:** {Old_steward} has brought up the crown's roll. One is written every three years, for whoever sits here next, and she would like you to hear it before it is sewn. The first sheet is the year of the bond. It was kept, she reads, and the mills were built again in stone, and the grain came in on the day it was due. There were four figures in the bond, and two of them were always read out at this table with more pleasure than the others. She has written down all four, and she reads them in one and the same voice, and does not look up.
**Choices:** as C0-40J.

### C0-40W · The Chapter's Close — `chapter · template`
**Trigger:** the same, Act I having ended on The Empty Winter (`c0_end_winter`). **Scene:** {Old_steward} has brought up the crown's roll. One is written every three years, for whoever sits here next, and she would like you to hear it before it is sewn. The first sheet is the year of the bond. Four figures were promised, she reads, and the crown was short. She gets through it in one breath, as one pulls out a splinter. Nobody said a word about it at the time. She remembers that very well, because she had an answer ready, and she had to take it home with her again.
**Choices:** as C0-40J.

### C0-40TR · The Chapter's Close — `chapter · template`
**Trigger:** behind the page of Act I (`c0_br_close_tomas`): the first story ended reconciled. **Scene:** The second sheet is your brother's. She had ruled it for a longer story. There was a party, and there was going to be trouble, and then one night he came up your stairs with a candle, and after that there is nothing to put down. He has been told that he has a sheet. He asked whether he came out of it well, and she told him that he came out of it short. She thinks that he was pleased.
**Choices:** ① And the valley? (the valley's page (`c0_br_close_valley`)).

### C0-40TC · The Chapter's Close — `chapter · template`
**Trigger:** the same: crushed, the Duke taken for his plot. **Scene:** The second sheet is your brother's, and the last thing on it is the number of a cell. She has the date of the hunt, and who was to have been there, and what was written on the paper. All of it is in order. Every Friday somebody sends a basket down to him, with a cloth over it, and the guards let it through. That is not entered anywhere, she says, and she looks out of the window while she says it. She asks whether she ought to leave room under the number.
**Choices:** as C0-40TR.

### C0-40TH · The Chapter's Close — `chapter · template`
**Trigger:** the same: marginalized, by the king's answer to C0-37 (`arc1_marginalized`). **Scene:** The second sheet is your brother's, and it ends with an hour. He asked you for one, and you gave it to him, and he was told what was to become of him. For the rest of it she has gone by the wine. She has how many sat down with him in each quarter, and it only ever goes one way. It is the clearest account that she has ever drawn up, she says. She would have liked it to be about something else.
**Choices:** as C0-40TR.

### C0-40TD · The Chapter's Close — `chapter · template`
**Trigger:** the same: marginalized, by the last month alone. **Scene:** The second sheet is your brother's. For a time it was thought that something would come of him and his friends. She has a good deal about what they said, and at whose table, and in how low a voice, and when she looks for what they did, she cannot find it. Nothing has been settled, either. She has ruled a line under the last entry, and she has done it in lead, which rubs out. She has never done that before.
**Choices:** as C0-40TR.

### C0-40TG · The Chapter's Close — `chapter · template`
**Trigger:** the same: conceded, half of the crown given (`tomas_regent`). **Scene:** The second sheet was to have been your brother's, and he has not got one. Every order since he was given the other chair has two names under it, so she has had to put his doings in among yours. He has read them through already. He was very pleasant about it. He asked for one word to be altered, and it was the word half. The people who come up with petitions used to look from one of you to the other before they began. She has noticed that they do not do it now, and she would sooner not write down which of you they look at.
**Choices:** as C0-40TR.

### C0-40TU · The Chapter's Close — `chapter · template`
**Trigger:** the same: unsettled, the Duke's party at obstruction or beyond when the last month came. **Scene:** The second sheet is your brother's, and it has no end. He has his friends still, and in their halls the crown's orders are received very politely, and put away in a drawer. She has read it over several times, she says, and she cannot tell you whether it is a quarrel or a second government. She would not care to guess in ink. She has left the rest of the sheet white, and laid two clean ones behind it.
**Choices:** as C0-40TR.

### C0-40TV · The Chapter's Close — `chapter · template`
**Trigger:** the second page of the close: crushed, the revolt won (`revolt_won`). **Scene:** The second sheet is your brother's, and most of it is other people. She has the men who went out for him, and the men who went out for you, and she has put them in one column, by their villages, because that is how the letters will have to go. Where it comes to him she has written down what you decided, in the words that you used. She has not added any of her own. It is the longest sheet in the roll, she says. She would be obliged if nobody ever asked her to cast it up.
**Choices:** one answer, which changes nothing, as on every page of the close.

### C0-40TP · The Chapter's Close — `chapter · template`
**Trigger:** the same: marginalized, by the terms of C0-34T ① or C0-34TA ① (`revolt_terms`). **Scene:** The second sheet is your brother's, and it ends at a folding table in a wet field. Everybody was to go home, and nobody was to be asked where he had been. She has kept to that, she says. There is a gap in the dues from their halls, some weeks long, and under the reason for it she has written *weather*. It is the only thing in the whole roll that is not true, and she would like you to know that she knows it.
**Choices:** one answer, which changes nothing, as on every page of the close.

### C0-40TO · The Chapter's Close — `chapter · template`
**Trigger:** the same: unsettled, the revolt still being fought when the last month came. **Scene:** The second sheet is your brother's, and she has stopped in the middle of it, because the war has not. She can give you what it has cost as far as last Friday. After that the messengers come too often for the ink to dry. She has thought about what to write at the top, she says. If it goes one way it will be a rebellion, and if it goes the other it will be the first year of a reign. She has left room for either.
**Choices:** one answer, which changes nothing, as on every page of the close.

### C0-40VF · The Chapter's Close — `chapter · template`
**Trigger:** behind the brother's page (`c0_br_close_valley`): the hungry crowd's story ended fed. **Scene:** The third sheet is the valley's, and it is mostly bread. She has the loaves and the price of them, month by month, and the names of the mills. She had meant to give you only the total, and she reads you all of it. Before there was any bond it was the Brotherhood that fed those people, because the crown did not. She has put that at the top. The one figure is not worth very much, she says, without the other.
**Choices:** ① And the west? (the west's page (`c0_br_close_west`)).

### C0-40VG · The Chapter's Close — `chapter · template`
**Trigger:** the same: co-opted. **Scene:** The third sheet is the valley's, and other people have written on it. She sent it down there to be checked, and it came back with corrections in four different hands, and somebody had added up her column again at the side. It was right the first time, she says. She thinks that they knew that. The people who used to stand outside and shout have been let in to help with the counting, and it turns out that they are very particular. She has not made a fair copy. She is going to have it sewn in as it is.
**Choices:** as C0-40VF.

### C0-40VS · The Chapter's Close — `chapter · template`
**Trigger:** the same: suppressed. **Scene:** The third sheet is the valley's, and it did not take her long. No carts were turned over, and no doors were broken, and nobody came up with a petition. She has the hearths for each of the three years, one under another. She reads you the first number, and then the third. She had a clerk count them again, because she hoped that he had made a mistake. He is a careful boy, she says. She has kept him on.
**Choices:** as C0-40VF.

### C0-40WL · The Chapter's Close — `chapter · template`
**Trigger:** behind the valley's page (`c0_br_close_west`): the enemy holds a town of the crown's today, however the war was judged when it was over (C0-29): a town can fall after that. **Scene:** The fourth sheet is the west's. The captains wrote it between them, and she has corrected the spelling. It has a town in it that pays its dues to {raider_realm}. She has kept the column open all the same, and she reads you what used to be in it. The captain who sits there now has written to her twice, to ask for the town's old books, so that he can do the thing properly. She has not answered him. It can be got back, the captains have put at the bottom. She did not have to correct that. He has had practice in writing it.
**Choices:** ① And the north? (the north's page (`c0_br_close_north`)).

### C0-40WR · The Chapter's Close — `chapter · template`
**Trigger:** the same: no town is in the enemy's hands today, and the war was judged `border_lost`. **Scene:** The fourth sheet is the west's. The captains wrote it between them, and she has corrected the spelling. The war there went on after it ought to have been over, and there was a council that sat down without a peace. He has not left that out. But tonight every town in the west has your colours on its wall, and he has put that at the very top, by itself, although it came last. She told him that a roll goes by the order of the days. He said that he knew it did.
**Choices:** as C0-40WL.

### C0-40WB · The Chapter's Close — `chapter · template`
**Trigger:** the same: `border_burned`, or a better end after which a town fell and came back. **Scene:** The fourth sheet is the west's. The captains wrote it between them, and she has corrected the spelling. They came, and they took what they could carry, and they were got rid of. The fighting is his, and it fills one side. The other side is hers. It has the barns and the roofs, a line to each, and she had to write small. People have gone back there to live. She knows it, she says, because they have begun to ask her for things again. It is mostly nails.
**Choices:** as C0-40WL.

### C0-40WT · The Chapter's Close — `chapter · template`
**Trigger:** the same: `spears_turned`, or `spears_never_came` and they fought, besieged or raided after all; no town fell. **Scene:** The fourth sheet is the west's. The captains wrote it between them, and it is four lines long. They came over the border, it says, and they were sent home, and no gate was opened to them. She asked him whether he would not like to say a little more. He took it away and thought about it for a day, and he brought it back with the date on it. There is another sheet sewn in behind, with names. She would like you to know that it is there, she says. She does not read it out.
**Choices:** as C0-40WL.

### C0-40WN · The Chapter's Close — `chapter · template`
**Trigger:** the same: `spears_never_came`, and nothing has come since. **Scene:** The fourth sheet is the west's, and there is hardly anything on it. There was going to be a war, and everybody was ready for it, and there was no battle. The captains were asked to write it up, and they sent her a list of what had been eaten. She has tried to say it better. A roll has no place in it for a thing that did not happen, she says, so she has put it under expenses. It is the largest sum on the page, and she finds that she does not mind it.
**Choices:** as C0-40WL.

### C0-40NP · The Chapter's Close — `chapter · template`
**Trigger:** behind the west's page (`c0_br_close_north`), the chapter's last: the Protector was greeted (`north_acknowledged`). **Scene:** The last sheet is the north's, and there is one line on it. You wished the Protector a mild winter. She has written back to thank you, and it is a kind letter. {neighbor_realm} will expect you in the second week of spring, with not too many horses. Another paper had been folded up inside, very small. The Emperor sends his regards. He can see the road to {player_realm} from his windows, he says, and there is a great deal on it lately, and all of it is going one way. She squares the five sheets, and asks whether she may have them sewn.
**Choices:** ① The reign goes on (`chapter_closed`: the chapter is over, and the reign plays on).

### C0-40NPW · The Chapter's Close — `chapter · template`
**Trigger:** as C0-40NP, where the close comes after the winter. **Scene:** The last sheet is the north's, and there is one line on it. You wished the Protector a mild winter. She has written back to thank you, and it is a kind letter. She had put you down for the second week of spring, with not too many horses. She has heard about your brother, and she begs you not to think of the journey. One can kneel to the Emperor at any time of the year, she says, and he is always at home. Another paper had been folded up inside, very small. The Emperor sends his regards. He can see the road to {player_realm} from his windows, he says, and he has been looking for you on it. There is a great deal on it lately, but all of it is going the other way. She squares the five sheets, and asks whether she may have them sewn.
**Choices:** as C0-40NP.

### C0-40NE · The Chapter's Close — `chapter · template`
**Trigger:** the same: the Emperor was written to (`emperor_answered`). **Scene:** The last sheet is the north's. You wrote to the Emperor, and to nobody else, and from {neighbor_realm} nobody else has written back. But a carter came to the kitchen door on Tuesday with a lady's glove, and said that you would know it. There was a paper in the thumb. The Emperor is well, it says, in very small writing. He has little to do but count what goes by under his windows, and since you were kind enough to ask, it was sixty wagons last week, covered, on the road to {player_realm}. She squares the five sheets, and asks whether she may have them sewn.
**Choices:** as C0-40NP.

### C0-40NS · The Chapter's Close — `chapter · template`
**Trigger:** the same, and where nothing else holds: no answer was sent (`letter_unanswered`). **Scene:** The last sheet is the north's. You sent no answer, and she has written that down, because it was one. There has been no letter from {neighbor_realm} since. There have been merchants. They are very civil, and they hardly ask the price of anything, and three of them have wanted to know how deep the river is below the bridge. They pay in new silver. The Emperor used to look straight out of his coins, as if he were about to speak to you. On these he has been turned to face the wall. She squares the five sheets, and asks whether she may have them sewn.
**Choices:** as C0-40NP.

---

## Branch tables

`data/story/chapter_branches.csv`, evaluated top to bottom; the first rule whose `requires` holds wins. Every table ends in an `always` rule, so no branch can dead-end by accident.

| branch | rule | goes to |
|---|---|---|
| `c0_br_spy` | `flag=c0_council_heard` | C0-03L |
| | `trait_of=spymaster:schemer` | C0-03A |
| | `always` | C0-03L |
| `c0_br_guard` | `flag=c0_hall_searched` | C0-04S |
| | `always` | C0-04A |
| `c0_br_charter` | `held=char_prophet_cassian` | C0-08S |
| | `always` | C0-08 |
| `c0_br_tax` | `flag=c0_warden_tomas` | C0-10 |
| | `flag=c0_seed_lent` | C0-11H |
| | `always` | C0-11T |
| `c0_br_harvest` | `flag=c0_seed_lent` | C0-11HK |
| | `always` | C0-11TK |
| `c0_br_offer` | `flag=c0_ledger_public` | C0-06P |
| | `always` | C0-06 |
| `c0_br_reckoning` | `flag=c0_ledger_public` **and** `flag=c0_warden_tomas` | C0-12P, the next month |
| | `flag=c0_ledger_shown` | C0-12P, the next month |
| | `flag=c0_ledger_public` | C0-12P, in two months |
| | `flag=c0_warden_tomas` | C0-12, the next month |
| | `always` | C0-12, in two months |
| `c0_br_ending` (C0-12, C0-12P ①) | iron bond kept **and** `flag=c0_path_suppress` **and** `flag=c0_ledger_shown` | C0-15P The Iron Crown |
| | iron bond kept **and** `flag=c0_path_suppress` | C0-15 The Iron Crown |
| | bond kept **and** `flag=c0_ledger_shown` **and** `flag=c0_warden_crown` | C0-13K A Just Beginning |
| | bond kept **and** `flag=c0_ledger_shown` | C0-13 A Just Beginning |
| | bond kept, no charter **and** `held=char_prophet_cassian` | C0-14LH The Compromising King |
| | bond kept, no charter | C0-14L The Compromising King |
| | bond kept | C0-14 The Compromising King |
| | `flag=c0_ledger_shown` | C0-16P The Empty Winter |
| | `always` | C0-16 The Empty Winter |
| `c0_br_spared` (C0-12P ② ③) | iron bond kept **and** `flag=c0_path_suppress` | C0-15 |
| | bond kept, no charter **and** `held=char_prophet_cassian` | C0-14LH |
| | bond kept, no charter | C0-14L |
| | bond kept | C0-14P The Compromising King |
| | `always` | C0-16 |
| `c0_br_newyear` (the endings) | `flag=c0_end_just` **and** `flag=c0_betrothal` | C0-20JN, the next month |
| | `flag=c0_end_just` | C0-20J |
| | `flag=c0_end_compromise` **and** `flag=c0_betrothal` | C0-20CN |
| | `flag=c0_end_compromise` | C0-20C |
| | `flag=c0_end_iron` **and** `flag=c0_betrothal` | C0-20IN |
| | `flag=c0_end_iron` | C0-20I |
| | `flag=c0_betrothal` | C0-20WN |
| | `always` | C0-20W |
| `c0_br_knife` (C0-20) | `flag=c0_knife_hunt` **and** `holds=chancellor:char_chancellor` | C0-20K, in the same council |
| | `flag=c0_knife_hunt` | C0-20KC, in the same council |
| | `flag=foray_silver_seen` | C0-21S, the next month |
| | `always` | C0-21, the next month |
| `c0_br_muster` (C0-20K, C0-20KC) | `flag=foray_silver_seen` | C0-21S, the next month |
| | `always` | C0-21, the next month |
| `c0_br_petition` (Tomas's faction, `FactionSystem`) | `law>=tax_rate:4` | C0-23, in the same council |
| | `!law=church_policy:endow` | C0-23C |
| | `always` | C0-23P |
| `c0_br_obstruction` (Tomas's faction, `FactionSystem`) | `host_out=main\|reserve` | C0-24W, in the same council |
| | `always` | C0-24 |
| `c0_br_conspiracy` (Tomas's faction, `FactionSystem`; asked again each month until a scene opens) | `seat_filled=spymaster` **and** `flag=war_chest_kept` **and not** `at_court=char_lady_corina` | C0-32CG, in the same council |
| | `seat_filled=spymaster` **and** `flag=war_chest_kept` | C0-32C, in the same council |
| | `flag=queen_secret` | C0-32Q, in the same council |
| | `seat_filled=spymaster` **and** `action_since=SPY_MISSION:6` **and not** `at_court=char_lady_corina` | C0-32G, in the same council |
| | `seat_filled=spymaster` **and** `action_since=SPY_MISSION:6` | C0-32, in the same council |
| | `always` | nothing |
| `c0_br_revolt` (Tomas's faction, as it takes up arms) | `flag=conspiracy_named` | C0-34K, in the same council |
|  | `faction_was=half_brother:conspiracy` **and** `faction_in=half_brother:char_lady_corina` **and** `flag=spears_rode` **and not** `heard=c0_32\|c0_32c\|c0_32q\|c0_32g\|c0_32cg` | C0-34A |
|  | `faction_was=half_brother:conspiracy` **and** `faction_in=half_brother:char_lady_corina` **and not** `heard=c0_32\|c0_32c\|c0_32q\|c0_32g\|c0_32cg` | C0-34 |
|  | `always` | C0-34O |
| `c0_br_revolt_marshal` (behind the opening) | `faction_in=half_brother:char_marshal` | C0-34B, in the same council |
|  | `holds=marshal:char_marshal` **and** `faction_in=half_brother:char_lord_edgar` | C0-34M |
|  | `holds=steward:char_steward` **and** `faction_in=half_brother:char_queen` **and not** `flag=queen_husband\|queen_secret` | C0-34Q |
|  | `faction_in=half_brother:char_queen` **and not** `flag=queen_husband\|queen_secret` | C0-34QC |
|  | `faction_in=half_brother:char_princess` | C0-34D |
|  | `at_court=char_princess` | C0-34N |
|  | `always` | nothing |
| `c0_br_revolt_queen` (behind the Marshal) | `holds=steward:char_steward` **and** `faction_in=half_brother:char_queen` **and not** `flag=queen_husband\|queen_secret` | C0-34Q, in the same council |
|  | `faction_in=half_brother:char_queen` **and not** `flag=queen_husband\|queen_secret` | C0-34QC |
|  | `faction_in=half_brother:char_princess` | C0-34D |
|  | `at_court=char_princess` | C0-34N |
|  | `always` | nothing |
| `c0_br_revolt_nora` (behind the Queen) | `faction_in=half_brother:char_princess` | C0-34D, in the same council |
|  | `at_court=char_princess` | C0-34N |
|  | `always` | nothing |
| `c0_br_son` (Tomas's faction, asked again each month until a scene opens) | `held=char_aymer` **and** `revolt=half_brother:open:1` **and** `rebel_houses>=2` **and** `faction_in=half_brother:char_lord_edgar` | C0-34S, in the same council |
|  | `held=char_aymer` **and** `revolt=half_brother:open:1` **and** `rebel_houses>=2` | C0-34SH |
|  | `held=char_aymer` **and** `revolt=half_brother:open:1` | C0-34SG |
|  | `always` | nothing |
| `c0_br_parley` (Tomas's faction, asked again each month until a scene opens) | `revolt=half_brother:open:1` **and** `law=truce_days:on` **and** `law=envoys:on` **and** `held=char_aymer` | C0-34TA, in the same council |
|  | `revolt=half_brother:open:1` **and** `law=truce_days:on` **and** `law=envoys:on` | C0-34T |
|  | `always` | nothing |
| `c0_br_won` (Tomas's faction, asked again each month until a scene opens) | `revolt=half_brother:won` **and** `held=char_aymer` | C0-34VA, in the same council |
|  | `revolt=half_brother:won` | C0-34V |
|  | `always` | nothing |
| `c0_br_after_queen` (behind the end, won or on terms) | `flag=queen_sealed` | C0-34QH, in the same council |
|  | `flag=queen_signed` | C0-34QS |
|  | `flag=queen_column` | C0-34QA |
|  | `flag=brandt_struck` **and not** `dead=char_marshal` | C0-34BX |
|  | `flag=brandt_over` **and not** `dead=char_marshal`, `seat_filled=marshal` | C0-34BL |
|  | `flag=brandt_over` **and not** `dead=char_marshal` | C0-34BM |
|  | `flag=nora_defected` **and not** `at_court=char_princess`, `dead=char_princess` | C0-34VN |
|  | `always` | nothing |
| `c0_br_after_marshal` (behind the Queen) | `flag=brandt_struck` **and not** `dead=char_marshal` | C0-34BX, in the same council |
|  | `flag=brandt_over` **and not** `dead=char_marshal`, `seat_filled=marshal` | C0-34BL |
|  | `flag=brandt_over` **and not** `dead=char_marshal` | C0-34BM |
|  | `flag=nora_defected` **and not** `at_court=char_princess`, `dead=char_princess` | C0-34VN |
|  | `always` | nothing |
| `c0_br_after_nora` (behind Ser Brandt) | `flag=nora_defected` **and not** `at_court=char_princess`, `dead=char_princess` | C0-34VN, in the same council |
|  | `always` | nothing |
| `c0_br_lost` (Tomas's faction, asked again each month until a scene opens) | `faction>=half_brother:deposition` | nothing |
|  | `revolt=half_brother:lost` **and** `faction_in=half_brother:char_princess` | C0-35N |
|  | `revolt=half_brother:lost` | C0-35 |
|  | `always` | nothing |
| `c0_br_horses` (Tomas's faction, asked again each month until a scene opens) | `revolt=half_brother:open` | nothing |
| | `heard=c0_32\|c0_32c\|c0_32q\|c0_32g\|c0_32cg` | nothing |
| | `faction>=half_brother:obstruction` **and** `heard=c0_24\|c0_24w` | C0-32S, in the same council |
| | `always` | nothing |
| `c0_br_cousins` (Tomas's faction, asked again each month until a scene opens) | `revolt=half_brother:open` | nothing |
| | **neither** `flag=aymer_resentful` **nor** `faction>=half_brother:conspiracy` | nothing |
| | `flag=nora_told` | C0-33, in the same council |
| | `flag=malvern_shamed` | C0-33S, in the same council |
| | `flag=malvern_secret_buried` **and** `opinion>=char_princess:0` | C0-33D, in the same council |
| | `flag=malvern_secret_buried` | C0-33N, in the same council |
| | `always` | nothing |
| `c0_br_brothers` (Tomas's faction, asked again each month until a scene opens) | `revolt=half_brother:open` | nothing |
| | `opinion>=char_duke_tomas:20` **and** `promises_kept=char_duke_tomas` **and** `flag=c0_attempt` **and not** `flag=knife_answered`, `flag=nora_defected` | C0-36K, in the same council |
| | `opinion>=char_duke_tomas:20` **and** `promises_kept=char_duke_tomas` **and not** `flag=nora_defected` | C0-36, in the same council |
| | `always` | nothing |
| `c0_br_alone` (Tomas's faction, asked again each month until a scene opens) | `revolt=half_brother:open` | nothing |
| | `faction_spent=half_brother` **and** `flag=struck_first` **and** `at_court=char_lord_edgar` **and not** `flag=struck_ashvale_only`, `at_court=char_lady_corina`, `flag=nora_defected` | C0-37SE, in the same council |
| | `faction_spent=half_brother` **and** `flag=struck_first` **and** `at_court=char_lady_corina` **and not** `flag=struck_harrow_only`, `at_court=char_lord_edgar`, `holds=chancellor:char_lady_corina`, `flag=nora_defected` | C0-37SC, in the same council |
| | `faction_spent=half_brother` **and** `flag=struck_first\|petition_granted\|petition_split\|petition_refused` **and not** `at_court=char_lady_corina`, `flag=nora_defected` | C0-37G, in the same council |
| | `faction_spent=half_brother` **and** `flag=struck_first\|petition_granted\|petition_split\|petition_refused` **and not** `at_court=char_lord_edgar`, `flag=nora_defected` | C0-37G, in the same council |
| | `faction_spent=half_brother` **and** `flag=struck_first` **and not** `flag=struck_ashvale_only\|struck_harrow_only`, `holds=chancellor:char_lady_corina`, `flag=nora_defected` | C0-37S, in the same council |
| | `faction_spent=half_brother` **and** `flag=struck_first\|petition_granted\|petition_split\|petition_refused` **and not** `flag=nora_defected` | C0-37, in the same council |
| | `always` | nothing |
| `c0_br_valley` (the hungry crowd's story, once, when it has ended) | `revolt=half_brother:lost`: the king has lost the crown | nothing |
| | `arc=hungry_crowd:fed` **and** `held=char_prophet_cassian` | C0-38FH, in the same council |
| | `arc=hungry_crowd:fed` | C0-38F |
| | `arc=hungry_crowd:co_opted` **and** `flag=church_bread` | C0-38B |
| | `arc=hungry_crowd:co_opted` **and** `flag=prophet_debated` | C0-38D |
| | `arc=hungry_crowd:co_opted` | C0-38G |
| | `arc=hungry_crowd:suppressed` **and** `held=char_prophet_cassian` | C0-38SH |
| | `arc=hungry_crowd:suppressed` **and** `flag=gap_shut` | C0-38S |
| | `always` | C0-38W |
| `c0_br_gap2` (C0-22) | `flag=brotherhood_underground` | C0-25U, in three months |
| | `flag=c0_charter` | C0-25G |
| | `flag=c0_charter_tithe` | C0-25G |
| | `flag=c0_martyr` | C0-25M |
| | `held=char_prophet_cassian` | C0-25L |
| | `always` | C0-25 |
| `c0_br_sermons` (C0-25 and its variants) | `unrest>30` **or** `peasant_contentment<35`, **and** `held=char_prophet_cassian` (two rules) | C0-26H, the next month |
| | `unrest>30` **or** `peasant_contentment<35` (two rules) | C0-26, the next month |
| | `always` | nothing |
| `c0_br_counting` (C0-25 and its variants) | `flag=coup_pending` | C0-27W, in two months |
| | `treasury<4000` | C0-27, in two months |
| | `always` | nothing |
| `c0_27w`, read as C0-27W opens | `faction_left=half_brother:char_queen` **and** `treasury<4000`: she was found, and bought away, and the crown is short | C0-27, in its place |
| | `faction_left=half_brother:char_queen` | nothing |
| | `faction_seen=half_brother:char_queen`: she was found | C0-27K, in its place |
| | `always` | C0-27W |
| `c0_br_funeral` (C0-30) | `flag=malvern_shamed` **and** `flag=c0_betrothal` | C0-31SN, the next month |
| | `flag=malvern_shamed` | C0-31S |
| | `flag=nora_told` **and** `flag=c0_betrothal` | C0-31TN |
| | `flag=nora_told` | C0-31T |
| | `flag=c0_betrothal` | C0-31N |
| | `always` | C0-31 |
| `c0_br_lament` (C0-31 and its variants) | `flag=gap_shut` **or** `flag=sermons_stopped` (two rules) | C0-31C, in the same council |
| | `flag=gap_fed` | C0-31F, in the same council |
| | `always` | C0-31G, in the same council |
| `c0_br_close` (the chapter's close, once, when all three stories have ended) | `revolt=half_brother:lost`: the king has lost the crown | nothing |
| | `flag=c0_end_just` | C0-40J, in the same council |
| | `flag=c0_end_compromise` | C0-40C |
| | `flag=c0_end_iron` | C0-40I |
| | `always` | C0-40W |
| `c0_br_close_tomas` (C0-40's first page) | `arc=half_brother:reconciled` | C0-40TR, in the same council |
| | `arc=half_brother:crushed` **and** `revolt=half_brother:won` | C0-40TV |
| | `arc=half_brother:crushed` | C0-40TC |
| | `flag=tomas_regent`: the first story ended conceded, or the terms were made in the council of the deadline itself | C0-40TG |
| | `flag=revolt_terms`: the same, marginalized | C0-40TP |
| | `arc=half_brother:marginalized` **and** `flag=arc1_marginalized` | C0-40TH |
| | `arc=half_brother:marginalized` | C0-40TD |
| | `arc=half_brother:unsettled` **and** `revolt=half_brother:open` | C0-40TO |
| | `always` | C0-40TU |
| `c0_br_close_valley` (its second) | `arc=hungry_crowd:fed` | C0-40VF, in the same council |
| | `arc=hungry_crowd:co_opted` | C0-40VG |
| | `always` | C0-40VS |
| `c0_br_close_west` (its third) | `town_held` of any host | C0-40WL, in the same council |
| | `arc=spears:border_lost` | C0-40WR |
| | `arc=spears:border_burned` **or** `town_lost=main\|reserve` (two rules) | C0-40WB |
| | `arc=spears:spears_turned` **or** `host_came_on=main\|reserve` (two rules) | C0-40WT |
| | `always` | C0-40WN |
| `c0_br_close_north` (its fourth) | `flag=north_acknowledged` **and not** `season=winter` | C0-40NPW, in the same council |
| | `flag=north_acknowledged` | C0-40NP |
| | `flag=emperor_answered` | C0-40NE |
| | `always` | C0-40NS |
| `c0_br_graveside` (the lament) | `seat_filled=spymaster` | C0-31Q, the next month |
| | `always` | nothing |
| `c0_br_letter` (the lament) | `flag=war_silver_found` | C0-39S, six months on |
| | `flag=c0_smuggling_cut` | C0-39C |
| | `always` | C0-39 |

C0-30 needs no branch: every answer to C0-25 and its variants schedules it six months on, whether or not a sermon comes in between.

The *iron bond* is the bond of a king who burned the mills: the purse and the stores at the same lines, unrest below 35, and contentment not read at all. The other two figures are read only as whether the valley is quiet.

C0-10 costs a month, so the reckoning waits one month after a late harvest and two after a harvest on time: every road reads the bond in month 11.

Repression is checked before the ledger on purpose: burning the mills cannot be redeemed by producing the truth afterwards.

**No fork is a hidden die.** The design rule the random pool follows — gate the *option*, never roll where the player cannot see (`game_story/RANDOM_EVENTS.md`) — holds here. The knife in the side chamber is not bad luck: a veteran captain offers, in the open, to empty the room first, and C0-04A is what happens to a king who did not take him up on it (or has no veteran at his door). And the Spymaster's fork is the first hour of the reign coming back: Quill is `paranoid` and `lowborn`, and a king who let every office speak before he did has earned a straight report, where a king who called for the books and the oaths has taught him to keep his own counsel.

## Paths

Walked exhaustively by `tests/kernel/council/test_chapter_zero.gd`, four times over — with the year's four figures kept and lost, and with the foray's silver seen and not — and both ways where the crowd's line is read: **3,824,804,759,040 distinct paths**, every one of the 22 beats of Act I, its eight variants and the 33 entries after them reached, every ending reached, no path on which a scene states what that path denies (`docs/design/PROLOGUE_ACTS.md` §3.6), no beat that leads nowhere and no beat that can have every choice gated off.

## What the chapter leaves behind

Every flag the chapter sets, and who may read it (the war beats' own are below the table). The ones the chain reads itself are marked; the rest are the record of what the player did, for Acts II and III, for the random pool (`trigger: flag=...`) and for the endings' own prose.

| flag | set by | meaning |
|---|---|---|
| `c0_council_heard` | C0-01 ① | **read by `c0_br_spy`** — the king let every office speak before he did |
| `c0_path_suppress` | C0-02 ① | **read by `c0_br_ending`** — the mills were burned |
| `c0_path_investigate` / `c0_path_summon` | C0-02 ②③④ | which road was taken |
| `c0_hall_searched` | C0-02 ④ | **read by `c0_br_guard`** — the captain emptied the room first |
| `c0_ledger_held` | C0-03S ②, C0-03L, C0-03A ②, C0-04S, C0-04A | **read by three choices' `requires`** — the king has the book |
| `c0_ledger_burned` / `c0_ledger_quill` | C0-03S ①, C0-03A ① | the two roads that never open it |
| `c0_ledger_public` / `c0_ledger_secret` / `c0_ysolde_told` | C0-05 | **the first is read by `c0_br_offer` and `c0_br_reckoning`, the last by C0-09 ①** — what was done with the truth in summer |
| `held=char_prophet_cassian` (`hold`, `free`) | C0-04S ②, C0-26 ①; let go by C0-08S ①, C0-25L ②, C0-25M ②, C0-26H ③, C0-38FH ①, C0-38SH ① | **read by `c0_br_charter`, `c0_br_ending`, `c0_br_spared`, `c0_br_gap2`, `c0_br_sermons`, `c0_br_valley` and `chapter_arcs.csv`** — the preacher is in the cells |
| `c0_attempt` | C0-04S, C0-04A | someone paid for a knife: set on both summons paths, and on no other (`docs/design/PROLOGUE_ACTS.md` §3.7) |
| `c0_knife_hunt` | C0-04A ① | **read by `c0_br_knife`** — the king paid Quill to find who paid for it, and has his answer in C0-20K or C0-20KC |
| `c0_warden_tomas` | C0-06 ①, C0-06P ① | **read by `c0_br_tax` and `c0_br_reckoning`** — the granary keys stayed in his hand |
| `c0_warden_crown` / `c0_warden_split` | C0-06 ②③, C0-06P ②③ | **the first is read by `c0_br_ending`** — who holds them instead |
| `c0_seed_lent` | C0-07 ① | **read by `c0_br_harvest` and `c0_br_tax`** — the valley was fed through the gap |
| `c0_charter` / `c0_charter_tithe` | C0-08, C0-08S | **read by `c0_br_ending`, `c0_br_spared` and `c0_br_gap2`** — the Louthton weavers hold a crown charter |
| `c0_martyr` | C0-08S ③ | **read by `c0_br_gap2`** — a preacher was tried for preaching, whether or not he is still held |
| `c0_betrothal` / `c0_betrothal_refused` | C0-09 ①② | **the first is read by `c0_br_newyear` and `c0_br_funeral`** — what was done with the king's cousin |
| `c0_ysolde_betrayed` | C0-09 ①, where `c0_ysolde_told` is set | she told the king about her dowry, and he sent her north for a coffer |
| `c0_smuggling_cut` | C0-09 ③ | the northern grain road is closed |
| `c0_harvest_counted` | C0-11H, C0-11T, C0-11HK, C0-11TK, every choice | **read by `data/council/concerns.csv`** — the Steward no longer says the harvest is still to come |
| `c0_ledger_shown` | C0-10 ③, C0-12 ①, C0-12P ① | **read by `c0_br_reckoning` and `c0_br_ending`** — the book was read out |
| `c0_ledger_sold` | C0-12 ② | it was sold back for silence |
| `c0_end_just` / `c0_end_compromise` / `c0_end_iron` / `c0_end_winter` | the endings | **the first three are read by `c0_br_newyear`** — which one was reached |
| `aymer_resentful` | C0-13, C0-13K | the Warden's son saw his father broken in open council: **read by `c0_br_cousins`**, and by what Aymer asks for in C0-33 |
| `tomas_retired` | C0-14, C0-14P, C0-14L, C0-14LH | he went quietly, with his lands and his health |
| `brotherhood_underground` | C0-15 | **read by `c0_br_gap2`** — the Sheaf went under the floorboards |
| `coup_pending` | C0-16 | three riders, three colours, one lit window |
| `knife_traced` | C0-20K, C0-20KC | the king holds the proof that the Chancellor paid for the knife |
| `held=char_chancellor` (`hold`) | C0-20K ①, C0-20KC | Aldwin Reeve is in the crown's cells |
| `nora_west` / `nora_heir` / `nora_ranks` | C0-22 ①②③ | what the king gave his daughter: the west when they come, the place beside his, or the command she had |
| `wax_paid` / `wax_stopped` / `wax_asked` | C0-22W ①②③ | what the king did about a payment of wax that nobody could explain. For a later chapter: no scene of the prologue reads it |
| `seal_asked` / `seal_offered` / `seal_left` | C0-22E ①②③ | what he did about the seal that is missing from the deed of resignation. For a later chapter: no scene of the prologue reads it |
| `petition_granted` / `petition_split` / `petition_refused` | C0-23 ①②③ | how the king answered the lords' demand. `petition_granted` takes from the faction's power (`faction_leverage.csv`) |
| `obstruction_bought` / `crown_officers` / `obstruction_named` | C0-24 ①②③ | what the king did about it. The first takes from the faction's power; while the second holds, its houses hold back no dues and lay no decree aside (`factions.csv`, `enforced_by`) |
| `weighhouse_salt` / `guild_money` / `queen_asked` | C0-27 ①②③ | who paid for the army of the second wave |
| `queen_husband` / `queen_house` / `queen_secret` | C0-27W and C0-27K ①②③ | what the Queen chose, or was asked to: her husband, her house, or both in secret. **The last is read by `c0_br_conspiracy`** |
| `held=char_duke_tomas` (`hold`) / `arc1_crushed` | C0-32 ① | Tomas is in the crown's cells, and his faction is over: the first arc is settled |
| `conspiracy_named` | C0-32 ② | the king asked him for the pen |
| `struck_first` | C0-32 ③ | **read by `c0_br_alone`** — the crown's men sat down in Ashvale's and Harrow's halls |
| `struck_ashvale_only` / `struck_harrow_only` | C0-32 ③, where one of the two is gone | **read by `c0_br_alone`** — the men sat in that one hall |
| `tomas_regent` | C0-32 ④, C0-34T ②, C0-34TA ② | Tomas has half of the crown |
| `revolt_fled` / `tomas_let_go` | C0-34 ②③ | how the king got out of Ashvale. For a later chapter: no scene of the prologue reads it |
| `marshal_kept` / `marshal_stood_down` | C0-34M ①② | whether Ser Brandt kept his baton. For a later chapter |
| `brandt_over` / `brandt_struck` | C0-34B, every choice / ③ | **read by `c0_br_after_marshal`** — Ser Brandt went over, and his name was struck off |
| `queen_column` / `queen_signed` / `queen_sealed` | C0-34Q, C0-34QC ①②③ | **read by `c0_br_after_queen`** — what the king did with the Queen's list |
| `nora_sword_sent` / `nora_vanguard` | C0-34D ① / C0-34N ① | what the king gave his daughter when the war began. For a later chapter |
| `revolt_terms` | C0-34T ①, C0-34TA ① | **read by the first arc and by `c0_br_close_tomas`** — everybody went home |
| `revolt_won` | C0-34V and C0-34VA, every choice | **read by the first arc** — the revolt was beaten |
| `tomas_executed` / `tomas_exiled` | C0-34V and C0-34VA ①③ | what became of him; ② is `held=char_duke_tomas`. For a later chapter |
| `queen_home` / `queen_away` / `queen_tried` | C0-34QA, C0-34QS, C0-34QH ①②③ | what became of the Queen. For a later chapter |
| `brandt_home` / `brandt_away` / `brandt_tried` | C0-34BM, C0-34BL, C0-34BX ①②③ | what became of Ser Brandt. For a later chapter |
| `nora_home` / `nora_housed` / `nora_tried` | C0-34VN ①②③ | what became of Nora. For a later chapter |
| `ledger_answered` | C0-32 ①, C0-32C ① | the ledger from Quill's strongbox was read out |
| `knife_answered` | C0-32 ②, C0-36K | **read by `c0_br_brothers`** — Tomas has said what he knew of the knife |
| `arc1_reconciled` | C0-36 ①②, C0-36K ①② | the king and his brother made their peace: the first arc is settled |
| `offer_exposed` | C0-33, C0-33S, C0-33D | the king knows what Tomas offered his daughter: the faction is weaker (`faction_leverage.csv`) |
| `nora_defected` | C0-33N | **read by `c0_br_brothers` and `c0_br_alone`**, which do not open once she has gone over: Tomas has no need of peace, and he is not alone |
| `aymer_home` / `held=char_aymer` (`hold`) / `aymer_kings` | C0-33 ①②③ and its variants | what became of Aymer: with his father, the king's hostage (the faction is weaker, `faction_leverage.csv`), or at the king's side |
| `brother_refused` | C0-36 ③, C0-36K ③ | the king sent him back down the stairs |
| `arc1_marginalized` | C0-37 and its variants | Tomas has no party left: the first arc is settled |
| `tomas_sent_home` / `tomas_kept_near` / `tomas_put_to_work` | C0-37 and its variants ①②③ | what became of him |
| `gap_fed` / `gap_shared` / `gap_shut` | C0-25 and its variants ①②③ | what the king made of the second gap: the crown fed them, let them feed themselves with its help, or stopped it (C0-25M's two last answers are one, by the law). **The first and the last are read by `c0_br_lament`, the last by `c0_br_valley`**, and the last two by `chapter_arcs.csv` |
| `sermons_stopped` | C0-26 ①, C0-26H ① | **read by `c0_br_lament` and `chapter_arcs.csv`** — the sermons were ended by arrests |
| `church_bread` | C0-26 ②, C0-26H ② | **read by `c0_br_valley` and `chapter_arcs.csv`** — the Church was endowed, and gives bread in the market towns |
| `prophet_debated` / `prophet_grievance` | C0-26 ③④, C0-26H ③④ (and EV-10, in an older save) | **read by `chapter_arcs.csv`, the first by `c0_br_valley`** — the king answered the sermon himself, or nobody answered it |
| `nora_told` / `malvern_secret_buried` / `malvern_shamed` | C0-30 ①②③ | **the first and the last are read by `c0_br_funeral`** — who learned how Elene O-kala died: Nora from her father, nobody, or the whole court. C0-33 reads the second |
| `north_acknowledged` / `emperor_answered` / `letter_unanswered` | C0-39 ①②③ | how the king answered the north: its queen as Protector, the Emperor himself, or nobody. **Read by `c0_br_close_north`** |
| `chapter_closed` | C0-40NP, C0-40NPW, C0-40NE, C0-40NS | **read by `chapter_cards.csv` and `story_people.csv`** — the roll has been read to its end: the chapter is over, and the reign plays on |

The war beats (`war_events.md`) set these:

| flag | set by | meaning |
|---|---|---|
| `foray_silver_seen` | W-02T | **read by the branches to C0-21**: the king saw the new silver in the raiders' saddlebag |
| `spears_rode` / `spears_home` / `spears_parley` | W-03 (C0-28) | what the king did when the invasion came: rode to the army, stayed with the council, or asked {raider_realm} its price |
| `border_lost` / `border_burned` / `spears_turned` / `spears_never_came` | W-04 (C0-29) | how the invasion ended, one of the four (`docs/design/PROLOGUE_ACTS.md` §4.1) |
| `war_silver_found` | W-05 | **read by `c0_br_letter`**: the raiders' war chest was taken, sealed with the north's sickle |
| `war_chest_kept` | W-05 ① | it is locked up whole, seal and all: **read by `c0_br_conspiracy`** as the evidence |
