class_name LawAnswers
extends KernelAnswers
## What the kernel answers about the laws (docs/architecture/KERNEL_INTERFACE.md §6): `kernel.laws`. A view
## asks by a law's code; the rules are LawSystem's. Worked out when asked.


## The value the crown has decreed, or the law's own where nobody has; "" for no such law.
func decreed(law: String) -> String:
	return LawSystem.decreed(_repo, _state(), law)


## The number of the decree that stands: it moves with each new one. 0 for none since the reign began.
func decree_id(law: String) -> int:
	return LawDecree.id_of(_state(), law)


## What the realm would be with `law` at `value` (LawAhead). It settles a copy: keep the answer until what it
## read changes.
func ahead(law: String, value: String) -> LawAhead:
	return LawAhead.of(_repo, _state(), law, value)


## Who at the table minds the decree that was given most; null where nobody does.
func objection(outcome: OrderOutcome) -> LawJudgement.Objection:
	return LawJudgement.objection(_state(), outcome)
