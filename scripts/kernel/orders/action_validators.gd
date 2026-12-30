class_name ActionValidators
extends RefCounted
## The per-kind checks behind ActionSystem.validate and the order classes (CrownOrder): a
## regiment's orders and place, formations, and a courier's fee. Static and pure; each takes the repository first.

## What refuses any order to a regiment, whatever it asks of it: no such regiment, not the crown's, a militia
## that stays, and with `check_purse` a courier the chest cannot pay.
static func regiment_refusal(data: DataRepository, state: GameState, req: ActionRequest, check_purse := true) -> Dictionary:
	var code := String(req.params.get("regiment", ""))
	var reg := Units.row(data, code, state)
	if reg == null:
		return Msg.make("order.refused.no_regiment", {"code": code})
	if Units.is_foe(state, code) or reg.kingdom_code != data.resolve_realm("player_realm"):
		return Msg.make("order.refused.not_yours", {"regiment": code})
	# a town's militia never marches; a halt is no march
	if req.action_code != "ARMY_GARRISON" and Regiment.militia_town_of(state, code) != "":
		return Msg.make("order.refused.militia_stays")
	# The order rides by courier: his fee is paid from the
	# crown's chest ON TOP of the order's own always-charged cost (checked
	# apart against the same treasury, the two could still drive it negative;
	# this is MANOR_BUY's own pattern, gold_of summed with the extra spend), so an order the chest cannot
	# cover in full is refused, not sent into the red.
	var ride := OrderCost.gold_of(data, req.action_code) + float(fee_for(data, state, code))
	if check_purse and CourierSystem.carries_orders(reg) and Purses.available_gold(state) < ride:
		return Purses.too_dear(state, ride, Msg.make("order.refused.courier_fee", {"regiment": code}))
	return Msg.ok()


## Why `reg` cannot be sent to `at` (pack px): off the map, or ground it
## cannot stand on — land for a column, the sea for a fleet. Msg.ok() when
## it can; `off_map` and `into_sea` are the refusal keys to use,
## `into_sea` naming the regiment.
static func place_refusal(data: DataRepository, reg: Unit, at: Vector2, off_map: String, into_sea: String) -> Dictionary:
	var w := float(data.map_info.get("width", "0"))
	var h := float(data.map_info.get("height", "0"))
	if at.x < 0.0 or at.y < 0.0 or (w > 0.0 and at.x > w) or (h > 0.0 and at.y > h):
		return Msg.make(off_map)
	var naval := reg.is_naval
	# Columns retain the settlement shoreline tolerance; fleets need the
	# exact boundary so a port's nearby sea remains a legal destination.
	var on_land := MapEconomy.contains_land(data, at) if naval else MapEconomy.cell_at(data, at) >= 0
	if naval and on_land:
		return Msg.make("order.refused.fleet_inland", {"regiment": reg.regiment_code})
	if not naval and not on_land:
		return Msg.make(into_sea, {"regiment": reg.regiment_code})
	return Msg.ok()


static func validate_formation(data: DataRepository, req: ActionRequest, state: GameState) -> Dictionary:
	var code := String(req.params.get("regiment", ""))
	var reg := Units.row(data, code, state)
	if reg == null or not state.regiments.has(code) or Units.is_foe(state, code) \
			or reg.kingdom_code != data.resolve_realm("player_realm"):
		return Msg.make("order.refused.army_not_yours")
	var id := int(req.params.get("battle_id", -1))
	var battle := Battle.by_id(state, id)
	return BattleFormation.refusal(data, state, id, Battle.side_of(battle, code), String(req.params.get("formation", "")))


## The fee an order for `code` would pay its courier now: none when it would
## ride with one already waiting to set out (CourierSystem.joinable).
static func fee_for(data: DataRepository, state: GameState, code: String, local_ok := true) -> int:
	if local_ok and CourierSystem.needs_none(state, code):
		return 0
	if CourierSystem.joinable(state, CourierKind.ORDINARY, code) != null:
		return 0
	return CourierKind.fee_of(data, CourierKind.ORDINARY)
