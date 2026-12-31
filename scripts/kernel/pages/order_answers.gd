class_name OrderAnswers
extends KernelAnswers
## What the kernel answers about orders before they are given, and about the WAR ROOM's drafts
## (docs/architecture/KERNEL_INTERFACE.md §6): `kernel.orders`. Each answer is worked out when asked: a draft,
## which the room reads as it redraws, is one look into a table.

## Fills in each offer's `error`: why its order is refused now, Msg.ok() when it may be given.
func fill_refusals(offers: Array[OrderOffer]) -> void:
	ActionSystem.check_offers(offers, _repo, _state())


## Why `request` is refused now, a message; Msg.ok() when the kernel would take it.
func refusal_of(request: ActionRequest) -> Dictionary:
	return ActionSystem.new(_repo).validate(request, _state())


## Why no unit could ever be sent where an army order says, and nothing of its price: what a draft is held to
## until it is sealed (ActionSystem.validate_place).
func place_refusal_of(request: ActionRequest) -> Dictionary:
	return ActionSystem.new(_repo).validate_place(request, _state())


## What the model may name in the orders it proposes, line by line, in the order of the tables of orders.
func choices() -> Array[OrderChoice]:
	var out: Array[OrderChoice] = []
	for code in _repo.actions:
		if ActionRule.executes(_repo, code):
			out.append_array(CrownOrders.of(_repo, _state(), ActionRequest.make(code)).choices())
	return out


## What came of the orders given since the month began, copies, the oldest first; the month's effects of the laws
## stand among them.
func outcomes_this_month() -> Array[OrderOutcome]:
	var out: Array[OrderOutcome] = []
	for outcome in _state().orders.recent_outcomes:
		out.append(outcome.clone() as OrderOutcome)
	return out


## The drill of the whole army, with what refuses it now.
func drill() -> OrderOffer:
	var offer := RealmOrders.drill(_repo, _state())
	fill_refusals([offer])
	return offer


## What laying `province` waste asks and brings.
func waste_terms(province: String) -> FactCard:
	return ScorchedLand.terms(_repo, _state(), province)


## Where units that march together stand at the end, by code, pack px: `from` is where each stands now, as the
## one who orders sees it. Empty for one unit and for a point in a town's reach.
func places_abreast(from: Dictionary, waypoints: Array, dest: Vector2) -> Dictionary[String, Vector2]:
	return ArmyAbreast.places(_repo, _state(), from, waypoints, dest)


## The order pencilled for the unit, a copy; null for none.
func draft_of(code: String) -> WarDraft:
	var draft := WarDraft.of(_state(), code) if _state() != null else null
	return draft.clone() if draft != null else null


## Whether any order is pencilled.
func has_drafts() -> bool:
	return _state() != null and WarDrafts.any(_state())
