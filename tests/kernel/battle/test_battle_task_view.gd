extends GutTest
## BattlePresentation._task_view / task_quote: the WAR ROOM task block's facts.
const SuiteData := preload("res://tests/suite_data.gd")
const WarrantGiven := preload("res://tests/fixtures/warrant_given.gd")

func _fixture() -> Dictionary:
	var repo := SuiteData.repo()
	var state := SuiteData.summoned(repo, SuiteData.campaign(repo, 944))
	var codes := state.force.regiments.keys()
	codes.sort()
	var enemy := String(state.force.foes.keys()[0])
	var at := MapCoords.pack_to_metres(repo, Units.position_of(repo, state, Units.row(repo, String(codes[0]), state)))
	Battle.take_off(state, Battle.ids(state))
	state.battle.add_battle(Battle.from_dict({"id": 944, "att": {"units": [codes[0], codes[1]]}, "def": {"units": [enemy]}, "rounds": 0,
		"town": "", "place_x_m": at.x, "place_y_m": at.y}))
	state.realm.treasury = 100
	return {"repo": repo, "state": state, "a": String(codes[0]), "b": String(codes[1]),
		"spare": String(codes[2]), "enemy": enemy}

func _send(f: Dictionary, quote: TaskView.Quote) -> OrderOutcome:
	return ActionSystem.new(f.repo).execute(quote.request, f.state)

func _words(f: Dictionary, message: Variant) -> String:
	return Words.text(NameAnswers._of(f.repo, f.state), message)

func test_view_is_empty_off_the_field_and_for_a_foe() -> void:
	var f := _fixture()
	assert_null(BattlePresentation._task_view(f.repo, f.state, f.spare))
	assert_null(BattlePresentation._task_view(f.repo, f.state, f.enemy))
	assert_null(BattlePresentation._task_quote(f.repo, f.state, f.spare, "defend").request)

func test_view_lists_tasks_and_opponents() -> void:
	var f := _fixture()
	var view := BattlePresentation._task_view(f.repo, f.state, f.a)
	assert_eq(view.battle_id, 944)
	assert_eq(view.tasks.size(), f.repo.battle_behaviors.size())
	assert_eq([view.tasks[0].id, _words(f, view.tasks[0].label)], ["charge", "Frontal charge"])
	assert_eq(view.targets.size(), 1)
	assert_eq(view.targets[0].id, f.enemy)
	assert_null(view.current)
	assert_eq(view.pending.size(), 0)

## A task given is shown as waiting until it is received.
func test_a_task_given_shows_as_pending_until_it_is_received() -> void:
	var f := _fixture()
	WarrantGiven.give(f.repo, f.state, BattlePresentation._task_quote(f.repo, f.state, f.a, "flank", f.enemy).request)
	var view := BattlePresentation._task_view(f.repo, f.state, f.a)
	assert_eq(view.pending.size(), 1)
	assert_eq([_words(f, view.pending[0].task), _words(f, view.pending[0].target), view.pending[0].status],
		["Flank attack", Units.label_of(f.repo, f.enemy, f.state), "pending"])
	var again := BattlePresentation._task_quote(f.repo, f.state, f.a, "defend").request
	assert_ne(again.params.request_id, f.state.battle.unit_tasks[f.a].orders.keys()[0], "a fresh request id")
	WarrantGiven.give(f.repo, f.state, again)
	for id: String in f.state.battle.unit_tasks[f.a].orders.keys():
		assert_eq(BattleTaskSystem.deliver_task(f.repo, f.state, id).status, "received")
	view = BattlePresentation._task_view(f.repo, f.state, f.a)
	assert_eq([_words(f, view.current.task), view.current.status], ["Steady defence", "received"])
	assert_eq(view.pending.size(), 0)

func test_a_quote_costs_its_filing_only_and_cancel_quotes_its_own_action() -> void:
	var f := _fixture()
	var quote := BattlePresentation._task_quote(f.repo, f.state, f.a, "defend")
	assert_eq([quote.filing_gold, quote.courier_gold, quote.local], [1, 0, true])
	assert_true(_send(f, quote).ok)
	assert_eq(Words.text(NameAnswers._of(f.repo, f.state), BattlePresentation._task_view(f.repo, f.state, f.a).current.task), "Steady defence")
	var cancel := BattlePresentation._task_quote(f.repo, f.state, f.a, "cancel")
	assert_eq(cancel.request.action_code, "BATTLE_TASK_CANCEL")
	assert_false(cancel.request.params.has("task"))
	assert_eq(cancel.reason, Msg.ok())
	assert_true(_send(f, cancel).ok)
	assert_null(BattlePresentation._task_view(f.repo, f.state, f.a).current)
	assert_eq(int(f.state.realm.treasury), 98)

func test_quote_reason_is_action_system_validate_for_every_formation() -> void:
	var f := _fixture()
	var actions := ActionSystem.new(f.repo)
	for shape: String in f.repo.battle_formations:
		var quote := BattlePresentation._task_quote(f.repo, f.state, f.a, "defend", "", shape)
		assert_eq(quote.request.params.formation, shape)
		assert_eq(quote.reason, actions.validate(ActionRequest.make("BATTLE_TASK", quote.request.params), f.state))
	f.state.realm.treasury = 0
	f.state.realm.lord_gold = 0.0
	assert_eq(BattlePresentation._task_quote(f.repo, f.state, f.a, "defend").reason["key"],
		"order.refused.no_gold")

func test_lapsed_task_shows_its_reason() -> void:
	var f := _fixture()
	var id: String = WarrantGiven.give(f.repo, f.state, BattlePresentation._task_quote(f.repo, f.state, f.a, "flank", f.enemy).request)
	f.state.battle.battles[0].talk.parley = ParleyTerms.from_dict({"agreed": {"ceasefire": {"policy": "protect"}}, "parties": Battle._members_of(f.state.battle.battles[0]).to_dict()})
	assert_eq(BattleTaskSystem.deliver_task(f.repo, f.state, id).status, "invalid")
	var view := BattlePresentation._task_view(f.repo, f.state, f.a)
	assert_eq(view.refused.status, "invalid")
	assert_eq(_words(f, view.refused.reason), _words(f, Msg.make("order.refused.unit_task_forbidden")), "a ceasefire forbids the task at delivery")
