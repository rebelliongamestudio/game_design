class_name CrownSendHomeOrder
extends CrownOrder
## CROWN_SEND_HOME: the crown's own regiments that stand idle at the field's pay march each to the crown's land, as a
## house's men do (IdleRegiments; docs/design/ECONOMY_SYSTEM.md §8). No params.


func refusal(_fee: float) -> Dictionary:
	return Msg.ok() if not IdleRegiments.of_crown(data, state).is_empty() else Msg.make("order.refused.none_idle")


func carry_out() -> void:
	var sent := IdleRegiments.of_crown(data, state)
	for code in sent:
		HouseLevies.walk_home(data, state, code, IdleRegiments.home_of(data, state, code), Msg.make("army.task.sent_to_quarters"))
	note("army", Msg.make("outcome.crown.sent_home", {"n": sent.size()}))
