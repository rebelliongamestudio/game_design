# What the game should be

The documents one level up say how the game plays **as it is built**. This folder says what each part of it is **meant to be**: why it is there, what the player should feel, how it goes in a reign, what is wanted and what is not, and how to tell that it is done well. It is Samuel's, and it is written so that whoever builds a thing need not ask again and can judge the result.

The Chinese copy is in [zh/](zh/README.md), with the same files under the same names.

## Start here

1. [GUIDE.md](GUIDE.md): five questions that turn "I want this" into a page.
2. [battle/](battle/README.md): one module written out, only from what Samuel has said.
3. The ten questions below.

## The first ten questions

Answer in Chinese or English, by number, on the [issue](https://github.com/rebelliongamestudio/game_design/issues/2066) or in a session. A letter is enough. The first two hold up work that is going on now; the others give the most modules their direction.

| | Question | Why first |
|---|---|---|
| [STORY-3](story/README.md#questions) | Who chooses the pictures still to be painted? | three are waiting to go in |
| [SUP-3](march-and-supply/README.md#questions) | Wagon trains on the map: how much is the player's hand? | the next thing to be built |
| [GAME-1](whole-game/README.md#questions) | What does a player tell a friend about first? | decides which part wins when two want the same time |
| [GAME-2](whole-game/README.md#questions) | Which parts of the earlier vision still hold? | much is built on them |
| [COUN-1](council/README.md#questions) | After three years, what are the five ministers to the player? | better advice, motives, or talk |
| [KING-2](king-and-orders/README.md#questions) | What is an order in the player's own words, in the finished game? | one answer costs money every month |
| [END-2](difficulty-and-endings/README.md#questions) | Of ten new players, how many keep the crown? | every number of the war is tuned toward it |
| [ENEMY-1](enemy/README.md#questions) | What is the enemy in this chapter: a storm, an opponent, a person? | the three ask for different work |
| [BAT-1](battle/README.md#questions) | What should the player feel when a battle is over? | opens the next page of the model |
| [ECO-1](economy/README.md#questions) | What should money be like for a king who rules well? | what gold is for |

## The modules

Each folder begins with `README.md`: what is wanted so far, with its sources; every page the module should have in the end, and what stands today; and the questions, most important first. The letters before a question's number name its module: `BAT` is in battles.

| | Module | What it covers | Pages in the end | Its questions |
|---|---|---|---|---|
| The whole | [The whole game](whole-game/README.md) | what it is, for whom, what it is not | 6 | [GAME-1 to 6](whole-game/README.md#questions) |
|  | [Difficulty and endings](difficulty-and-endings/README.md) | how hard it is, how one loses, what comes after | 6 | [END-1 to 6](difficulty-and-endings/README.md#questions) |
|  | [Balance](balance/README.md) | how numbers are chosen and judged | 3 | [BAL-1 to 4](balance/README.md#questions) |
|  | [The tutorial](tutorial/README.md) | the first month, the first year, THE BOOKS | 6 | [TUT-1 to 4](tutorial/README.md#questions) |
| The king and his people | [The king and his orders](king-and-orders/README.md) | orders by click and in words, their price and their road | 6 | [KING-1 to 6](king-and-orders/README.md#questions) |
|  | [The council](council/README.md) | advice, quarrels, seats, arrest | 7 | [COUN-1 to 6](council/README.md#questions) |
|  | [Factions](factions/README.md) | parties against the king, the open revolt | 6 | [FAC-1 to 4](factions/README.md#questions) |
|  | [People and talk](people-and-talk/README.md) | who they are, how they speak, the talk | 5 | [PEOP-1 to 4](people-and-talk/README.md#questions) |
|  | [The story](story/README.md) | the three acts, random events, pictures | 9 | [STORY-1 to 6](story/README.md#questions) |
| The realm | [Economy](economy/README.md) | the two purses, the houses, loans, trade | 8 | [ECO-1 to 7](economy/README.md#questions) |
|  | [Land](land/README.md) | manors, buildings, land bought, taken and laid waste | 7 | [LAND-1 to 6](land/README.md#questions) |
|  | [Laws and learning](laws-and-learning/README.md) | decrees, the two scores, what the realm masters | 6 | [LAW-1 to 5](laws-and-learning/README.md#questions) |
|  | [Diplomacy](diplomacy/README.md) | foreign realms, gifts, war and peace | 3 | [DIP-1 to 4](diplomacy/README.md#questions) |
| War | [Armies](armies/README.md) | the arms, training, camps, commanders | 7 | [ARMY-1 to 5](armies/README.md#questions) |
|  | [Marching and supply](march-and-supply/README.md) | roads, food, hunger as a weapon | 7 | [SUP-1 to 6](march-and-supply/README.md#questions) |
|  | [Battles](battle/README.md) | **the model module**, with four pages written | 11 | [BAT-1 to 7](battle/README.md#questions) |
|  | [Sieges](siege/README.md) | five ways into a town, terms, walls | 6 | [SIEGE-1 to 5](siege/README.md#questions) |
|  | [The enemy](enemy/README.md) | the hosts, what they want, when they give up | 7 | [ENEMY-1 to 5](enemy/README.md#questions) |
|  | [Intelligence](intelligence/README.md) | sight, spies, letters as news | 5 | [INTEL-1 to 5](intelligence/README.md#questions) |
| What the player sees and hears | [Time and controls](time-and-controls/README.md) | the clock, what stops it, saving | 5 | [TIME-1 to 5](time-and-controls/README.md#questions) |
|  | [Screens](screens/README.md) | the desk, the pages, the letters | 7 | [SCR-1 to 6](screens/README.md#questions) |
|  | [The map](map/README.md) | what it must tell, from far and near | 7 | [MAP-1 to 6](map/README.md#questions) |
|  | [Sound](sound/README.md) | music, the sounds of the map and of the hand | 3 | [SND-1 to 4](sound/README.md#questions) |

## What a module holds

| File | It answers | When |
|---|---|---|
| `README.md` | Why is it there, what should it feel like, what is wanted, how do I know it is done well? What is still open? | always; a small module needs no more |
| `play.md` | What is it like once, from beginning to end? | when the telling takes more than half a page |
| `<subject>.md` | One subject to the end: wanted, not wanted, what if, how to tell | when a subject has a "what if" of its own, or the first page is longer than two screens |

The [templates](templates/module.md) have these headings: [module](templates/module.md), [play](templates/play.md), [subject](templates/subject.md). Leave out what does not apply. An empty heading is not kept: its question stands in the list instead.

## This folder and the rule documents

| | Here | `GAME_RULES.md` and its neighbours |
|---|---|---|
| Says | what is wanted, and why | what the game does now, exactly |
| Changes when | Samuel changes his mind | the code changes, in the same pull request |
| Numbers | only one he asked for himself | how the rule uses them; the values are in `data/` |
| Is right when | Samuel says so | it agrees with the code |

- **Nothing is written twice.** A page here names the document and the heading where the rule stands, and does not retell it.
- **A new wish is written here first**, then built; the rule goes into the rule document with the code.
- **When the two disagree**, the wish is not built yet, or something was built that nobody wanted. The page says "not built yet" with its issue, or it becomes a question. Neither is changed quietly to fit the other.
- The rule documents keep their names, their places and their text. The way from a rule to its purpose is the table above.

## Sources

Every line about what is wanted says where it comes from, and how sure it is:

| Word | It means |
|---|---|
| *Said* | Samuel's own words or decision |
| *Chosen* | he picked it from several that were put to him |
| *Agreed* | he said yes to a proposal somebody else had written |
| *Filled in* | whoever built it settled it; it is his to overturn |

His words were mostly passed on by the sessions that asked him, and stand in the issues. If one is wrong or has changed, the page changes. A thing nobody has said is a question, never a line.

**"Early"** (*Said early*) marks words from the first months. The old documents and pull requests that hold them say only "the owner", and give no name. They were written on Samuel's account and are taken as his. If one is not, or no longer holds, say so and it goes.

A question leaves its list when it is answered, and its number is not used again.
