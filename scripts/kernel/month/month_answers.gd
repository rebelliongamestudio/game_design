class_name MonthAnswers
extends KernelAnswers
## What the kernel answers about the month under way (docs/architecture/KERNEL_INTERFACE.md §6): `kernel.month`.
## The rules are MonthAhead's. It stands with the month, above the other subjects' answers, because the month's
## end asks them all (KERNEL_INTERNALS.md §1).


## Whether a month of the reign has been lived and closed.
func has_lived_one() -> bool:
	return MonthAhead._has_lived_a_month(_state())


## Whether the treasury cannot pay what it is asked.
func is_short() -> bool:
	return MonthAhead._is_short(_state())


## What the month will do to each purse, still to be worked out: it reads a copy of the state as it is now, a
## little at each `step`.
func ahead() -> MonthAhead:
	return MonthAhead.new(_repo, _state())
