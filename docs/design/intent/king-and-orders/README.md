# The king and his orders

The player as king, though no figure of his stands on the map; how he gives an order by click or in his own words, what it costs, how long it rides, when it is refused, and how it is taken back. What a minister says to it is [people and talk](../people-and-talk/README.md); what the council advises is [the council](../council/README.md).

**As built:** [GAME_RULES.md](../../GAME_RULES.md), "The king and his orders" and "Laws"; [COUNCIL_SYSTEM.md](../../COUNCIL_SYSTEM.md), "Every order has a place of its own" and "Council debates"; [how_to_play.md](../../how_to_play.md), "Speaking and giving orders". **Data:** `data/realm/order_costs.csv`, `data/realm/laws.csv`, `data/intel/balance.csv`.

## Why it is there

> *Not said yet: **KING-1**.*

## What the player should feel

> *Not said yet: **KING-1**; with what he writes himself: **KING-2**; while a courier rides: **KING-3**.*

## Once, from beginning to end

> *Not said yet. The answers to **KING-1** to **KING-3** begin `play.md`.*

## Wanted, and not wanted

- **The king is no unit the player moves.** What was open only where he stood is open everywhere, the rites before a battle and the choice of tactics among it. *Said, [#1909](https://github.com/rebelliongamestudio/game_design/issues/1909): 「我希望删掉国王这个单位，不要作为可操控性单位了。国王单位相应的战略特征请更改为普遍的特征，包括对峙时的仪式，战术的处理等。」*
- **"I ride to the army" stays as a choice in the story**, with its price. Nothing moves on the map for it. *Chosen, #1909, "Decided by Samuel".*
- **A decree can be taken back** when two ministers quarrel over it, at the price of a new decree. *Said, [#1992](https://github.com/rebelliongamestudio/game_design/issues/1992): 「能收回」; seen and agreed, [#1992](https://github.com/rebelliongamestudio/game_design/issues/1992#issuecomment-8186901584): 「可以，合并」.*
- **The other answers in that quarrel say that the decree stands.** *Said, #1992, "Decided by Samuel".*
- **An order that only a minister's button or typing could give gets a place of its own**: the whisperers, the empty chair, the drill, the road. *Chosen, [#1337](https://github.com/rebelliongamestudio/game_design/issues/1337), "Decided by Samuel".*
- **Without an AI key there is no line to write on**, and the settings say once what a key is for. *Agreed, [#1874](https://github.com/rebelliongamestudio/game_design/issues/1874#issuecomment-8140749171): 「都按建议」.*
- **A march to a place on the water near a shore goes to the nearest shore**, and the map shows that before the order is given. *Chosen, [#1281](https://github.com/rebelliongamestudio/game_design/issues/1281#issuecomment-8030783432): 「改到最近岸边」.*

## How to tell it is done well

- Every regiment of the player's can be chosen and given an order, one beside a town too. *Said early, as a fault he met, [#376](https://github.com/rebelliongamestudio/game_design/pull/376): 「有时候我无法选择一个我方军队对其进行下令，特别是城镇边上的那些」.*

> *More is not said yet. Whether an order that cannot be given is grey or hidden: **BAT-5** in [battles](../battle/README.md#questions).*

## Pages

All the pages this module should have in the end, in the order to write them. First is `own-words.md`: how much typing matters decides how every other order has to be reachable.

| Page | The question it answers | Now |
|---|---|---|
| `own-words.md` | What can the player do by writing that no button does, and what does he get back? | not yet; begins with KING-2 |
| `play.md` | What is it like to give one order, from the wish to the news that it is done? | not yet; begins with KING-1, KING-3 |
| `couriers.md` | What does it mean for the player that his word needs days to arrive? | not yet; begins with KING-3 |
| `second-thoughts.md` | What can the king take back, until when, and at what price? | not yet; what is said above is enough to begin; then KING-4 |
| `price.md` | What does an order cost besides gold, and when does the player feel it? | not yet; begins with KING-5 |
| `the-king.md` | Who is this king: what do people see of him, and what can happen to him? | not yet; begins with KING-6 |

## Questions

Most important first. A letter is enough for an answer; so are "I don't mind" and "choose for me and show me".

1. **KING-1** What should being king feel like, more than anything else?
   A: "My word is law, but it travels slowly." B: "Everybody wants something from me." C: "I see the whole board and plan ahead."
   *It decides whether work goes into the orders and their road, the people at the table, or the overview.*
2. **KING-2** The player writes an order in his own words. What is that in the finished game?
   A: the heart of it; every buyer has it, and the buttons are the help. B: an extra for those who bring a key; the buttons are complete without it. C: writing is for talking to people; orders are given by click. D: it goes.
   *An earlier plan says A ([PRD.md](../../PRD.md) §1 and §8), and wants new players to write one unasked (§9). Today a player without a key has no line to write on, and one with a key has six written orders a month. A means a service that has to be paid for every month.*
3. **KING-3** An order takes days to arrive. What should that bring to the game?
   A: danger: it may come too late, and the player must think ahead. B: a touch of the time, hardly felt. C: danger at the border, hardly felt near the capital.
   *Today units in a battle and ships obey at once, everybody else waits for a rider. No document says what the wait is for.*
4. **KING-4** The player gives an order and at once thinks better of it. What then?
   A: free, until time runs on. B: he pays again, as for any new order. C: an army may be called back freely, a decree may not.
   *Taking back is decided only for a quarrel in council. Elsewhere a new order replaces the old one and is paid like any other, and a law has to wait before it can be changed again.*
5. **KING-5** Must every order cost something?
   A: yes, always, even if it is only two pieces of gold. B: only where the price makes him hesitate; the small fees go. C: small ones cost no gold, but somebody's goodwill.
   *A march costs 2 gold and a purchase of land 2 for the notary, where a quiet king held some 24,000 in month 11 ([#1564](https://github.com/rebelliongamestudio/game_design/issues/1564)).*
6. **KING-6** He is not on the map. Where does the player meet the king himself?
   A: nowhere; the king is whoever sits at the desk. B: in pictures and scenes. C: he has a page of his own, and things can happen to him.
   *It decides what new pictures may show, and whether an illness, a wound or a journey of his can be written.*
