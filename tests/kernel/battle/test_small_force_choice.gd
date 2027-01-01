extends GutTest
## The choice of a small force of the crown's (SmallForce) as the player meets it: the day that stops for
## it, what may be answered, a save in the middle of it, what the letters and the report tell, and the
## orders it closes.
const Rows := preload("res://tests/view_rows.gd")
const SuiteData := preload("res://tests/suite_data.gd")
const Drawn := preload("res://tests/fixtures/battle_drawn_up.gd")
const Scenario := preload("res://tests/fixtures/battle_scenario.gd")
const Play := preload("res://tests/invasion_play.gd")


## A field battle in a running day: `ours` foot of the crown's against `theirs` of the enemy's.
func _field(ours: int, theirs: int) -> Dictionary:
	var repo := SuiteData.with_standoff(SuiteData.loaded())
	var state := Scenario.contact(repo, 10)
	var foe := String(state.force.foes.keys()[0])
	var own := String(Play.land_regiments(repo, 400)[0])
	Drawn.set_arm(repo, state, own, "infantry", ours)
	Drawn.set_arm(repo, state, foe, "infantry", theirs)
	return {"repo": repo, "state": state, "engine": TickEngine.new(repo), "own": own, "foe": foe}


## Plays on, with "continue" at an encounter and the last answer to a parley, until the day stops for the
## tactics; its question, null when none comes within ten days.
func _asked(f: Dictionary) -> KingQuestion:
	for i: int in 30:
		var out: TickEngine.Day = f.engine.resolve_day(f.state)
		if out.status != "blocked":
			continue
		if out.decision.kind == BattleTacticChoice.KIND:
			return out.decision
		__answer(f, out.decision, "continue" if out.decision.kind == "encounter" else out.decision.choices[-1])
	return null


func __answer(f: Dictionary, decision: KingQuestion, choice: String) -> DecisionReply:
	return f.engine.resolve_decision(f.state, decision.token, choice)


func _view(f: Dictionary, decision: KingQuestion) -> DecisionView.Tactics:
	return BattlePresentation._decision(f.repo, f.state, decision) as DecisionView.Tactics


func _open(options: Array[DecisionView.TacticOption]) -> Array:
	return options.filter(func(row: DecisionView.TacticOption) -> bool: return Msg.is_ok(row.reason)).map(
		func(row: DecisionView.TacticOption) -> String: return row.tactic)


func _letters_said(f: Dictionary) -> Array:
	var out := []
	for letter: Missive in f.state.post.missives:
		if letter.kind == "battle":
			for fact in letter.facts:
				out.append(fact.key)
	return out


func test_the_day_stops_and_shows_the_four_with_the_eight_closed() -> void:
	var f := _field(150, 200)
	var view := _view(f, _asked(f))
	assert_true(view.small)
	assert_eq(view.force.map(func(row: DecisionView.TacticOption) -> String: return row.tactic), SmallForce._CHOICES)
	assert_eq(_open(view.force), [SmallForce._HARRY, SmallForce.NIGHT_RAID])
	assert_true(Msg.is_ok(view.force[0].chance), "men who harry draw no lot")
	assert_string_starts_with(Msg.key_of(view.force[1].chance), "battle.small_force.chance.")
	assert_true(view.force_pick in _open(view.force))
	assert_eq(_open(view.units[0].options), [], "none of the eight")
	assert_eq(Msg.key_of(view.units[0].options[0].reason), "battle.tactic.refused.force_small")


func test_an_army_sees_the_four_closed() -> void:
	var f := _field(200, 900)
	var view := _view(f, _asked(f))
	assert_false(view.small)
	assert_eq(view.force_pick, "")
	assert_eq(_open(view.force), [])
	assert_eq(Msg.key_of(view.force[0].reason), "battle.tactic.refused.force_large")
	assert_false(_open(view.units[0].options).is_empty())


func test_a_choice_it_may_not_take_is_refused_and_the_question_stands() -> void:
	var f := _field(150, 400)
	var decision := _asked(f)
	for wrong: String in [SmallForce._HARRY, "%s=advance" % f.own, "nothing"]:
		var refused := __answer(f, decision, wrong)
		assert_eq(refused.status, "invalid", wrong)
		assert_false(Msg.is_blank(refused.error))
	assert_eq(Rows.of(Play.ask_again(_asked.bind(f))), Rows.of(decision), "and it is asked again")


