class_name CampDrillOrder
extends CrownOrder
## ARMY_DRILL: one regiment drills alone in its camp (docs/design/GAME_RULES.md, "Camps"). It names no place and needs no
## courier. params: regiment.


func price() -> float:
	return float(price_of(data, state, __code()))


## Each regiment's drill rests for itself.
func _rest_key() -> String:
	return "%s:%s" % [request.action_code, params.get("regiment", "")]


func refusal(_fee: float) -> Dictionary:
	var code := __code()
	if not code in ArmyTraining.under_orders(data, state):
		return Msg.make("order.refused.not_yours", {"regiment": code}) if Units.row(data, code, state) != null \
			else Msg.make("order.refused.no_regiment", {"code": code})
	if HouseLevies.engaged(data, state, code):
		return Msg.make("order.refused.camp_in_battle", {"regiment": code})
	if not CampSystem.lives_in(state.force.regiments[code]):
		return Msg.make("order.refused.drill_no_camp", {"regiment": code})
	if state.force.regiments[code].training >= int(data.bal("drill_training_most")):
		return Msg.make("order.refused.drill_known", {"regiment": code})
	return Msg.ok()


func carry_out() -> void:
	var code := __code()
	effects.append(ArmyTraining.drill_one(data, state, code, Msg.make("outcome.camp.drill", {"regiment": code})))
	note("army", Msg.make("outcome.camp.drilled", {"regiment": code, "training": state.force.regiments[code].training}))


func __code() -> String:
	return str(params.get("regiment", ""))


## The gold the drill of `code` alone takes; 0 for one that is not there.
static func price_of(repo: DataRepository, live: GameState, code: String) -> int:
	return ArmyTraining.price_of(repo, live, code) if live.force.regiments.has(code) else 0
