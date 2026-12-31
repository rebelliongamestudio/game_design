# Before the battle: envoys, champions and the king's rite

This document holds the rites: what happens between two armies once their lines stand and before they fight. Open it to change what the envoys offer, who rides in a duel, what a rite brings or costs, or what the player sees of it. How the lines form, and everything after the rites, is in [GAME_RULES.md](GAME_RULES.md), "Battles".

| Section | Open it for |
|---|---|
| §1 | what the rites are for |
| §2 | what they never do |
| §3 | which battles have them, and how often |
| §4 | who decides for each side, and whom terms bind |
| §5 | the three steps: §5.1 the envoys, §5.2 the champions, §5.3 the king's rite; §5.4 what the king pays |
| §6 | the window, the camera, the riders and the sounds |
| §7 | the art and the sounds still missing |
| §8 | what a change to the rites must keep |

A name in `code type` with no file beside it is a row of `data/battle/balance.csv`; the `map3d_*` rows are in `data/screens/map3d/balance.csv`.

## 1. What it is for

The stand-off is the tense, ceremonious moment before a medieval battle, and a moment the player plays: an enemy with a name speaks, a noble rides out, and one thing is done before the men in the king's name. It ties the battlefield to the council, because the choice of who rides out is a choice about a house, a rival or a friend.

- Every large field battle opens with something to decide, and the decision can change the battle.
- The enemy commander is a person: his boldness, temper and greed decide what he asks and what he accepts.
- No answer is right everywhere. The banner suits a battle that will be won, prayer a weary army, raising a banneret a house to be won over, the strike a weaker army with nothing to lose.

## 2. What the rites never do

- **They change a battle and never stand in for it.** They move morale, take a man out or end in terms, and sometimes there is no battle at all. A duel does not decide the war or send an army home by a rule of its own.
- **Gold does not buy off the invasion**: a main or reserve host sells time, never its departure.
- **The king never rides**, and he is on no field: the commander of the crown's side does the rite in his name.
- **The duel is watched, not played**: no timing and no buttons during it.
- **A character of the story who loses a duel is only wounded**: never killed, never captured.
- **None is held** at a siege, a raid or a storm.
- **Every word is authored**: no model writes a line.

## 3. When it opens

`BattleParley._stands_ready`. Once in a field battle, on the day the lines stand drawn up and before any round. It adds no day to the stand-off. The clock stands while a choice waits.

- **Each side has** at least `parley_min_fit_men` fit men, and no unit of either is withdrawing, routed or a town's militia.
- **The steps follow one another on that day**: the envoys, the champions, the king's rite, and then the choice of tactics. A step that cannot be held is left out: no envoys ride where the enemy cannot bind himself (§4), and there is no champions' step where either side has nobody to send. The rite is asked all the same.
- **An enemy host that has just parleyed** neither sends envoys nor calls a champion nor takes up a call again for `parley_cooldown_days`; it declines the crown's call at no cost to it. The days begin when envoys reach terms and when the champions' step is settled, even in silence. The king's rite is not bound by them.
- **Battles that merge** keep what is done: a merged battle that has had its rites holds no others.
- The rites are a battle's second stop where it stopped the clock at the first contact ([GAME_RULES.md](GAME_RULES.md), "The start of a battle"), else its first.

## 4. Who decides, and whom terms bind

- **For the crown the player decides**, in every such battle, and the day waits for each answer.
- **For the enemy his commander decides**, by scores and with no dice (`BattleEnvoys`, `BattleParley._calls`). Only a duel is drawn.
- **Terms bind** every enemy host with a unit in the battle, and the crown's units in it. Where hosts of different roles share the field, the strictest decides what may be granted: main, then reserve, then raider.
- **No envoys ride** when an enemy unit there belongs to no host or to the rebels', or when its host is going home.

## 5. The three steps

Each can be passed over with one click; refusing a call has its price.

### 5.1 The envoys

One rider from each side meets in the middle. The enemy opens with one of four terms, and the king accepts it, makes one offer of his own, or gives no terms. The enemy takes the king's offer or refuses it, and the talk is over. If they agree there is no battle; if not, the champions' step follows at once.

