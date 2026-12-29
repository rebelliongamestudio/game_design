# Balance

How the game's numbers are chosen, and how one judges that they are right, across all modules. A module's own numbers stand with that module; how hard a reign should be and how it ends is [difficulty and endings](../difficulty-and-endings/README.md).

**As built:** [ECONOMY_SYSTEM.md](../../ECONOMY_SYSTEM.md) §12; [PROLOGUE_ACTS.md](../../PROLOGUE_ACTS.md) §3.4; the machine's reigns are [#1343](https://github.com/rebelliongamestudio/game_design/issues/1343). **Tools:** `tools/balance/`: kings who each rule in one fixed way, played by the machine for three years. **Data:** the `balance.csv` of each folder in `data/`.

## Why it is there

> *What the machine's reigns should prove is not said yet: **BAL-1**. The tests they use today ("too easy", "too hard", "one right answer") were written by a session as a start, and are yours to overturn.*

## What the player should feel

> *Not said yet: **BAL-2**.*

## Wanted, and not wanted

**How a number is settled**

- **Measured first, and the figures shown, before a rule that changes play is fixed.** *Said so for the tax ([#1996](https://github.com/rebelliongamestudio/game_design/issues/1996)) and for the burned camp ([#1777](https://github.com/rebelliongamestudio/game_design/issues/1777#issuecomment-8174782048)): 「先合并，再试加长」.*
- **Played by a person before more is added.** Until the findings of a whole reign played by hand are in, no new system is begun. *Agreed, [#1770](https://github.com/rebelliongamestudio/game_design/issues/1770#issuecomment-8183843031): 「三条都同意」.*
- **A large thing begins as its smallest playable version**, and goes on after a yes. *Agreed, the same place.*

**What has been weighed**

- **The war is as hard as it became when an attacked host learnt to answer as one army.** *Chosen from the numbers, [#1513](https://github.com/rebelliongamestudio/game_design/pull/1513): 「保留并合并」.*
- **Meeting the invaders at the border early is the best answer, and is worth a year, not the whole war.** *Agreed, [#1562](https://github.com/rebelliongamestudio/game_design/issues/1562): 「都按建议」.*
- **An answer to an event may cost only somebody's regard.** Two small events and the matter of the Duke's son were given a higher price; the others stay. *Chosen, [#1568](https://github.com/rebelliongamestudio/game_design/issues/1568).*

## How to tell it is done well

> *Not said yet: **BAL-1**, **BAL-2**, **BAL-3**.*

## Pages

All the pages this module should have in the end, in the order to write them. The next is `kings.md`: every later table is read against it.

| Page | The question it answers | Now |
|---|---|---|
| `kings.md` | Which ways of ruling must work, and what should each one end with, good and bad? | not yet; begins with BAL-1, BAL-2, BAL-4 |
| `luck.md` | How far may two reigns played alike drift apart? | not yet; begins with BAL-3 |
| `settling-a-number.md` | When is a number his to choose, when is it measured, and when does a player's word overrule the table? | not yet; what is said above is enough to begin |

## Questions

Most important first. A letter is enough for an answer; so are "I don't mind" and "choose for me and show me".

1. **BAL-1** A soldier, a builder, a miser and a bargainer each rule for three years. How should they compare?
   A: each can win, and each pays for it somewhere else. B: a king who does a little of everything does best. C: one way may be best, if it takes skill to find.
   *Every table asks this first, and nobody has answered it. One habit, his own regiments at the border before the invasion, saved 3.6 towns for hardly any orders ([#1343](https://github.com/rebelliongamestudio/game_design/issues/1343#issuecomment-8127561132)), and the same habit lost the capital in the revolt in 14 of 20 reigns ([#1343](https://github.com/rebelliongamestudio/game_design/issues/1343#issuecomment-8138194068)).*
2. **BAL-2** A king who gives no order for three years: what should he find at the end?
   A: his crown gone. B: a poorer and smaller realm, but still a king. C: nothing much; the realm runs, and he has won nothing.
   *Today he is rich, his people's favour is near 0 by the second year with the tax untouched ([#1343](https://github.com/rebelliongamestudio/game_design/issues/1343#issuecomment-8183935370)), and he loses the revolt in 20 reigns of 20 ([#1343](https://github.com/rebelliongamestudio/game_design/issues/1343#issuecomment-8138194068)).*
3. **BAL-3** Two players do the same things. How alike should their reigns be?
   A: nearly the same; what I do decides. B: the peace alike, the war may turn on a battle. C: quite different; surprise is part of it.
   *Moving the enemy's host by a few hundred metres took one and the same reign from 11 battles to 79 ([#1343](https://github.com/rebelliongamestudio/game_design/issues/1343#issuecomment-8108625484)).*
4. **BAL-4** Should harsh rule pay?
   A: yes, for a time, and then it breaks at once. B: it is a fair way to rule, with its own price each month. C: no; it should be the worse way.
   *Before the revolt was in the game, the machine's cruel king ended the richest of nearly all, with no favour left and a better name than the quiet one ([#1343](https://github.com/rebelliongamestudio/game_design/issues/1343#issuecomment-8101438508)). He has not been played since.*
