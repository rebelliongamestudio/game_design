# Credit and diplomacy

This page holds how the crown borrows, what it may ask of its houses by custom, and how a foreign realm stands toward it; read it for loans, aids, gifts, tribute, plots and stances. Rows named here without a file are in `data/realm/balance.csv`.

## Loans

The crown borrows gold for a term (`LOAN_BORROW`) and repays it at once, at the end or earlier (`LOAN_REPAY`).

| Lender | What it can lend | How it feels about the crown |
|---|---|---|
| a house that holds land in the realm | what its purse holds above `house_lend_months` of tax | its regard |
| the guilds | `guild_loan_stock`, less what they have out | the guildmaster's opinion |
| a foreign realm | what its treasury holds | its standing |

- **The term** is `loan_term_months`. The lender's gift, a share of the sum, is settled when the loan is made: `loan_gift_permille_at_100` for a lender who thinks the world of the crown, rising evenly to `loan_gift_permille_at_min` for one at `loan_min_regard`. Below that he does not lend.
- **Repaying early** costs the same sum. A loan repaid on its terms is remembered well (`loan_memory_repaid`, `loan_standing_repaid`).
- **The church** frowns while the crown owes more than `loan_church_months` of its income, which here is the houses' dues less the ministers' salaries: the chaplain's opinion falls each month. In a month with no such income any debt at all does it.

### Security

Every loan needs a security worth at least the sum. One security backs one loan at a time.

- **A manor**, taken by a house only: any the crown holds, at its value ([manors.md](manors.md), "Price"). While it is pledged it can be neither sold nor offered to a house.
- **A town's revenue**, taken by every lender, in a province the crown controls. It is the whole month of tax of the manor the town stands in, tariff included, and is worth `loan_tariff_worth_months` of that. Its code in orders and saves is `tariff`.

So a loan never moves a border: only a house of the realm can end up with the land.

### Default

The lender writes two months and one month before the term. When it comes, the treasury pays what it holds. On the rest:

- a pledged manor becomes the lender's, and the rest is struck out;
- a pledged town's revenue is paid to him from the treasury each month until the debt is cleared.

A security the crown no longer holds passes or pays nothing. The lender remembers a default (`loan_memory_default`, `loan_standing_default`), and the crown's legitimacy falls (`loan_default_legitimacy`). A house that has lost its land since it lent is still repaid, still takes the manor and still remembers.

### Called in

A lender may ask for his money before the term: the event EV-18 of [RANDOM_EVENTS.md](../../../game_story/RANDOM_EVENTS.md). It is the loan the crown owes most on, of those not in default. The king may

- **pay** that day, as at the term;
- **take new terms**: a whole term from that day on the same security, with the lender's gift at today's regard added once more to all that is owed. Only a lender who would lend today gives them;
- **refuse**, which is a default with nothing paid.

## Aids

By custom the king may ask every house for a special payment (`AID_ASK`): `aid_permille` of a year of its tax, as far as its purse goes.

- **Three occasions are custom**, each once a reign and at no cost in goodwill: to ransom the king, to knight his heir, to marry his eldest daughter. The knighting opens with Act II (`aid_knight_from_tick`). The other two are refused: the game has no captured king and no royal wedding yet.
- **For any other cause** the houses pay the same and every one of them remembers it (`aid_memory_outside`). Asked again within `aid_repeat_months` of the last, it costs twice as much as that one did, and so on. The crown may ask for one every `aid_rest_months`, and the button says what it costs now.

## Standing

Each foreign realm has a **standing** toward the crown, from −100 to 100. The stance the player reads (Friendly, Neutral, Suspicion, Rival, Enemy) is the band the standing lies in, by `data/realm/standing_bands.csv`. A stance changes only once the standing is `standing_band_margin` past the edge, so it does not flicker.

- At the start each realm's stance in the map pack sets its standing, inside that band.
- Ally, Vassal and Suzerain are treaties, not bands. They do not move.
- The rebels are no foreign realm: they have no standing, and none of what follows is open to them.

| What moves it | How |
|---|---|
| an open trade route | up each month, `standing_trade_open`, as far as `standing_trade_cap` |
| closing one | down, `standing_trade_closed` |
| a gift, a tribute | up ("Gifts and tribute") |
| a loan repaid, or in default | up, or down ("Loans") |
| its host stands in the realm, or the crown besieges a town it defends | to `standing_host_cross` at once. Nothing raises it until that is over and `standing_lock_days` have passed |

**What the band decides**: the tolls on trade with that realm ([trade.md](trade.md), "Trade routes and tolls") and whether it plots. The standing itself decides whether the realm lends, and for what gift.

Standing starts no war and ends none. A war is a host on the march, and the stance follows it.

A realm's treasury is one number. Each month it moves part of the way (`foreign_treasury_refill_permille`) toward `foreign_treasury_months` of that realm's crown income, so loans, gifts and plots are paid from and into something that finds its level again.

## Gifts and tribute

- **A gift** (`REALM_GIFT`) is gold paid once. It raises the standing by its size against the realm's monthly income (`gift_points_per_month`), up to `gift_points_max`, and is worth less for each gift of the last year (`gift_repeat_cut_permille`).
- **Tribute** (`TRIBUTE_SET`) is gold paid each month's end for a set number of months, or until the king ends it. Each month paid in full raises the standing (`tribute_standing`) and lowers the crown's legitimacy (`tribute_legitimacy`). The militarists on the council dislike it.
- **Tribute can keep a host at home.** Paid in full to the raider realm for `tribute_keeps_reserve_months` in a row, up to the last month's end before its reserve host's day, it keeps that host home for good. The main host and the foray come all the same ([PROLOGUE_ACTS.md](../PROLOGUE_ACTS.md) §4.1).
- **The order says what it buys before he pays**: that it would keep the reserve home, that too few months are left, or that the closed river road already keeps it there and tribute adds nothing.

## Plots

A realm whose stance is Rival or Enemy, and whose treasury holds more than `plot_spare_months` of its income, pays the house with the lowest regard each month: `plot_permille` of what lies above that. The house's purse grows and its memory of the crown falls (`plot_memory`).

A spymaster with intrigue of `plot_find_skill` or more finds it out, and his letter names who paid and who was paid. Otherwise the house's log shows only gold, for no reason the court knows. No realm begins the game as a Rival or an Enemy of the crown, so plots follow from bad diplomacy or war.

## A realm's page

It opens from the stance on any card of the realm's land ([GAME_RULES.md](../GAME_RULES.md), "The screens").

- **A foreign realm's** tells its standing and stance, this month's toll, its treasury as a word, what the crown owes it, the tribute set and what a tribute would buy. It offers a gift of one month of its income, a tribute (`tribute_default_permille` of that, for `tribute_default_months`) or the end of the one set, and a loan.
- **The player's own** is the crown's credit: each open loan with its lender, sum, term, security and repayment, what the guilds can still lend, the aids, the king's own gold for the treasury, the royal relief, and whom he holds in his cells.
- **A page's loan** is all the lender can lend, against the least valuable security that covers it and that he takes: for a house a manor outside a town before a town's revenue. Where none covers it, it is as much as the most valuable covers.
