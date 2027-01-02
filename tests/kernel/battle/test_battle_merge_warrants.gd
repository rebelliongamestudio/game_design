extends GutTest
## A merge carries pending side warrants onto the survivor's sides and the
## presentation reads stored battle ids through Battle.canonical.
const SuiteData := preload("res://tests/suite_data.gd")
const Personnel := preload("res://tests/kernel/personnel_helpers.gd")

## Battle 1: crown p1 (att) vs foe f1 (def). Battle 2: foe f2 attacks crown p2 when
## `flip`, else crown p2 attacks f2. f2 stands 3000 m from p1: their blocks touch (3100 m).
func _fixture(flip: bool) -> Dictionary:
	var repo := SuiteData.open_country(SuiteData.repo())
	var state := SuiteData.summoned(repo, SuiteData.campaign(repo, 9448))
	SuiteData.no_seats(state)  # Four mobile columns in the field.
	var mine := state.force.regiments.keys()
	mine.sort()
	var foes := state.force.foes.keys()
	foes.sort()
	var p1 := String(mine[0])
	var p2 := String(mine[1])
	var f1 := String(foes[0])
	var f2 := String(foes[1])
	var at := {p1: Vector2i(0, 0), f1: Vector2i(0, 3100), p2: Vector2i(6100, 0), f2: Vector2i(3000, 0)}
	for code: String in at:
		var e := Regiment.edit_of(state, code)
		e.x_m = at[code].x
		e.y_m = at[code].y
		Personnel.replace(repo, state, code, 40)
	var b1 := Battle.from_dict({"id": 1, "att": {"units": [p1]}, "def": {"units": [f1]}, "rounds": 1, "start_day": 5, "town": "",
		"place_x_m": 0, "place_y_m": 0, "parley": {"battle_id": 1, "agreed": {}, "parties": {"att": [p1], "def": [f1]}}})
	var b2 := Battle.from_dict({"id": 2, "att": {"units": [f2] if flip else [p2]}, "def": {"units": [p2] if flip else [f2]}, "rounds": 3, "start_day": 3,
		"town": "", "place_x_m": 80, "place_y_m": 0, "parley": {"battle_id": 2, "agreed": {}, "parties": {"att": [f2], "def": [p2]}}})
	Battle.take_off(state, Battle.ids(state))
	state.battle.add_battle(b1)
	state.battle.add_battle(b2)
	state.tick = 1
	state.day = 7
	state.realm.treasury = 100
	for b: Battle in state.battle.battles:
		BattleFormation._ensure(b)
		BattleReport._enroll(state, b, String(b.att.units[0]), "att")
		BattleReport._enroll(state, b, String(b.def.units[0]), "def")
		BattleDeployment._choose_ground(repo, state, b)
	return {"repo": repo, "state": state, "p1": p1, "p2": p2, "f1": f1, "f2": f2}

func _warrant(f: Dictionary, side: String) -> void:
	var order := BattleOrder.Request.new("w2", 2, side, "hold", f.state.absolute_day(), {"regiment": f.p2})
	assert_true(BattleOrders.issue(f.repo, f.state, order).is_ok())

func test_opposite_orientation_remaps_the_side_and_delivers() -> void:
	var f := _fixture(true)
	_warrant(f, "def")
	BattleMerge._day(f.repo, f.state)
	var rec: BattleOrder = BattleOrder.find(f.state, "w2")
	assert_eq(rec.request.side, "att")
	assert_eq(rec.merge_remap.from_side, "def")
	assert_eq(rec.merge_remap.to_side, "att")
	assert_eq(rec.merge_remap.from_battle, 2)
	assert_false(Msg.is_blank(rec.merge_remap.reason))
	assert_eq(rec.targets, [f.p2])
	assert_eq(BattleOrders.deliver(f.repo, f.state, "w2").status, "delivered")
	assert_eq(f.state.battle.battles[0].att.order.order_id, "w2")
	assert_null(f.state.battle.battles[0].def.order)

func test_same_orientation_changes_nothing() -> void:
	var f := _fixture(false)
	_warrant(f, "att")
	BattleMerge._day(f.repo, f.state)
	var rec: BattleOrder = BattleOrder.find(f.state, "w2")
	assert_eq(rec.request.side, "att")
	assert_null(rec.merge_remap)
	assert_eq(BattleOrders.deliver(f.repo, f.state, "w2").status, "delivered")

func test_retry_of_a_remapped_warrant_is_still_the_same_warrant() -> void:
	var f := _fixture(true)
	_warrant(f, "def")
	BattleMerge._day(f.repo, f.state)
	var again := BattleOrder.Request.new("w2", 2, "def", "hold", f.state.absolute_day(), {"regiment": f.p2})
	assert_true(BattleOrders.issue(f.repo, f.state, again).is_ok())

func test_presentation_reads_stored_ids_canonically() -> void:
	var f := _fixture(true)
	_warrant(f, "def")
	var quote := BattlePresentation._task_quote(f.repo, f.state, f.p2, "defend")
	assert_eq(quote.reason, Msg.ok())
	assert_true(ActionSystem.new(f.repo).execute(quote.request, f.state).ok)
	assert_eq(Words.text(NameAnswers._of(f.repo, f.state), BattlePresentation._task_view(f.repo, f.state, f.p2).current.task), "Steady defence")
	BattleMerge._day(f.repo, f.state)
	assert_eq(f.state.battle.battles.size(), 1)
	var rows := BattlePresentation._warrants(f.state, 1)
	assert_eq(rows.size(), 1)
	assert_eq(rows[0].request.id, "w2")
	var view := BattlePresentation._task_view(f.repo, f.state, f.p2)
	assert_eq(int(view.battle_id), 1)
	assert_eq(Words.text(NameAnswers._of(f.repo, f.state), view.current.task), "Steady defence")
