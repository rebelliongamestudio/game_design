# An empty treasury

This page holds who is paid first at the month's end and what happens when the treasury cannot pay; read it for arrears, warnings, desertion for want of pay, and the king's own gold. Rows named here are in `data/realm/balance.csv`.

## Who is paid first

At the month's end the crown's income and its bills come in this order:

1. the houses' dues come in;
2. loans that fall due are paid, and the revenue of towns pledged for a loan in default;
3. the ministers' salaries;
4. the trade tolls come in;
5. the men's pay: the crown's own first, a hired company among them, then the houses' men past their free days;
6. tribute to foreign realms.

The ministers are paid in full whatever the treasury holds. The rest is paid only as far as it goes, and what is missing is not all treated alike: a loan is in default, pay is **owed** and written down for each regiment, and a tribute that falls short is not owed, but breaks its run of months.

While the treasury holds nothing, or owes any man his pay, the figure beside it in the top bar is what this month will bring, and not what the last one did. Its hint says how much pay will still be owed at the month's end.

## The steps

| | What happens | Who tells the king |
|---|---|---|
| 1 | The treasury will be empty within `steward_treasury_warn_months` | the Steward, in council, with the month |
| 2 | Pay is a month behind: the unpaid regiments lose heart | the marshal, each month that pay is owed |
| 3 | `army_unpaid_desert_months` behind: their men begin to desert | the same letter, which also names the day the houses go home |
| 4 | `army_unpaid_leave_months` behind: the houses take their regiments home | each house, by letter |
| 5 | A loan falls due and is not paid: the security is taken | the lender, two months and one month before ([credit_and_diplomacy.md](credit_and_diplomacy.md), "Default") |

- **Step 1** weighs a month of the crown's pay, for every regiment it pays today and where it stands today, against the month's income: the dues that reach it and the tolls, less the salaries. Arrears are left out.
- **Step 2** counts each regiment's months in a row unpaid. From the first, its morale drifts toward a lower mark (`army_morale_unpaid_mark`).
- **Step 3** makes want of pay a fourth cause of desertion, beside low morale, poor training and hunger ([GAME_RULES.md](../GAME_RULES.md), "Supply, hunger and conduct").
- **Step 4** takes home a house's regiments in service, with no thanks for sending them. One in a battle or a besieged town goes the first day it is free. The arrears stay: a house summoned again while its men are still that far behind takes them home again. The house's memory falls each month its men are owed, and not a second time for leaving.

None of this ends the reign. The houses' purses, their men and their regard are what a faction lives on ([COUNCIL_SYSTEM.md](../COUNCIL_SYSTEM.md), "Factions").

## Sending the idle home

The marshal's letter on missed pay also says what is spent for nothing: the regiments the crown pays at the field rate that stand in the realm with no enemy within `pay_letter_foe_km`, hold no siege and are not on the march. It gives what a month of them costs where they stand and at home, and names the dearest (`pay_letter_regiments`).

It offers the orders that send them all home as things stand when the letter is read: one for the crown's own (`CROWN_SEND_HOME`), one for the men of each house. The first costs no gold and needs no courier, so that a king with nothing in the treasury can still give it; its price is what the militarists on the council think of it.

## The king's own gold

The king may give the treasury any sum out of his own purse at any time (`TREASURY_GIFT`). It is a gift and no loan: no order takes it back, and what it costs him is the land it could have bought.

- The page of his own realm offers a step (`own_gold_gift_step` in `data/economy/balance.csv`) and all he has.
- An order the treasury cannot pay is refused with its price. When his own purse would cover what is missing, the refusal says what that holds and leads to the page.
- With the warning of step 1 the Steward proposes the sum that keeps the pay for those months, as far as his purse goes.
