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


func setup(repo: DataRepository, live: GameState, req: ActionRequest) -> CrownOrder:
	data = repo
	state = live
	request = req
	params = req.params
	judged = req.params
	return self


## Msg.ok(), or why it cannot be given now. `fee` is the gold its row of costs takes besides its own price.
func refusal(_fee: float) -> Dictionary:
	return Msg.ok()


## Why the place it names cannot be chosen, whatever the purse holds: a pencil on the war map costs nothing.
func place_refusal() -> Dictionary:
	return refusal(0.0)


## Does it; `refusal` was Msg.ok() just before.
func carry_out() -> void:
	pass


func pay(metric: String, delta: float, reason: Variant) -> void:
	move(state, effects, metric, delta, reason)


func note(area: String, what: Variant) -> void:
	effects.append(Effect.Note.new(area, what))


## Moves a purse or a metric, and tells it in `told`.
static func move(live: GameState, told: Array[Effect], metric: String, delta: float, reason: Variant) -> void:
	Purses.move(live, metric, delta, reason, true)
	told.append(Change.OfMetric.new(metric, delta, reason))


## Gives `order` to `code`: by the king himself, with a courier who waits to set out for it
## (CourierSystem.joinable: no second fee), or with one of its own, his fee a line of `told`. The regiment is
## untouched until it has the order.
static func send(repo: DataRepository, live: GameState, told: Array[Effect], code: String, order: CourierOrder,
		what: Variant) -> CourierArrivals.Sent:
	if CourierSystem.needs_none(live, code):
		var delivered := CourierArrivals.deliver_local(repo, live, code, order)
		told.append(Effect.Note.new("army", Msg.make("outcome.courier.king_direct", {"regiment": code, "what": what})))
		return delivered
	var before := live.next_courier_id
	var sent := CourierArrivals.Sent.new()
	sent.rider = CourierSystem.dispatch(repo, live, CourierKind.ORDINARY, code, order)
	sent.order_id = sent.rider.id
	var days := CourierSystem.days_left(repo, live, sent.rider)
	if live.next_courier_id == before:
		told.append(Effect.Note.new("army", Msg.make("outcome.courier.carries_too", {"regiment": code, "what": what, "n": days})))
		return sent
	move(live, told, "treasury", -float(CourierKind.fee_of(repo, CourierKind.ORDINARY)),
		Msg.make("outcome.courier.fee", {"regiment": code}))
	told.append(Effect.Note.new("army", Msg.make("outcome.courier.rides", {"regiment": code, "what": what, "n": days})))
	return sent


## Every character of the house `family`; none for "".
static func family_members(live: GameState, family: String) -> Array[Character]:
	var out: Array[Character] = []
	for id in live.characters:
		if family != "" and (live.characters[id] as Character).family_name == family:
			out.append(live.characters[id])
	return out
