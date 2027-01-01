class_name CrownOrder
extends RefCounted
## One kind of order the king gives, whole in one class: why it is refused now, and what it does. A new
## order extends this and takes one line in CrownOrders. What every order shares (its fee, its rest, what
## the council thinks of it, the promises it keeps) is ActionSystem's, before and after it.

var data: DataRepository
var state: GameState
var request: ActionRequest
var params: Dictionary
## What it did, in order: the lines of the outcome.
var effects: Array[Effect] = []
## What the council judges it by (data/realm/action_signatures.csv): its params, unless carry_out says otherwise.
var judged := {}
## Why it could not be done after all; Msg.ok() when it was. Only an order that `may_fail` sets it.
var failed := Msg.ok()


func setup(repo: DataRepository, live: GameState, req: ActionRequest) -> CrownOrder:
	data = repo
	state = live
	request = req
	params = req.params
	judged = req.params
	return self


## The order carried out from first to last by itself, or, without `commit`, tried and dropped; null for one that goes the
## common way, as every order does unless its fee, its letters and its deed must stand or fall in one transaction. Those are
## the orders about captives (PrisonerOrder) and no others: nothing below is asked of them, nor does the council judge them
## or a promise count them kept. tests/kernel/orders/test_crown_order.gd names them, and another is named there with its reason.
func whole(_commit: bool) -> OrderOutcome:
	return null


## What it did when it was given before under the same request id, or a refusal when it cannot be read or the id stands
## for another order; null for a new one, and for every order that has no such id. A repeated order changes nothing.
func _answered_before() -> OrderOutcome:
	return null


## The gold it takes for itself, besides the fee of its row of costs, where that is known without a look at anything
## else that may refuse it: ActionSystem asks for both together before `refusal`, and takes this one before `carry_out`.
## A price that hangs on what the order names (a candidate, a company, a loan) is no price() but the order's own affair:
## its `refusal` asks for it, by `short_of` where the words are the common ones, and its `carry_out` pays it.
func price() -> float:
	return data.actions[request.action_code].gold_cost(data)


## Whether nothing at all is taken for it this time: neither price() nor the fee of its row of costs, always charged or
## not. ActionSystem asks it for the check and for the charge, and a page that names the price asks it too. Only a side
## that gives itself up is free (BattleWarrantOrder).
func is_free() -> bool:
	return false


## What its rest is kept under in `state.orders.cooldowns`.
func _rest_key() -> String:
	return request.action_code


## Msg.ok(), or why it cannot be given now. `fee` is the gold ActionSystem takes for it: price() and the fee.
func refusal(_fee: float) -> Dictionary:
	return Msg.ok()


## Why the place it names cannot be chosen, whatever the purse holds: a pencil on the war map costs nothing. That is
## only whose regiment it is, for an order that names no place; one that names one says more (ArmyMarchOrder).
func _place_refusal() -> Dictionary:
	return ActionValidators._regiment_refusal(data, state, request, false)


## Whether it answers for its own rest and its own gold: `refusal` is asked before those that every order shares.
func _rests_itself() -> bool:
	return false


## Whether `carry_out` may find that it cannot be done, and say why in `failed`. It fails before it has changed anything,
## or with all it did in a StateTx it does not commit: a debug build stops at one that fails and has changed the state.
## `price()` is taken before it, so an order with one does not fail.
func _may_fail() -> bool:
	return false


## The codes the model may name in it now, a line or more, where its notes in the table of orders do not say them; none
## for an order whose notes do. No param is asked.
func choices() -> Array[OrderChoice]:
	return []


## Does it; `refusal` was Msg.ok() just before.
func carry_out() -> void:
	pass


## What is left to do once the council has judged the order and its costs are paid.
func _conclude() -> void:
	pass


## Keeps the receipt of an order that `answered_before` finds again by its request id, and returns the outcome as it was
## kept: that one the caller is told and the month remembers.
func file(outcome: OrderOutcome) -> OrderOutcome:
	return outcome


## Msg.ok(), or that the treasury has no `gold`, which is all that the order takes.
func _short_of(gold: float) -> Dictionary:
	if Purses.available_gold(state) >= gold:
		return Msg.ok()
	return Purses.too_dear(state, gold, Msg.make("order.refused.no_gold",
		{"action": data.actions[request.action_code].named(), "gold": int(gold)}))


func pay(metric: String, delta: float, reason: Variant) -> void:
	_move(state, effects, metric, delta, reason)


func note(area: String, what: Variant) -> void:
	effects.append(Effect.Note.new(area, what))


## Moves a purse or a metric, and tells it in `told`.
static func _move(live: GameState, told: Array[Effect], metric: String, delta: float, reason: Variant) -> void:
	Purses.move(live, metric, delta, reason, true)
	told.append(Change.OfMetric.new(metric, delta, reason))


## Gives `order` to `code`: by the king himself, with a courier who waits to set out for it
## (CourierSystem.joinable: no second fee), or with one of its own, his fee a line of `told`. The regiment is
## untouched until it has the order.
static func _send(repo: DataRepository, live: GameState, told: Array[Effect], code: String, order: CourierOrder,
		what: Variant) -> CourierArrivals.Sent:
	if CourierSystem.needs_none(live, code):
		var delivered := CourierArrivals.deliver_local(repo, live, code, order)
		told.append(Effect.Note.new("army", Msg.make("outcome.courier.king_direct", {"regiment": code, "what": what})))
		return delivered
	var before := CourierSystem.last_number(live)
	var sent := CourierArrivals.Sent.new()
	sent.rider = CourierSystem.dispatch(repo, live, CourierKind.ORDINARY, code, order)
	sent.order_id = sent.rider.id
	var days := CourierSystem.days_left(repo, live, sent.rider)
	if CourierSystem.last_number(live) == before:
		told.append(Effect.Note.new("army", Msg.make("outcome.courier.carries_too", {"regiment": code, "what": what, "n": days})))
		return sent
	_move(live, told, "treasury", -float(CourierKind.fee_of(repo, CourierKind.ORDINARY)),
		Msg.make("outcome.courier.fee", {"regiment": code}))
	told.append(Effect.Note.new("army", Msg.make("outcome.courier.rides", {"regiment": code, "what": what, "n": days})))
	return sent


## Every character of the house `family`; none for "".
static func _family_members(live: GameState, family: String) -> Array[Character]:
	var out: Array[Character] = []
	for id in live.people.characters:
		if family != "" and (live.people.characters[id] as Character).family_name == family:
			out.append(live.people.characters[id])
	return out
