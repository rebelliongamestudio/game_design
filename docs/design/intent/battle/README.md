# Battles

A fight in the field between two armies, from the moment they see each other to the result. Towns that are stormed are [sieges](../siege/README.md); how an enemy host chooses where to go is [the enemy](../enemy/README.md).

**As built:** [GAME_RULES.md](../../GAME_RULES.md), "Battles"; [BATTLE_PARLEY.md](../../BATTLE_PARLEY.md) for the rites; [ART_DIRECTION.md](../../ART_DIRECTION.md), "A battle". **Data:** `data/battle/`.

This module is the model for the others: it holds only what Samuel has said or chosen, each with its source, and a question where nothing has been said. How to read a source: [the index](../README.md#sources).

## Why it is there

> *Not said yet: **BAT-1**.*

## What the player should feel

A clash of formed units on the campaign map: compact blocks, readable at a glance, decided in days, with an outcome the player is told. *Agreed, [#908](https://github.com/rebelliongamestudio/game_design/issues/908) §1: 「定稿」.*

> *What he should feel at the best moment, and after a defeat, is not said yet: **BAT-1**.*

## Once, from beginning to end

> *Not said yet: **BAT-2**. The answer becomes `play.md`, by [the template](../templates/play.md).*

## Wanted, and not wanted

What holds for the whole module. The rest is on the pages below.

- **The player is not on the field.** He gives no orders to a king on the map, and what a king's presence used to open is open in every battle. *Said, [#1909](https://github.com/rebelliongamestudio/game_design/issues/1909): 「我希望删掉国王这个单位，不要作为可操控性单位了。国王单位相应的战略特征请更改为普遍的特征，包括对峙时的仪式，战术的处理等。」*
- **Not a separate battle screen, and no steering of single soldiers.** *Agreed, #908 §1.*
- **Not a copy of the look of one particular game.** Equal blocks trading blows is the idea. *Agreed, #908 §1.*
- **No more windows than before.** *Agreed, #908 §1. How many are too many: **BAT-3**.*

## How to tell it is done well

- A battle of six units against six comes to contact, is decided and ends.
- What the map shows is what happens: men fight only where their units are engaged.
- At the zoom a battle is played at, the player can say who fights whom, who is winning, and what each side has lost.
- It is wrong if one tactic wins everywhere, or if the player clicks the same three in every battle.

*All four agreed, #908 §1.*

> *How often a good player should win is not said yet: **BAT-4**.*

## Pages

All the pages this module should have in the end, in the order to write them. Next is `play.md`: it shows how the others belong together, and it needs only BAT-1 and BAT-2.

| Page | The question it answers | Now |
|---|---|---|
| [choices.md](choices.md) | What does the player decide in a battle, and when does the game stop to ask him? | written |
| [blocks.md](blocks.md) | How do units fight, and how do they stand while they do? | written |
| [leaving.md](leaving.md) | Who takes a fight, who leaves one, and what does leaving cost? | written |
| [small-force.md](small-force.md) | What does a handful of men do against an army? | written |
| `play.md` | What is one good battle like, from the first sight of the enemy to the morning after? | not yet; begins with BAT-1, BAT-2 |
| `tactics.md` | What is each of the eight tactics for, and how does a player learn which to take? | not yet; begins with BAT-6 |
| `stand-off.md` | The lines face each other: what should the envoys, the champions and the rite make the player feel? | not yet; begins with BAT-1. The purpose as built: [BATTLE_PARLEY.md](../../BATTLE_PARLEY.md) §1 |
| `see-and-hear.md` | What must the player see and hear in each phase, from far away and close by? | not yet; the look is begun in [ART_DIRECTION.md](../../ART_DIRECTION.md), "A battle" |
| `events.md` | What may happen in the middle of a battle that is worth a question? | not yet; begins with BAT-3 |
| `aftermath.md` | What stays of a battle: prisoners, the dead, a commander's name, what people say of it? | not yet; begins with BAT-1 |
| `how-hard.md` | What should winning and losing feel like in numbers: how often, how long, how many dead? | not yet; begins with BAT-4 |

## Questions

Most important first. A letter is enough for an answer; so are "I don't mind" and "choose for me and show me".

1. **BAT-1** A battle is over. Which feeling should stay with the player? If it differs between won and lost, say both.
   A: "My choices before it were right." B: "What a sight." C: "That cost me people I know."
   *It decides what gets the work: the choices, the picture or the people.*
2. **BAT-2** How long does a good battle take at the desk? If you like, tell one from beginning to end.
   A: one or two minutes. B: three to five. C: ten, if it is a great one.
   *Every page below is about a part of a battle; nothing says how the parts should feel together.*
3. **BAT-3** How many battles of a war should stop and ask the player?
   A: every one, as today. B: the first of a struggle and those that look bad; his commanders do the rest. C: only those he opens himself.
   *Counted in reigns that the machine played: about 160 questions in 36 months, where it was 57 ([#1988](https://github.com/rebelliongamestudio/game_design/issues/1988)). You may prefer to play a war by hand first, as that issue plans.*
4. **BAT-4** A player who knows the game and has as many men as the enemy: how many of ten battles does he win?
   A: seven or more. B: about five. C: fewer; he should avoid battles and win otherwise.
   *The machine's warlike king wins about a quarter ([#1909](https://github.com/rebelliongamestudio/game_design/issues/1909)). Nothing says whether that is right.*
5. **BAT-5** A choice he cannot take: is it hidden, or shown grey with the reason?
   A: always grey, with the reason. B: always hidden. C: grey beside others he can take; not asked at all when nothing else is left to choose.
   *You have decided both ways, each for one case: the nobles' charge is not shown ([#1655](https://github.com/rebelliongamestudio/game_design/issues/1655)), a small force's closed tactics are grey ([#1909](https://github.com/rebelliongamestudio/game_design/issues/1909)). The next window has to guess.*
6. **BAT-6** Is a weak tactic a fault, if no tactic is too strong?
   A: yes, each should be the best somewhere and none much worse on the whole. B: no, one may be a poor choice that beginners fall for.
   *There is a ceiling, 60 wins in 100, and no floor. The volley stood at about 36 when it was measured ([#1074](https://github.com/rebelliongamestudio/game_design/issues/1074)).*
7. **BAT-7** The main invasion takes a fight at slightly worse than even odds, a raider only at even. Is it meant to be the bolder one?
   A: yes. B: both the same. C: I don't mind.
   *The raider's figure is yours; the invasion's was there before and was left as it was ([#1780](https://github.com/rebelliongamestudio/game_design/issues/1780)).*
