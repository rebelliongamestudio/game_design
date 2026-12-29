# Laws and learning

What the king may decree, what a decree does and who minds; the realm's two scores, Renaissance and Chivalry, and the thing it chooses to master. How a quarrel over a decree is ruled on is [council](../council/README.md); how an order rides is [the king and his orders](../king-and-orders/README.md).

**As built:** [GAME_RULES.md](../../GAME_RULES.md), "Laws" and "Development axes"; [PROLOGUE_ACTS.md](../../PROLOGUE_ACTS.md) §6c for the laws in the story. **Data:** `data/realm/` (`laws.csv`, `law_effects.csv`, `learning.csv`, `development_tier_effects.csv`).

## Why it is there

> *Not said yet: **LAW-1**.*

## What the player should feel

> *Not said yet: **LAW-1**.*

## Once, from beginning to end

> *Not said yet: **LAW-2**. The answer becomes `play.md`, by [the template](../templates/play.md).*

## Wanted, and not wanted

**Laws**

- **A higher tax costs the people's favour, not only their peace.** *Said, [#1996](https://github.com/rebelliongamestudio/game_design/issues/1996): 「民心也降」.* Each point up takes 2 contentment, once; each point down gives 1 back. *Chosen with the figures before him, [#1996](https://github.com/rebelliongamestudio/game_design/issues/1996#issuecomment-8183842364): 「每点 2，合并」.*
- **A decree can be taken back in the quarrel over it**, at the price of a new decree. *Said, [#1992](https://github.com/rebelliongamestudio/game_design/issues/1992): 「能收回」.*
- **A minister judges a decree by what that law does.** The strong feelings already in the table count as they stand, the chaplain's against tolerance the strongest. *Chosen, [#1593](https://github.com/rebelliongamestudio/game_design/issues/1593): "As they stand".*

**Learning**

- **It grows out of the two scores.** When a score comes to a step, the king picks one of three and pays gold and months for it. *Chosen, [#1638](https://github.com/rebelliongamestudio/game_design/issues/1638).*
- **Leaning to one side leads away from the other**: a choice takes 20 from the other score. *Chosen, [#1638](https://github.com/rebelliongamestudio/game_design/issues/1638); the 20 agreed, [「按草图」](https://github.com/rebelliongamestudio/game_design/issues/1638#issuecomment-8116444274).*
- **Not a tree of points in the manner of *Civilization*, and not learning brought by people alone.** *Both turned down, [#1638](https://github.com/rebelliongamestudio/game_design/issues/1638).*
- **The prologue has the first step of both branches**, and does not show the later ones. *Chosen, [#1638](https://github.com/rebelliongamestudio/game_design/issues/1638); agreed, [「按草图」](https://github.com/rebelliongamestudio/game_design/issues/1638#issuecomment-8116444274).*
- **It has a page and a bookmark of its own beside LAWS**: one tree, two branches, three sheets on each. *Agreed, [#1638](https://github.com/rebelliongamestudio/game_design/issues/1638#issuecomment-8116444274): 「按草图」.*
- **Only the bombard breaks a citadel.** Without it a citadel falls to ladders or hunger. *Agreed, [#1638](https://github.com/rebelliongamestudio/game_design/issues/1638#issuecomment-8115473989): 「都按建议」.*

## How to tell it is done well

> *Not said yet: **LAW-1**, **LAW-3**.*

## Pages

All the pages this module should have in the end, in the order to write them. The next is `learning.md`: it is the part with the most of your own decisions, and only LAW-4 is missing.

| Page | The question it answers | Now |
|---|---|---|
| `learning.md` | What does each of the six choices make of the realm, and what does the player give up for it? | not yet; what is said above is enough to begin; LAW-4 fills the gap |
| `play.md` | One decree, from the thought to the day the last village obeys: what does the player see and hear? | not yet; begins with LAW-1, LAW-2 |
| `tax-and-bread.md` | How does the king weigh gold against the people, and when has he gone too far? | not yet; what is said above is enough to begin |
| `laws-of-the-camp.md` | What does an army under strict laws do that another does not, and where does the player see it? | not yet; begins with LAW-3 |
| `church-and-justice.md` | What do the church and the courts give the king, and what do they ask? | not yet; begins with LAW-3 |
| `two-ways.md` | What does a realm of Chivalry look like beside one of Renaissance, after ten years? | not yet; begins with LAW-5; after the prologue |

## Questions

Most important first. A letter is enough for an answer; so are "I don't mind" and "choose for me and show me".

1. **LAW-1** What should a decree feel like?
   A: a lever: I turn it because I need the gold or the grain. B: a statement: this is the king I am, and people love or hate me for it. C: a promise to one side: every law makes me a friend and an enemy.
   *It decides what the page shows first: figures, people or words.*
2. **LAW-2** Tell one law of a good reign: why does the player decree it, and what happens? How many does he decree in the three years?
   A: three or four, each a great matter. B: about ten. C: often; he keeps adjusting.
   *Tax, tithe and tournaments ride by the same couriers and look alike today.*
3. **LAW-3** There are 31 laws, 23 of them for the army. Must each one be felt?
   A: yes; make the weak ones stronger or take them out. B: a few great laws; the small ones are gathered into one or two "articles of war". C: small laws may stay small; they are there for those who care.
   *A tithe on the church brings 25 gold, once, and sending the decree costs about 41; one point of tax brings about 315 a month ([#2035](https://github.com/rebelliongamestudio/game_design/pull/2035)).*
4. **LAW-4** A player who never looks for it: should he still come to a choice of learning in the prologue?
   A: yes; everybody gets at least one, by some month. B: the council points the way, and he may decline. C: no; it is for the king who seeks it.
   *When it was measured, a king who took what his council proposed never came to one, and two laws a side opened the first in month 15 or 16 ([#1638](https://github.com/rebelliongamestudio/game_design/issues/1638)).*
5. **LAW-5** In the whole game, can one realm master both Renaissance and Chivalry?
   A: no; at some point it is one or the other. B: yes, late, and at a high price. C: yes; the leaning only decides which comes first.
   *You decided that one leads away from the other, and chose the 20 with figures that let a leaning king still have the second in the prologue. The later steps need to know which it is.*
