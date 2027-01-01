class_name ReliefOrder
extends CrownOrder
## ROYAL_RELIEF: `relief_gold` of the treasury to the poor of the realm, who are the more content by
## `relief_contentment` (data/economy/balance.csv). It is an answer to the hungry crowd too (ChapterArcs). No params.


func refusal(fee: float) -> Dictionary:
	return _short_of(fee + data.bal("relief_gold"))


func carry_out() -> void:
	var thanked := Msg.make("outcome.relief.thanked")
	pay("treasury", -data.bal("relief_gold"), Msg.make("outcome.relief.paid"))
	pay("peasant_contentment", data.bal("relief_contentment"), thanked)
	ChapterArcs.ordered(data, state, request.action_code, thanked)