func test_a_save_in_the_middle_of_the_choice_asks_the_same_and_ends_the_same() -> void:
	var f := _field(150, 400)
	var decision := _asked(f)
	var g := f.duplicate()
	g.state = Drawn.roundtrip(f.state)
	g.engine = TickEngine.new(f.repo)
	assert_eq(g.state.to_dict(), f.state.to_dict())
	assert_eq(Rows.of(Play.ask_again(_asked.bind(g))), Rows.of(decision))
	assert_eq(_open(_view(g, decision).force), SmallForce._DESPERATE)
	for one: Dictionary in [f, g]:
		assert_eq(__answer(one, decision, SmallForce._BREAK_OUT).status, "accepted")
		one.engine.resolve_day(one.state)
	assert_eq(g.state.to_dict(), f.state.to_dict())


func test_a_break_out_ends_the_battle_and_is_told_that_day() -> void:
	for sure: int in [1000, 0]:
		var f := _field(150, 400)
		var decision := _asked(f)
		f.repo.balance["break_out_least_permille"] = sure
		f.repo.balance["break_out_most_permille"] = sure
		assert_eq(__answer(f, decision, SmallForce._BREAK_OUT).status, "accepted")
		var id: int = decision.battle_id
		assert_null(Battle.by_id(f.state, id))
		f.battle_day = f.state.absolute_day()
		var out: TickEngine.Day = f.engine.resolve_day(f.state)
		assert_ne(out.status, "error", str(out.error))
		assert_eq(ArmySystem.living_count(f.repo, f.state, f.own) > 0, sure > 0)
		var said := _letters_said(f)
		assert_has(said, "end@%d" % id)
		var way := "break_out_won" if sure > 0 else "break_out_failed"
		assert_true(said.any(func(key: String) -> bool: return key.begins_with("force@%d." % id) and key.ends_with("." + way)), str(said))
		var ended: Array = f.state.post.missives.filter(func(m: Missive) -> bool: return m.battle != null and m.battle.battle_id == id and m.battle.details != null)
		assert_eq(ended.size(), 1, "its result opens from the letter of that day")
		assert_eq(ended[0].battle.details.outcome.why, "broke_out" if sure > 0 else "wiped_out")
		assert_eq(ended[0].day, f.battle_day)
		var stakes := BattleStakes.of_record(BattleRecord.find(f.state, id))
		assert_eq(stakes[-1].kind, way)


func test_as_picked_is_the_commanders_own_choice() -> void:
	var f := _field(150, 200)
	var decision := _asked(f)
	var pick := _view(f, decision).force_pick
	assert_eq(__answer(f, decision, BattleTacticChoice.AS_PICKED).status, "accepted")
	assert_eq(BattleTacticUse.of(Battle.by_id(f.state, decision.battle_id), f.own), pick)


## Guns alone have no tactic of their own, and are asked all the same.
## "Leave the rest to the commander" goes with any of the four and with his own pick; a break-out ends the
## battle in the answer, and its result waits as a letter all the same.
func test_the_rest_may_be_left_to_the_commander() -> void:
	for row: Array in [[200, SmallForce._HARRY], [200, BattleTacticChoice.AS_PICKED], [400, SmallForce._LAST_STAND], [400, SmallForce._BREAK_OUT]]:
		for left: bool in [false, true]:
			var f := _field(150, row[0])
			var decision := _asked(f)
			var id: int = decision.battle_id
			Battle.edit_of(f.state, id).conduct.quiet = false
			var reply := __answer(f, decision, (BattleTacticChoice.LEAVE if left else "") + String(row[1]))
			assert_eq(reply.status, "accepted", str(row))
			if row[1] == SmallForce._BREAK_OUT:
				assert_null(Battle.by_id(f.state, id))
				assert_eq(BattleRecord.find(f.state, id).quiet, left, "its result opens unless it was left to him")
			else:
				assert_eq(Battle.by_id(f.state, id).conduct.left_to_commander, left)
	var g := _field(150, 200)
	var asked := _asked(g)
	assert_eq(__answer(g, asked, BattleTacticChoice.LEAVE + SmallForce._BREAK_OUT).status, "invalid")
	assert_false(Battle.by_id(g.state, asked.battle_id).conduct.left_to_commander, "a refused answer leaves nothing")


