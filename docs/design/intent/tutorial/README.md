# The tutorial

How somebody who has never seen the game learns to play it: the first month, the first year, what a refusal says, and THE BOOKS. The scenes as a tale are [the story](../story/README.md); how the ministers' help fades is [the council](../council/README.md); how hard the first year is belongs with [difficulty and endings](../difficulty-and-endings/README.md).

**As built:** [PROLOGUE_ACTS.md](../../PROLOGUE_ACTS.md) §3.8 for the first month; [CHAPTER_0.md](../../CHAPTER_0.md) §8 for what each scene of Act I teaches; [COUNCIL_SYSTEM.md](../../COUNCIL_SYSTEM.md), "Scaffolding decay"; [REFERENCE_BOOK.md](../../REFERENCE_BOOK.md). **Data:** `data/story/`, `data/council/order_lessons.csv`, `data/screens/ui/book_entries.csv`.

## Why it is there

Of the first month: to teach the basic operations of the economy and of war, by events of the main story and not by small matters added beside it. *Said, [#1991](https://github.com/rebelliongamestudio/game_design/issues/1991): 「不是简单加两个小事，而要加上主线教学流程事件，主要教玩家经济和军事的基本操作。」*

## What the player should feel

> *Not said yet: **TUT-1**.*

## Once, from beginning to end

The first month, as agreed, is the table under "Design" in [#1991](https://github.com/rebelliongamestudio/game_design/issues/1991): a granary that nobody believes will have no lock, men sent, a road opened, and the question of who holds the key.

> *The rest of the first year is not said yet: **TUT-1**.*

## Wanted, and not wanted

**The first month** *(agreed, [#1991](https://github.com/rebelliongamestudio/game_design/issues/1991): 「照提议做」)*

- **No battle in it.**
- **The king's first march is toward hungry people**, and there is an answer that sends no men.
- **Every lesson has three answers**: do it himself, leave it to the councillor, or refuse.
- **The sheaf on the doorpost and the Duke's wish for the key are shown early.**

**The first year**

- **The ministers propose orders with a button**, and stop when the year is over. A player who wants the help for ever keeps it. *Chosen, [#1337](https://github.com/rebelliongamestudio/game_design/issues/1337).*
- **An unwise offer is made only with what follows from it.** *Said, [#1516](https://github.com/rebelliongamestudio/game_design/pull/1516): 「提议，但说明后果」.*

**THE BOOKS**

- **A place to look up what the game's words mean**: units and gear, battles and sieges, laws, manors, and what was particular about the Middle Ages. *Said, [#1684](https://github.com/rebelliongamestudio/game_design/issues/1684).*
- **An entry gives the rule in plain words first**, then a line or two from a book of the game's world. Not rules alone, and not everything in the voice of the time. *Chosen, #1684.*

## How to tell it is done well

- By day 30 the player has met these: build, decree a law, read the month's account; march, supply, camp. *Agreed, [#1991](https://github.com/rebelliongamestudio/game_design/issues/1991).*

> *What they can do after a year is not said yet: **TUT-1**, **END-4**.*

## Pages

All the pages this module should have in the end, in the order to write them. First `first-month.md`: its design is agreed and only has to be brought together.

| Page | The question it answers | Now |
|---|---|---|
| `first-month.md` | What does the player do on which day, and what if they will not? | not yet; what is said above is enough to begin |
| `first-year.md` | What is learned after the first month, in which order, and what is left for later? | not yet; begins with TUT-1, END-4 |
| `learning-war.md` | How does the player come through the first battle without having been taught one? | not yet; begins with TUT-2 |
| `after-an-order.md` | What does the game say when an order is given, and when it is refused? | not yet; begins with TUT-3 |
| `the-books.md` | What does a player look up, and what makes an entry worth reading? | not yet; what is said above is enough to begin |
| `second-time.md` | What does somebody meet who knows all this already? | not yet; begins with TUT-4 |

## Questions

Most important first. A letter is enough for an answer; so are "I don't mind" and "choose for me and show me".

1. **TUT-1** The first year is over and the ministers stop proposing. What should a new player be able to say?
   A: "I can run this realm by myself." B: "I know these people and what they want; the rest I will learn." C: "I have made a mess once, and I know why."
   *The first month has its list of lessons. The other eleven have scenes that each teach something, and nothing says what they should add up to.*
2. **TUT-2** The first month has no battle. Where does a new player learn to fight one?
   A: in the foray of month 4, led through it as through the first month. B: in the battle's window itself, which explains each choice the first time. C: by losing one that does not matter much.
   *Left alone, the lords of the border meet those riders themselves ([PROLOGUE_ACTS.md](../../PROLOGUE_ACTS.md) §3.5), so many players may first see a battle in month 20, when the main army comes.*
3. **TUT-3** In the first year, when should a minister explain what an order has done?
   A: the first time for each kind of order, as today. B: after every order. C: only when something came of it that the player could not expect.
   *Whoever built it chose A and left it for you to change ([#1695](https://github.com/rebelliongamestudio/game_design/issues/1695)).*
4. **TUT-4** Somebody begins a second reign. What of the lessons?
   A: one setting turns them all off. B: they stay, for they are part of the story. C: a lesson goes away by itself once the player has done the thing.
   *Today it is partly C: the scenes of the granary and the tax are left out for a king who has already done it. No setting turns the lessons off.*
