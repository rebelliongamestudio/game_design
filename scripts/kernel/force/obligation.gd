@abstract
class_name Obligation
extends StateRecord
## What the crown owes somebody by a month: to whom, since when, until when, and how it stands.
## A CrownLoan is owed in gold, a RoyalPromise in an order the king has yet to give.

const OPEN := "open"
const KEPT := "kept"
## Its month passed and it was not kept.
const BROKEN := "broken"


## Whom it is owed to: a character's id, or a lender as CrownLoans names one.
var to := ""
var from_tick := 0
var due_tick := 0
var status := OPEN


func is_open() -> bool:
	return status == OPEN


func is_broken() -> bool:
	return status == BROKEN


## The months to its last one: 0 in that month, less once it has passed.
func months_left(state: GameState) -> int:
	return due_tick - state.tick
