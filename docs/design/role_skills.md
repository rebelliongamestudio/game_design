# Role Skills

This document holds how a person's skills, abilities and background sound in speech, and which rules read the skills. It is for who writes a person's lines.

| Section | Open it for |
|---|---|
| Numeric skills | what each skill stands for, how a low or a high one plays, which rule reads it |
| Abilities | the voice of each ability |
| Backgrounds | the voice of each background |

The figures are a person's row in `data/council/founding_council.csv` or `data/council/roles.csv`; abilities and backgrounds are the `ability` and `background` rows of `data/council/character_traits.csv`, which shift attributes and skills as the person is made. Attributes and personality traits, and the traits that change a rule, are in [role_personality.md](role_personality.md). A new ability or background is a new row there and a new line here.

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