| The enemy opens with | The king may answer with |
|---|---|
| **gold**: he asks his price | to pay it; half of it; a truce |
| **a truce** | to agree; to a foray, the price, for which it goes home |
| **leave with honour**: he bids the crown's men go | to go; the price; a truce |
| **no terms** | the price; a truce |

A foray with no host of the invasion beside it may always be asked to go home for nothing, and the king may always give no terms. What the treasury does not hold cannot be offered.

**What the enemy wants** is a score (`BattleEnvoys.__reluctance`): his odds as he weighs any fight, his men's morale, his days of supply, and his commander's boldness and temper. One who would rather not fight asks a truce, and one who wants the battle has no terms. Between them, one who is much the stronger and not greedy bids the crown leave, and the rest ask gold. What gold is worth to him goes by his doctrine's greed, and it is worth more to a venal or vain commander. A host that would win easily does not leave; a hungry one may. The rows are `envoys_*`.

**The price** is `envoys_price_permille` of what the host's target yields in a month, in whole tens, at least `envoys_price_min`: never a flat sum.

**What is agreed:**

| Terms | What happens |
|---|---|
| **Gold** | It becomes the host's plunder. A foray goes home; a main or reserve host grants a truce only |
| **A truce** | It lasts `parley_truce_days`. The bound hosts camp where they stand, fed as on any other day. They march on nothing, besiege nothing and raid nothing, a siege they held is lifted, and no battle starts with them. A column of theirs in another battle fights that one out. Then they set out for the same target |
| **The foray goes home** | It leaves unhurt |
| **The crown leaves with honour** | Its units march to their nearest held town, lose no morale or supply, and enter no battle for `battle_disengage_days` |

- **Neither side leaves beaten**: an agreement is a lost field for nobody. For the story a foray goes home loaded or with little by the plunder it carries, and gold paid to it is plunder ([PROLOGUE_ACTS.md](PROLOGUE_ACTS.md) §3.5).
- **Prisoners, ransom, quarter and the wounded** stay settled by law. The window shows them as the customs both sides keep.

### 5.2 The champions

Either side may call for single combat, once in a battle.

- **Who may ride**: a noble who commands a unit of that side in the battle and is fit to command it. The royal household's commander does not.
- **When the enemy calls**: his commander's boldness and temper together reach `duel_call_spirit`, and his best man's odds against the crown's best fighter reach `duel_call_odds_permille`.
- **What the player may do**: name a champion, or pass; when the enemy calls, name a champion or refuse. The crown calls only a side that has a man to answer. The enemy's man takes up the crown's call at odds of `duel_accept_odds_permille` or if he is bold, and declines it otherwise.
- **Refusing** costs the refuser's side `duel_refuse_morale`, the enemy's as well as the crown's; the king pays besides (§5.4).

**The fight.** One draw from the kernel's stream decides the winner. The odds are even between equals, and move with each point of martial skill, boldness and health one man has over the other (`duel_odds_*`), between a floor and a ceiling. A second draw decides the loser's fate, by the weights in `data/battle/duel_fates.csv`:

| Fate | What it means |
|---|---|
| Unhorsed | shamed, not hurt |
| Wounded | cannot command until he recovers; his unit needs a new commander |
| Captured | a prisoner, by the ordinary rules; killed instead where the victor's law refuses quarter |
| Killed | dead; his house mourns as for any noble death |

For a **character of the story** (`story_cast` in `data/army/commanders.csv`) captured or killed becomes wounded, and the window names the worst that can happen to the man chosen.

**After it** the winner's side gains `duel_win_morale` and the loser's loses as much; the two champions' prestige moves by `duel_win_prestige`. A host whose morale this takes below its doctrine's `retreat_morale` goes home by the rule it always has.

**What the choice of a man means to the crown's nobles:**

