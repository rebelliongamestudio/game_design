class_name BattleWarrantOrder
extends CrownOrder
## BATTLE_ORDER: a warrant to one side of a battle, a bounty, a retreat or a surrender (BattleOrders;
## docs/design/GAME_RULES.md, "Battles"), which rides to a regiment in it and is obeyed when it arrives. It names no
## target; params: request_id, battle_id, regiment, kind, and what the kind asks for (BattleOrder.Request).

const __SURRENDER := "surrender"


func answered_before() -> OrderOutcome:
	var order := BattleOrder.find(state, String(params.get("request_id", "")))
	if order == null:
		return null
	if request.target != "" or order.request.params != params:
		return OrderOutcome.refused(request.action_code, Msg.make("order.refused.request_id_reused_warrant"))
	return OrderOutcome.of_row(order.action_outcome)


## A king with an empty treasury can still give his men up.
func is_free() -> bool:
	return params.get("kind", "") == __SURRENDER


func refusal(_fee: float) -> Dictionary:
	if request.target != "":
		return Msg.make("order.refused.warrant_has_no_target")
	var code := String(params.get("regiment", ""))
	var reg := Units.row(data, code, state)
	if reg == null or not state.regiments.has(code) or Units.is_foe(state, code) \
			or ArmySystem.realm_of(data, code, state) != data.resolve_realm("player_realm"):
		return Msg.make("order.refused.army_not_yours")
	if not CourierSystem.carries_orders(reg):
		return Msg.make("order.refused.fleet_no_warrant")
	var quote := BattleOrders.preview(data, state, warrant_of(state, params))
	if not quote.is_ok():
		return quote.error
	# The clerks are paid only where neither a bounty nor a rider is.
	var gold := float(quote.reserved_gold + ActionValidators.fee_for(data, state, code))
	if gold == 0.0 and not is_free():
		gold = OrderCost.gold_of(data, request.action_code)
	if gold > 0.0 and Purses.available_gold(state) < gold:
		return Purses.too_dear(state, gold, Msg.make("order.refused.warrant_no_gold"))
	return Msg.ok()


func may_fail() -> bool:
	return true


func carry_out() -> void:
	var warrant := warrant_of(state, params)
	var issued := BattleOrders.issue(data, state, warrant)
	if not issued.is_ok():
		failed = issued.error
		return
	var sent := send(data, state, effects, String(params["regiment"]), CourierOrder.BattleWarrant.new(warrant.id),
		Msg.make("outcome.carry.warrant", {"kind": BattleOrderRule.word(data, String(params["kind"]))}))
	if sent.obeyed != null:
		effects.append_array(BattleOrder.find(state, warrant.id).result.effects)


func file(outcome: OrderOutcome) -> OrderOutcome:
	var kept := outcome.in_whole_numbers()
	BattleOrder.edit_of(state, String(params["request_id"])).action_outcome = kept.to_dict()
	return kept


## The warrant an order's `named` params ask for, whether it may be given or not.
static func warrant_of(live: GameState, named: Dictionary) -> BattleOrder.Request:
	var id := int(named.get("battle_id", -1))
	return BattleOrder.Request.new(String(named.get("request_id", "")), id,
		Battle.side_of(Battle.by_id(live, id), String(named.get("regiment", ""))), String(named.get("kind", "")),
		live.absolute_day(), named)
