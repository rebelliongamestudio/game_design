class_name ArmyStanceOrder
extends CrownOrder
## ARMY_STANCE: how a regiment meets an enemy (data/battle/battle_stances.csv), and for a post of a front the way it
## faces. params: regiment, stance; facing, in whole degrees; on_arrival, that it takes it up where its march ends.


func refusal(_fee: float) -> Dictionary:
	var code := String(params.get("regiment", ""))
	var reg := Units.row(data, code, state)
	if reg == null:
		return Msg.make("order.refused.no_regiment", {"code": code})
	if Units.is_foe(state, code) or reg.kingdom_code != data.resolve_realm("player_realm"):
		return Msg.make("order.refused.not_yours", {"regiment": code})
	if not CourierSystem.carries_orders(reg):
		return Msg.make("order.refused.fleet_no_stance", {"regiment": code})
	var stance := String(params.get("stance", ""))
	if not data.battle_stances.has(stance):
		return Msg.make("order.refused.no_stance", {"stance": stance})
	if params.has("facing") and (int(params["facing"]) < 0 or int(params["facing"]) > 359):
		return Msg.make("order.refused.bad_facing", {"facing": str(params["facing"])})
	var ride := OrderCost.gold_of(data, request.action_code) + float(ActionValidators.fee_for(data, state, code))
	if Purses.available_gold(state) < ride:
		return Purses.too_dear(state, ride, Msg.make("order.refused.courier_fee", {"regiment": code}))
	return Msg.ok()


func carry_out() -> void:
	var stance := String(params["stance"])
	var order := CourierOrder.Stance.new(stance, int(params.get("facing", -1)), bool(params.get("on_arrival", false)))
	var what := Msg.make("outcome.carry.stance", {"stance_label": BattleSystem.stance_label(data, stance)})
	if params.has("facing"):   # a front's post
		what = Msg.make("outcome.carry.hold_on_arrival" if order.on_arrival else "outcome.carry.hold",
			{"facing": MapCoords.compass_words(order.facing)})
	send(data, state, effects, String(params["regiment"]), order, what)