- **Sent to lose**: a man who rides at odds under `duel_sent_to_lose_permille`, while another of the crown's could have ridden at better than that, holds it against the king, win or lose (`duel_sent_to_lose_opinion`).
- **Sent and proud**: a vain or bold man chosen over others thinks better of the king (`duel_chosen_proud_opinion`).
- **Passed over**: a wrathful man, when the enemy calls and the king sends another or refuses, holds that against him (`duel_passed_over_opinion`).
- **Killed**: each kinsman of the king's champion in the realm takes, besides the house's grief, `duel_killed_chosen_opinion`, because the king chose him.

### 5.3 The king's rite

After the champions ONE thing may be done for the men in the king's name, or nothing. The commander of the crown's side performs it (`BattleEnvoys.speaker`), so the prices are the king's. There are no dice, and the enemy has no rite. The rows are `rite_*`.

| Rite | Gain | Price |
|---|---|---|
| **Raise a banneret** | the tails are cut from a knight's pennon, which makes it a square banner. A noble who commands a unit of the crown's there, once in his life, but never the commander who performs the rite, who raises others and not himself: he and his kin in the realm think better of the king, he gains prestige, his unit morale | each other noble commander there, of another house and of as much prestige or more, thinks a little less of the king |
| **Kneel and pray** | every unit of the crown's gains morale, more in a pious realm (church opinion at `rite_pray_pious_min`) but never more than the banner gives, and the church thinks better of the crown | the enemy has the first blow: he fights the first round stronger (`rite_pray_foe_permille`) |
| **Unfurl the royal banner** | every unit of the crown's there gains `rite_banner_morale`, and to the end of the battle loses heart a little more slowly (`rite_banner_decay_permille`; a reward to the men counts besides) | if the battle is lost, by rout or by leaving the field, the king pays (§5.4), and the letter says so. A draw costs nothing |
| **Strike now** | the enemy is caught unready: he fights the first round weaker (`rite_strike_foe_permille`) and cannot draw off before it, and the crown's side is ordered to attack. The lines close the next morning, as they would have | legitimacy, points of Chivalry (`rite_strike_chivalry`) and opinions (§5.4); every host there never parleys with the crown again |

- **Strike now is barred** to an honour-bound realm, and where the laws or an agreement bar the attack.
- **A battle merged into another** takes its banner along.

### 5.4 What the king pays

He pays in legitimacy and in his councillors' opinion, each with its reason. His own prestige is never the price, for no rule reads it; a champion's gain or loss of prestige is the champion's own.

| What the king does | Legitimacy | Whose opinion |
|---|---|---|
| Pays an enemy host | `envoys_paid_legitimacy` | bold councillors fall, `envoys_paid_bold_opinion` |
| Leaves the field with honour | `envoys_left_legitimacy` | bold councillors fall, `envoys_left_bold_opinion`; cautious ones rise, `envoys_left_cautious_opinion` |
| Refuses a duel | `duel_refuse_legitimacy`, and `duel_refuse_legitimacy_per_tier` for each Chivalry tier | bold councillors fall, `duel_refuse_bold_opinion` |
| Strikes now | `rite_strike_legitimacy` | upright councillors fall, `rite_strike_upright_opinion` |
| Loses the battle under the royal banner | `rite_banner_lost_legitimacy` | every councillor falls, `rite_banner_lost_opinion` |

A councillor is **bold** at a boldness of `council_bold_min` or more, **cautious** at `council_cautious_max` or less, and **upright** at a piety or an integrity of `council_upright_min` or more. The price of an agreement is charged only for what is agreed.

## 6. What the player sees

### The window

```
┌────────────────── the 3D field ─────────────────────┐
│  our line         two riders meet       their line  │
│                                                     │
│ ┌──────────┬────────────────────────────┬─────────┐ │
│ │ our man  │ Ser Alaric Blackreed:      │ their   │ │
│ │ portrait │ what he says               │ man     │ │
│ │          │ [Pay] [Offer half] [Truce] │ portrait│ │
│ │          │ [Bid them go home]         │         │ │
│ │          │ [No terms]                 │         │ │
│ └──────────┴────────────────────────────┴─────────┘ │
└─────────────────────────────────────────────────────┘
```

