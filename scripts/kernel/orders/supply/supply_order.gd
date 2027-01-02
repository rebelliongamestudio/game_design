@abstract
class_name SupplyOrder
extends CrownOrder
## What the king's orders about one regiment's supply have in common: whose regiment it is, that the treasury can pay
## the courier, and how the order reaches the regiment and the town.


## Msg.ok(), or that there is no such land regiment of the crown's, or no gold for its rider. `by_the_king`: whether the
## king himself can give it to a regiment he is with, for no fee.
func _rider_refusal(by_the_king: bool) -> Dictionary:
	var code := String(params.get("regiment", ""))
	var reg := Units.row(data, code, state)
	if reg == null:
		return Msg.make("order.refused.no_regiment", {"code": code})
	if Units.is_foe(state, code) or reg.kingdom_code != data.resolve_realm("player_realm"):
		return Msg.make("order.refused.not_yours", {"regiment": code})
	if reg.is_naval:
		return Msg.make("order.refused.fleet_no_supply", {"regiment": code})
	var ride := OrderCost.gold_of(data, request.action_code) + float(CourierSystem.fee_for(data, state, code, by_the_king))
	if Purses.available_gold(state) < ride:
		return Purses.too_dear(state, ride, Msg.make("order.refused.courier_fee", {"regiment": code}))
	return Msg.ok()


## Sends the order for `code` and its `town`: with the column's own courier when one waits to set out for it
## (CourierSystem.joinable) or `with_column` asks for one, so that the wagons leave the town when he reaches the
## regiment; else to the town, with a courier of its own. `to_column` and `to_town` are what he carries, in words.
static func _ride(repo: DataRepository, live: GameState, told: Array[Effect], code: String, order: CourierOrder.Supply, town: String,
		with_column: bool, to_column: Variant, to_town: Variant) -> CourierArrivals.Sent:
	if with_column or CourierSystem.joinable(live, CourierKind.ORDINARY, code, order) != null:
		return _send(repo, live, told, code, order, to_column)
	order.to_town = town
	var sent := CourierArrivals.Sent.new()
	sent.rider = CourierSystem.dispatch_to(repo, live, CourierKind.ORDINARY, code, order, repo.burgs[town].at)
	sent.order_id = sent.rider.id
	_move(live, told, "treasury", -float(CourierKind.fee_of(repo, CourierKind.ORDINARY)),
		Msg.make("outcome.courier.fee_to", {"what": to_town}))
	told.append(Effect.Note.new("army", Msg.make("outcome.courier.rides_to",
		{"what": to_town, "n": CourierSystem.days_left(repo, live, sent.rider)})))
	return sent


## The town that is to feed `code` from now on, at a load of `rate`: its warrant sent, and the line that waits for it.
static func _feed(repo: DataRepository, live: GameState, told: Array[Effect], code: String, town: String, rate: int,
		with_column: bool) -> void:
	var sent := _ride(repo, live, told, code, CourierOrder.Supply.new("SUPPLY_POINT_SET", town, rate), town, with_column,
		Msg.make("outcome.carry.supply_warrant", {"town": town}), Msg.make("outcome.carry.to_town_warrant", {"town": town}))
	if sent.obeyed == null:
		SupplyLines.order_set(live, code, town, rate, sent.order_id)
	elif sent.obeyed.type == Delivery.DELIVERED and sent.obeyed.supply is RegimentNews.Lasts:
		told.append(Effect.Note.new("army", Msg.make("outcome.supply.wagons_leave",
			{"regiment": code, "town": town, "days": (sent.obeyed.supply as RegimentNews.Lasts).days})))
