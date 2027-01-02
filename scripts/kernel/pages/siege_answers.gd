class_name SiegeAnswers
extends KernelAnswers
## What the kernel answers about the crown's sieges (docs/architecture/KERNEL_INTERFACE.md §6):
## `kernel.sieges`. A view asks by a town's code; the rules are SiegeOrders'. Worked out when asked.


## Whether the crown besieges `town` with a unit of its own there, so that the king can command the siege.
func is_ours(town: String) -> bool:
	var state := _state()
	return state != null and SiegeOrders.of(_repo, state, town) != null


## The unit whose commander leads the siege of `town`; "" for no siege.
func commander_of(town: String) -> String:
	var state := _state()
	return SiegeGround.commander(_repo, state, town) if state != null else ""


## The town whose siege the king can command from the card of `kind` and `code`; "" for any other card.
func town_on_card(kind: String, code: String) -> String:
	var state := _state()
	return SiegeOrders.town_on_card(_repo, state, kind, code) if state != null else ""


# --- A siege to be ordered ----------------------------------------------------------

## Whether `town` is one the crown can be told to besiege: of a realm it is at war with.
func can_besiege(town: String) -> bool:
	return ArmySieges.can_besiege(_repo, _state(), _repo.resolve_realm("player_realm"), town)


## Why `codes` cannot be sent to besiege `town`, a message; Msg.ok() when they can.
func refusal(codes: Array, town: String) -> Dictionary:
	var why := ArmySieges.unknown_refusal(_repo, _state(), town)
	if not Msg.is_ok(why):
		return why
	return ArmyTasks.preview(_repo, _state(), _repo.resolve_realm("player_realm"), order_for(codes, town).params).error


## The order that `codes` besiege `town`.
func order_for(codes: Array, town: String) -> ActionRequest:
	return ArmySieges.order_for(_repo, _state(), codes, town)


# --- The siege's page -----------------------------------------------------------------

## The siege the unit lies in, as its commander's page shows it; null for a unit in none.
func page_of(code: String) -> SiegePage:
	return SiegePage._of(_repo, _state(), code)


## What `men` put to `tactic` before `town` get done, a message.
func buys(town: String, tactic: String, men: int) -> Dictionary:
	return SiegePage._buys(_repo, _state(), town, tactic, men)


## What it costs to divide the men as `alloc` says (tactic -> men), or why it cannot be ordered.
func plan_quote(town: String, alloc: Dictionary) -> SiegePage.Quote:
	return SiegePage._plan_quote(_repo, _state(), town, alloc)


## The same for a storm of the walls.
func storm_quote(town: String) -> SiegePage.Quote:
	return SiegePage._storm_quote(_repo, _state(), town)


## The same for an offer of terms (SiegeOrders.offer_of).
func terms_quote(town: String, offer: Dictionary) -> SiegePage.Quote:
	return SiegePage._terms_quote(_repo, _state(), town, offer)


## The same for lifting the siege.
func lift_quote(town: String) -> SiegePage.Quote:
	return SiegePage._lift_quote(_repo, _state(), town)
