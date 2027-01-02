class_name LearnOrder
extends CrownOrder
## REALM_LEARN: the realm begins to learn one thing of a tier it stands on, and leans away from its other score
## (Learnings; docs/design/GAME_RULES.md, "Development axes"). params: learning.


func refusal(fee: float) -> Dictionary:
	var code := str(params.get("learning", ""))
	var shut := Learnings.refusal(data, state, code)
	return shut if not Msg.is_ok(shut) else _short_of(fee + data.learnings[code].gold)


func carry_out() -> void:
	var thing := data.learnings[str(params["learning"])]
	pay("treasury", -float(thing.gold), Msg.make("outcome.learning.paid", {"thing": thing.named()}))
	var leaned := Learnings.begin(data, state, thing.code)
	note("realm", Msg.make("outcome.learning.begun", {"thing": thing.named(), "days": thing.days}))
	if leaned != null:
		effects.append(Change.OfMetric.new(thing.other_axis(), leaned.delta, leaned.reason))