func test_a_force_of_guns_alone_is_asked() -> void:
	var f := Drawn.field(SuiteData.with_standoff(SuiteData.repo()), 9471, ["artillery"], ["infantry"], 60)
	for day: int in 4:
		if BattleTacticChoice._due(f.repo, f.state, f.battle):
			break
		Drawn.next_day(f)
	var asked := BattleTacticChoice.offer(f.repo, f.state, Drawn.ID)
	assert_eq(asked.status, Progress.BLOCKED)
	assert_eq(BattleTacticChoice.choose(f.repo, f.state, asked.decision.token, SmallForce._HARRY).status, "accepted")
	assert_eq(BattleTacticUse.of(f.battle, f.att[0]), SmallForce._HARRY)


func test_who_joins_later_fights_by_his_own_commanders_pick() -> void:
	var f := Drawn.field(SuiteData.with_standoff(SuiteData.repo()), 9471, ["infantry", "infantry"], ["infantry"], 90)
	for day: int in 4:
		if BattleTacticChoice._due(f.repo, f.state, f.battle):
			break
		Drawn.next_day(f)
	var late: String = f.att[1]
	f.battle.att.units.erase(late)
	var asked := BattleTacticChoice.offer(f.repo, f.state, Drawn.ID)
	assert_eq(BattleTacticChoice.choose(f.repo, f.state, asked.decision.token, SmallForce._HARRY).status, "accepted")
	f.battle.att.units.append(late)
	assert_eq(BattleTacticChoice.offer(f.repo, f.state, Drawn.ID).status, Progress.NONE, "never asked again")
	assert_eq(BattleTacticUse.of(f.battle, f.att[0]), SmallForce._HARRY)
	assert_eq(f.repo.battle_tactics[BattleTacticUse.of(f.battle, late)].arm, BattleTactics._FOOT)


func test_foot_that_joins_guns_which_have_chosen_is_not_asked() -> void:
	var f := Drawn.field(SuiteData.with_standoff(SuiteData.repo()), 9471, ["artillery"], ["infantry"], 60)
	for day: int in 4:
		if BattleTacticChoice._due(f.repo, f.state, f.battle):
			break
		Drawn.next_day(f)
	var asked := BattleTacticChoice.offer(f.repo, f.state, Drawn.ID)
	assert_eq(BattleTacticChoice.choose(f.repo, f.state, asked.decision.token, SmallForce._HARRY).status, "accepted")
	var late: String = f.state.force.regiments.keys().filter(func(code: String) -> bool:
		return code != f.att[0] and BattleTacticUse.arm_of(f.repo, f.state, code) == BattleTactics._FOOT)[0]
	f.battle.att.units.append(late)
	assert_eq(BattleTacticChoice.offer(f.repo, f.state, Drawn.ID).status, Progress.NONE, "never asked again")
	assert_eq(f.repo.battle_tactics[BattleTacticUse.of(f.battle, late)].arm, BattleTactics._FOOT)


func test_no_order_takes_out_a_force_that_must_choose_or_has_sworn() -> void:
	var f := _field(150, 400)
	var decision := _asked(f)
	var id: int = decision.battle_id
	var side := Battle.side_of(Battle.by_id(f.state, id), f.own)
	assert_eq(_refusal(f, id, side, "retreat"), "battle.tactic.refused.no_retreat")
	assert_ne(_refusal(f, id, side, "surrender"), "battle.tactic.refused.sworn")
	assert_eq(__answer(f, decision, SmallForce._LAST_STAND).status, "accepted")
	assert_eq(_refusal(f, id, side, "retreat"), "battle.tactic.refused.sworn")
	assert_eq(_refusal(f, id, side, "surrender"), "battle.tactic.refused.sworn")


func _refusal(f: Dictionary, id: int, side: String, kind: String) -> String:
	var request := BattleOrder.Request.new("test:" + kind, id, side, kind, f.state.absolute_day(), {"regiment": f.own})
	return Msg.key_of(BattleOrders._refusal(f.repo, f.state, request))


func test_men_who_harry_leave_the_enemys_stores_alone() -> void:
	var f := Drawn.field(SuiteData.with_standoff(SuiteData.repo()), 9471, ["infantry"], ["infantry"], 150)
	f.battle.conduct.tactics = {f.att[0]: SmallForce._HARRY}
	var at := Units.at_m(f.repo, f.state, f.att[0])
	StateRecord.load_table({"left": {"unit": f.def[0], "side": "def", "x_m": at.x, "y_m": at.y, "amount": 50}}, f.battle.flight.abandoned_supplies)
	assert_eq(BattleEvents._food_source(f.repo, f.state, f.battle, "att", f.att[0]), "")
	f.battle.conduct.tactics = {f.att[0]: "advance"}
	assert_eq(BattleEvents._food_source(f.repo, f.state, f.battle, "att", f.att[0]), "left")
