# Role Personality

This document holds how a person's attributes and personality traits sound in speech, and which rules read them. It is for who writes a person's lines.

| Section | Open it for |
|---|---|
| The nine axes | how a low or a high figure plays, and which rule reads it |
| Personality traits | the voice of each pair of traits |
| Traits that change a rule | what a trait does besides shifting figures |
| Acquired and physical states | the voice of a state |

The figures are a person's row in `data/council/founding_council.csv` or `data/council/roles.csv`; the traits are the `personality`, `acquired` and `physical` rows of `data/council/character_traits.csv`. A trait shifts attributes and skills as the person is made. Skills, abilities and backgrounds are in [role_skills.md](role_skills.md). A new trait is a new row there and a new line here.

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

## Acquired and physical states

Of these only Sickly and Vigorous are on anybody; nothing in play gives or takes one away yet.

- **Disgraced**: the humiliation sits in every sentence; fishing for the restoration that never quite comes.
- **Honoured**: warmed by recent favor; name-drops the ceremony.
- **Grieving**: attention frays mid-sentence; the dead intrude on the agenda.
- **Maimed**: deflects talk of campaigns they can no longer ride.
- **Sickly**: coughs punctuate counsel; plans in shorter horizons.
- **Vigorous**: outpaces courtiers half their age and mentions it.
