class_name ArmyDrillOrder
extends CrownOrder
## LEVY_RAISE: every regiment under the king's orders drills (ArmyTraining; docs/design/GAME_RULES.md, "Drill"), and the
## people resent it by `drill_unrest`. No params.


func price() -> float:
	return float(ArmyTraining.price(data, state))


func refusal(_fee: float) -> Dictionary:
	return Msg.make("order.refused.nobody_to_drill") if ArmyTraining.pupils(data, state).is_empty() else Msg.ok()


func carry_out() -> void:
	effects.append(ArmyTraining.drill(data, state, Msg.make("outcome.levy.drilled")))
	pay("unrest", data.bal("drill_unrest"), Msg.make("outcome.levy.resented"))
