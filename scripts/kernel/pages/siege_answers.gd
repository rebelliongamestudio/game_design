class_name SiegeAnswers
extends KernelAnswers
## What the kernel answers about the crown's own sieges (docs/architecture/KERNEL_INTERFACE.md §6):
## `kernel.sieges`. A view asks by a town's code; the rules are SiegeOrders'. Worked out when asked.


## Whether the crown besieges `town` with a unit of its own there, so that the king can command the siege.
func is_ours(town: String) -> bool:
	var state := _state()
	return state != null and SiegeOrders.of(_repo, state, town) != null


## The unit whose commander leads the siege of `town`; "" for no siege.
func commander_of(town: String) -> String:
	var state := _state()
	return SiegeOrders.commander(_repo, state, town) if state != null else ""


## The town whose siege the king can command from the card of `kind` and `code`; "" for any other card.
func town_on_card(kind: String, code: String) -> String:
	var state := _state()
	return SiegeOrders.town_on_card(_repo, state, kind, code) if state != null else ""
