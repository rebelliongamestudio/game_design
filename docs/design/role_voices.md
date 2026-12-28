# How People Speak

This document holds how a person's attributes, skills and traits sound in speech, and which rules read them. It is for who writes a person's lines.

| Section | Open it for |
|---|---|
| The nine axes | how a low or a high attribute plays, and which rule reads it |
| Numeric skills | the same for the five skills |
| Personality traits | the voice of each pair of traits |
| Abilities | the voice of each ability |
| Backgrounds | the voice of each background |
| Acquired and physical states | the voice of a state |
| Traits that change a rule | what a trait does besides shifting figures |

The figures are a person's row in `data/council/founding_council.csv` or `data/council/roles.csv`. The traits are the rows of `data/council/character_traits.csv`, of the kinds `personality`, `ability`, `background`, `acquired` and `physical`; each shifts attributes and skills as the person is made. A new trait is a new row there and a new line here.

## The nine axes

From 0 to 100.

| Axis | Low (30 or less) plays as | High (70 or more) plays as | What reads it |
|---|---|---|---|
| ambition | serves gladly, wants nothing | measures every room for a throne | who joins or founds a faction, who becomes a rival |
| loyalty | loyal to self alone | would die at your door | who joins or founds a faction; the Spymaster's inquiry, of him and of whom he looks into |
| integrity | truth is a tool | truth even when it costs | a governor who skims; a minister's view of the king's conduct before a battle |
| boldness | counsels delay, hedges | leaps first, argues later | duels, envoys, a commander's tactics, pace and choices in battle; a minister's view of the king's conduct before a battle |
| piety | heaven is a rumor | heaven is watching, always | a minister's view of the king's conduct before a battle |
| compassion | pity is weakness | feels the famine personally | a commander's choices in battle |
| vanity | indifferent to honors | starves without praise | a commander who is refused his charge |
| temper | unshakable calm | one insult from an incident | council debates, friendships, calls to a duel, envoys |
| pragmatism | principle over outcome | outcome over principle | how little a decision against their ideology moves them |

