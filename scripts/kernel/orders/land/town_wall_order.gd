class_name TownWallOrder
extends CrownOrder
## TOWN_WALL: the treasury begins a wall round an open town of the realm (TownWalls; GAME_RULES.md, "Sieges and raids").
## params: town.


func refusal(fee: float) -> Dictionary:
	var why := TownWalls.refusal(data, state, String(params.get("town", "")), Siege.towns(state))
	if not Msg.is_ok(why):
		return why
	# The refusal names the wall's own price, not what the order takes with it.
	var price := TownWalls.price(data, state)
	if Purses.available_gold(state) < price + fee:
		var named: Variant = data.actions[request.action_code].named()
		return Purses.too_dear(state, price + fee, Msg.make("order.refused.no_gold", {"action": named, "gold": price}))
	return Msg.ok()


func carry_out() -> void:
	var town := String(params["town"])
	pay("treasury", -float(TownWalls.price(data, state)), Msg.make("outcome.wall.paid", {"town": town}))
	TownWalls.begin(data, state, town)
	note("town", Msg.make("outcome.wall.begun", {"town": town, "days": state.land.town(town).wall.days}))
