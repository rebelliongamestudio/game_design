class_name ConfideOrder
extends CrownOrder
## CHARACTER_CONFIDE: the king takes a person into his confidence, who thinks the better of him. Its target is
## the person; no params.


func carry_out() -> void:
	Character.edit_of(state, request.target).change_opinion(int(data.bal("confide_opinion")),
		Msg.make("opinion.reason.confided"), state.tick)
