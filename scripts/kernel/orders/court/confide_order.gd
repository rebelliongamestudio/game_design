class_name ConfideOrder
extends CrownOrder
## CHARACTER_CONFIDE: the king takes a person into his confidence, who thinks the better of him. Its target is
## the person; no params.


func carry_out() -> void:
	(state.characters[request.target] as Character).change_opinion(int(data.bal("confide_opinion")),
		Msg.make("opinion.reason.confided"), state.tick)
