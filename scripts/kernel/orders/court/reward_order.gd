class_name RewardOrder
extends CrownOrder
## CHARACTER_REWARD: a gift to a person, who thinks the better of the king, a vain one most of all. The gold is
## the order's own (ActionRule.gold_cost). Its target is the person; params: mode, `gold` alone.


func refusal(_fee: float) -> Dictionary:
	return Msg.ok() if params.get("mode", "gold") in ["gold"] else Msg.make("order.refused.bad_reward_mode")


func carry_out() -> void:
	var person: Character = state.characters[request.target]
	var gain := int(data.bal("reward_opinion"))
	if "vain" in person.traits:
		gain += int(data.bal("reward_opinion_vain_bonus"))
	person.change_opinion(gain, Msg.make("opinion.reason.rewarded"), state.tick)
