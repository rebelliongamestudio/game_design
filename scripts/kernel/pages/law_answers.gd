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
