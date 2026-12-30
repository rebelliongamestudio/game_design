class_name WhispersOrder
extends CrownOrder
## SPY_MISSION: the Spymaster's people answer the rumours in the taverns, and the crown's legitimacy rises by
## `spy_legitimacy_gain`. Its price is its row's (`spy_cost`). No params that it reads.


func carry_out() -> void:
	pay("legitimacy", data.bal("spy_legitimacy_gain"), Msg.make("outcome.spy.rumours_answered"))
