# THE BOOKS

This document holds how an entry of THE BOOKS is made: its parts, how a name on a screen leads to it, and how it is written.

| Section | Open it for |
|---|---|
| What an entry holds | the parts and their columns |
| How a name leads to one | the names on cards and pages that open an entry |
| How one is written | the rule, the quotation, and what is true of our own Middle Ages |

THE BOOKS are the game's reference, a tab in the bottom bar: a word the player does not know is found there at once, and an entry is worth reading for itself. They explain the rules and the time. How far the stories have come is the CHRONICLE's.

An entry is a row of `data/screens/ui/book_entries.csv`, under one of six sections: battle, arms and gear, laws, learning, manors, life and custom. The entries stand in the file's order. It changes nothing in the game and does not hold the clock.

## What an entry holds

| Part | Column | Every entry? |
|---|---|---|
| What it means for the player | `rule` | yes |
| Its figures, a line each | `lines`, split by `\|` | where it has any |
| What somebody of the realm wrote of it | `quote`, `quoted_from` | about two in three |
| What is true of our own Middle Ages | `history`, `history_source` | about one in three |
| The entries it points at | `see` | where there are any |
| A picture the game already has | `picture`: `army:`, `estate:`, `building:` or `learning:` and its key | where one fits |

## How a name leads to one

A name on a card or a page that has an entry carries a dotted line under it; a click opens the entry. `data/screens/ui/book_terms.csv` says which name leads where, by the code the game already uses for it: `fact:`, `good:`, `building:`, `law:`, `learning:`, `axis:`, `tactic:` or `window:`. A name with no row leads nowhere.

- On a card the name leads to THE BOOKS and the value beside it to a page (a person, a house, a manor).
- THE BOOKS lie over what is open. Closed, they leave it as it was, a choice half made included.
- A name gets a row only if its entry explains it. A near match is worse than none.

They stand on the map's cards, the sheet of the law in hand, the LEARNING page (a sheet that can be taken is taken by a press anywhere; its name leads on once it is in hand), the choice of tactics, the parley, a battle's result, the war room's folio (docked and held up, with the block of a siege) and the prisoner window. A new place marks its names with `BookTerm.mark`.

## How one is written

**The rule**

1. Two to four plain sentences, first what the thing means for the player.
2. **No figure is written in the text.** The text names it (`{horse_attack_signed}`), and a row of `data/screens/ui/book_figures.csv` says which table holds it, so an entry follows the balance. What a placeholder ends in says how it is shown (`Words`).
3. Only rules that are built. Each is checked against the code or its data before it is written.

**The quotation**

1. One or two sentences about one small thing that happened. It sums nothing up and teaches nothing.
2. It comes from one of five books, each with its own voice:
   - the royal armoury's book: talks too much, and is sorry for the gear;
   - the Steward's old accounts: notes of several stewards, short, only sums;
   - a monastery's journal: weather, harvests, who died;
   - an old soldier, written down by somebody else: not quite to be trusted;
   - cases of the market court: who was charged, and what they were fined.
3. An entry with no good line has none. Lengths differ.
4. It may touch the realm's history and never explains it. What the prologue does not show ([REALM_HISTORY.md](REALM_HISTORY.md) §6) is not in THE BOOKS either.

**Our own Middle Ages**

1. A paragraph of its own under its own head, apart from the realm.
2. Every statement was read somewhere, and `history_source` says where. What cannot be found is not written.

All of it is authored; no model writes an entry. `tests/kernel/pages/test_books.gd` checks the figures, the links, the sources, the names that lead here and both languages.
