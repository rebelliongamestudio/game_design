extends "res://tests/ui/battle_window_test.gd"
## DEV MODE runs the reign on over a question that is open, and answers it for the king.


## Its window goes with it: nothing in it can be answered any more, and the main story opens nothing while a
## window stands, its clock held.
func test_a_question_dev_mode_has_answered_does_not_stand() -> void:
	var root := await _to_parley(1)
	assert_true(_parley(root).visible, "the parley asks")
	var asked: Dictionary = session.kernel.query(&"pending_decision")
	# what the panel's order does, for one question and not a whole month
	var reply: DecisionReply = session.run(&"resolve_battle_decision",
		[asked["token"], DevOrders.unattended_choice(session.kernel.data, session.kernel.state, asked)])
	assert_true(reply.is_ok())
	assert_true(session.kernel.query(&"pending_decision").is_empty(), "nothing waits")
	root.dev_tools().ran_on.emit()
	assert_false(_parley(root).visible, "nor does its window stand")
	assert_false(root.is_under_window(), "nor any other")


## A question that waits when the run ends stands in its own window.
func test_a_question_that_still_waits_stands_after_the_run() -> void:
	var root := await _to_parley(1)
	root.dev_tools().ran_on.emit()
	assert_true(_parley(root).visible)
	assert_true(session.clock.is_holding("battle_decision"))