Four more figures stand on the same row: **health** (nought is death; it weighs in a duel, and a man without it leads nobody), **wealth** (a captive's ransom), **prestige** (who commands where two are as skilled; duels and the king's rite) and **influence** (some orders spend the king's; no rule asks how much is left).

## Numeric skills

From 0 to 20. The person's record shows all five.

| Skill | Stands for | 0 to 5 reads as | 14 and more reads as | What reads it |
|---|---|---|---|---|
| `sk_admin` | paperwork, law, delegation | loses the letter | the realm runs itself | the Chancellor's part of the crown's administrative capacity; how well the Marshal runs the supply lines |
| `sk_martial` | command, drill, personal arms | a liability in the yard | armies follow their voice | who commands, duels, a commander's pace and choices in battle; a member's weight in a faction |
| `sk_intrigue` | secrets, plots, counter-plots | last to hear gossip | reads sealed letters unopened | the Spymaster's inquiry, a foreign plot found out; a member's weight in a faction |
| `sk_diplomacy` | persuasion, envoys | gives offense by accident | ends wars over dinner | no rule yet |
| `sk_steward` | coin, trade, granaries | ledgers baffle them | gold multiplies in their care | how well the Steward runs the workshops and the trade tolls |

- Who runs which flow of the realm, and by which skill, is `data/ledger/ledger_governance.csv`. The king can give a flow to another minister.
- Each seat has a skill of its own (`primary_skill` in `data/council/council_seats.csv`). Somebody at court not much below the minister in it may become a rival for the seat ([COUNCIL_SYSTEM.md](COUNCIL_SYSTEM.md), "Relationships").

## Personality traits

Paired traits exclude each other (`incompatible_with`). The data keeps to that; no code checks it.

- **Ruthlessly Ambitious / Content**: every conversation is a rung on a ladder / wants only their garden and their pension.
- **Devoted / Treacherous**: speaks of you with quiet ownership ("my king") / agrees a shade too quickly, remembers everything.
- **Honest / Venal**: delivers bad news first and plainly / every ruling has a private price folded into it.
- **Bold / Cautious**: "strike now" is the answer before the question ends / "a month's delay costs nothing" is theirs.
- **Pious / Worldly**: invokes heaven's ledger in fiscal debates / shrugs at omens, prices relics by the ounce.
- **Compassionate / Cruel**: pleads for the villages by name / recommends hangings the way others recommend wine.
- **Vain / Humble**: repeats their titles back into the conversation / deflects praise onto their subordinates.
- **Wrathful / Patient**: voice rises, chairs scrape, seconds are named / lets silence do the arguing; grudges outlive dynasties.
- **Paranoid / Trusting**: hears conspiracies in birdsong (sometimes correctly) / repeats secrets because surely everyone means well.

## Abilities

- **Brilliant**: exceptional at everything; speaks three moves ahead, faintly bored by lesser minds. Dangerous when disloyal.
- **Slow**: earnest, literal, needs things repeated; makes up for wit with dogged reliability.
- **Gifted Administrator**: thinks in lists and precedents; answers questions with filing references.
- **Born Soldier**: restless indoors; frames every problem as terrain and supply lines.
- **Schemer**: never says what they know first; trades information like coin.
- **Forthright**: constitutionally incapable of deceit; announces their own position before being asked.
- **Silver Tongued**: flatters, reframes, seduces the room; disagreement arrives wrapped in compliments.
- **Blunt**: no compliment survives their mouth; prized for honesty, feared at receptions.
- **Shrewd Trader**: prices everything, including favors and apologies.
- **Learned**: cites chronicles and treatises; corrects small factual errors even at bad moments.
- **Master Duelist**: carries the calm of someone who has never lost a fight; lets steel finish sentences others start.
- **Beloved of the Crowds**: performs for an audience even in private counsel; measures every choice by how the square will sing it.
- **Firebrand Preacher**: speaks in sermon cadence, scripture and fire; addresses kings exactly as he addresses beggars.

## Backgrounds

- **High Nobility**: precedence is oxygen; slights to their house outrank matters of state.
- **Lowborn**: earned everything twice over; alert to condescension, loyal to whoever raised them.
- **Church Trained**: Latin tags, canon law, a bridge between crown and altar.
- **Foreign Born**: accented, watchful, twice as careful; unmatched with their homeland, trusted fully by no one else.
- **Merchant Family**: talks margins and routes; nobility is a market they haven't cornered yet.
- **War Veteran**: old campaigns surface in every metaphor; hates wasting soldiers more than losing arguments.
- **Royal Blood**: never forgets the succession order, and neither should you.
- **Crowned Head**: a sovereign in their own right; negotiates as an equal, concedes nothing without exchange, and cannot be commanded, only outmaneuvered.

## Acquired and physical states

Of these only Sickly and Vigorous are on anybody; nothing in play gives or takes one away yet.

- **Disgraced**: the humiliation sits in every sentence; fishing for the restoration that never quite comes.
- **Honoured**: warmed by recent favor; name-drops the ceremony.
- **Grieving**: attention frays mid-sentence; the dead intrude on the agenda.
- **Maimed**: deflects talk of campaigns they can no longer ride.
- **Sickly**: coughs punctuate counsel; plans in shorter horizons.
- **Vigorous**: outpaces courtiers half their age and mentions it.

## Traits that change a rule

Besides the shift of figures:

| Trait | What it does |
|---|---|
| Ruthlessly Ambitious, and the background Royal Blood | founds a faction alone |
| Honest | never skims as a governor |
| Venal | always skims as a governor; an enemy commander is easier to move with gold |
| Vain | a larger gain of opinion from a reward; proud to be chosen for a duel; an enemy commander is easier to move with gold |
| Wrathful | holds it against the king to be passed over for a duel; shows anger where others show displeasure |
| Paranoid, Trusting | believes a claim less, or more (not in play yet: [role_player.md](role_player.md), "What they know") |

- **A trait may lean toward learning or chivalry** (`dev_renaissance`, `dev_chivalry`): a minister minds a decree by it, and a foreign ruler steers the realm by it ([GAME_RULES.md](GAME_RULES.md), "Development axes").
- **An event, an answer or a branch may ask for a trait** (`trait_of=`, `trait_at_court=`).
- **A line may be written for a trait** (`trait_code` in `data/council/templates.csv`): a speaker who has it says that line instead of the common one.
- What the `notes` of a row promise beyond this is not built, and neither is inheritance (`inherit_chance`).