- **Where it stands**: in the lower third of the map, never over the middle of the field, and it does not dim the map. It is in the house style ([ART_DIRECTION.md](ART_DIRECTION.md)).
- **Every answer is in sight** without scrolling and shows its price before it is given: the envoys' and the rites' under the button, a champion's over the champions as he is pointed at, the refusal's in the window's head. A barred rite says why. The men who may be raised are named once that rite is chosen.
- **For each champion** it shows his portrait, house, martial skill, boldness, the odds in a word (the better lance, an even match, the worse lance), and beside them what is staked: the worst that can happen to him, the morale of both sides, the worst that can happen to the man he meets, and what his house will feel if he falls.
- **It never tells what the enemy's commander wants**: it shows the king his own men, and the enemy's as his scouts reckon them.
- **A duel that is fought, and a rite, are watched first and read afterwards.** While the map acts them out the window is folded to one line, which says that a click on the map goes straight to the outcome. The outcome opens when the last blow has landed, or the commander has done his part. Where the map shows nothing within `map3d_show_wait_s`, it opens then. The WAR ROOM opened meanwhile closes the window, and the show goes on as the room is left; on another screen the outcome opens at once. The clock is held all the while. A reign that is loaded or left has nothing more to tell of it.
- **Each result** prints each reason once and under it what it moved, the regiments whose morale moved alike together. Who won the duel is itself such a reason: what the victory moved stands under that line. **To battle** stands on the last result; the choice of tactics follows it.

What the letters and the battle's result tell of the rites is in [GAME_RULES.md](GAME_RULES.md), "Reports" and "The result".

### On the map

The kernel has decided everything when a show begins: skipping, reloading or looking away changes nothing.

- **The camera** moves to see both lines and the ground between as the window opens (`map3d_parley_camera_m`). The player may move it freely after. As the duel or the rite begins it goes to the riders (`map3d_show_camera_m`), and when the outcome has been read back to where it stood, unless the player has moved it since.
- **The envoys**: a mounted man of each side, under his realm's banner, rides from the front of his commander's unit to the middle while the king chooses, and then rides back.
- **The duel**: the two champions ride out, each with a crest and the surcoat and horse cloth in his realm's colour. They salute, make one to three passes and meet their fate: a fall, a man thrown from the saddle, a captive led away at a walk, a man riding off wounded. The winner's own block of foot raises its weapons. It lasts `map3d_duel_show_s` real seconds at most, and a left click on the map ends it.
- **The rite**: once it is chosen, the commander of the crown's side rides out from behind his block, round its flank, to the open ground before it, does his part and rides back. A left click ends it, and so does the start of the battle, which sends everyone back (`map3d_rite_*`).
  - *A banneret*: the man rides out to him and salutes, he answers, and the crown's lines cheer.
  - *A prayer*: he faces his men in silence, and nobody moves.
  - *The royal banner*: a rider under the realm's flag comes up beside him, and the lines cheer.
  - *The strike*: the horn sounds, and he gives the order toward the enemy.
- **Nobody else leaves his place**: a battle reads as a diagram one could sketch.
- **Sound**: the horn sounds as the champions ride out, not when the window opens, and as the strike is ordered. The crown's line cheers or groans at its champion's fate, and cheers a banneret and the royal banner.

## 7. Art and sound still missing

All of it is listed in issue #1306, with what stands in for it now: a herald with a tabard and a parley banner; the prayer's kneeling front rank, whose clip some foot arms have and no show plays; the pennon cut into a banner before a kneeling knight; the royal banner; a drum. None needs a painted event picture.

## 8. What a change must keep

- **The kernel decides and the map shows.** Offers, scores, draws and effects are the kernel's, given as codes and messages. The map derives the show from the kernel's record and saves nothing.
- **The same save gives the same rites.** The enemy's choices use no dice, and the duel draws from the kernel's one stream. A save made while a choice waits loads to the same question.
- **Every effect carries its reason, and every price is shown before it is paid** (§6), worked out by the rule that charges it.
- **Authored lines** name no kingdom and follow [I18N.md](I18N.md).
- **One path.** The rites use the battle decision that stops the clock, and the ordinary rules for prisoners, a family's loss, wounds and a vacant command.
