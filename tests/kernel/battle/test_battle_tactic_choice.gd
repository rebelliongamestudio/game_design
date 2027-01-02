extends GutTest
## Tactics in a battle: the king chooses once, in the stand-off, and each choice counts in the fights
## that follow; nobody is told what the foe chose; nothing changes a tactic afterwards.
const SuiteData := preload("res://tests/suite_data.gd")
const Rows := preload("res://tests/view_rows.gd")
const Drawn := preload("res://tests/fixtures/battle_drawn_up.gd")
const Personnel := preload("res://tests/kernel/personnel_helpers.gd")

const SEED := 9471


## The first day both lines stand, before they close; the king is far from the field.
func _field(att: Array, def: Array) -> Dictionary:
	var f := Drawn.field(SuiteData.with_standoff(SuiteData.repo()), SEED, att, def, 200)   # no small force (SmallForce)
	for day: int in 4:
		if BattleTacticChoice._due(f.repo, f.state, f.battle):
			break
		Drawn.next_day(f)
	var men: Array = f.state.people.characters.keys()
	men.sort()
	f.battle.att.commander = men[0]
	return f


func _offer(f: Dictionary) -> Progress:
	return BattleTacticChoice.offer(f.repo, f.state, Drawn.ID)


func _choose(f: Dictionary, choice: String) -> DecisionReply:
	return BattleTacticChoice.choose(f.repo, f.state, _offer(f).decision.token, choice)


## The lines closed, with these tactics: code -> tactic.
func _joined(att: Array, def: Array, tactics: Array) -> Dictionary:
	var f := _field(att, def)
	f.battle.conduct.tactics = {}
	for i: int in tactics.size():
		f.battle.conduct.tactics[(f.att + f.def)[i]] = tactics[i]
	for day: int in 3:
		if f.battle.ground.joined_day >= 0:
			return f
		Drawn.next_day(f)
	return f


func test_the_king_chooses_once_and_his_choice_stands() -> void:
	var f := _field(["infantry", "cavalry"], ["infantry"])
	var offer := _offer(f)
	assert_eq(offer.status, "blocked", "the day stops for him")
	assert_eq(Rows.of(_offer(f).decision), Rows.of(offer.decision), "asked again, the same question")
	assert_eq(_choose(f, "%s=turtle,%s=charge" % [f.att[0], f.att[1]]).status, "accepted")
	assert_eq(BattleTacticUse.of(f.battle, f.att[0]), "turtle")
	assert_eq(BattleTacticUse.of(f.battle, f.att[1]), "charge")
	assert_ne(BattleTacticUse.of(f.battle, f.def[0]), "", "the foe's commander has chosen too")
	var chosen: Dictionary = f.battle.conduct.tactics.duplicate()
	for day: int in 3:
		assert_eq(_offer(f).status, "none", "never asked again")
		Drawn.next_day(f)
	assert_eq(f.battle.conduct.tactics, chosen)


func test_a_refused_choice_says_why_and_changes_nothing() -> void:
	var f := _field(["infantry", "cavalry"], ["infantry", "infantry", "infantry"])
	for wrong: String in ["%s=charge" % f.att[0], "%s=turtle" % f.def[0]]:
		var out := _choose(f, wrong)
		assert_eq(out.status, "invalid", wrong)
		assert_false(Msg.is_blank(out.error))
	assert_false(f.battle.conduct.tactics.has(f.att[0]))
	assert_eq(_choose(f, BattleTacticChoice.AS_PICKED).status, "accepted", "and he may still choose")


## What the player leaves as it is stands as the commanders picked it.
func test_a_choice_left_as_picked_is_the_commanders() -> void:
	var f := _field(["infantry", "archers", "artillery"], ["cavalry"])
	assert_eq(_choose(f, BattleTacticChoice.AS_PICKED).status, "accepted")
	for code: String in [f.att[0], f.att[1], f.def[0]]:
		assert_eq(f.repo.battle_tactics[BattleTacticUse.of(f.battle, code)].arm, BattleTacticUse.arm_of(f.repo, f.state, code))
	assert_false(f.battle.conduct.tactics.has(f.att[2]), "guns have none")


## The tactics he set stand, and the rest is the commander's; the result of such a battle stays a letter.
func test_the_rest_of_the_battle_may_be_left_to_the_commander() -> void:
	for said: String in ["%s=turtle", BattleTacticChoice.AS_PICKED]:
		for left: bool in [false, true]:
			var f := _field(["infantry"], ["cavalry"])
			var answer: String = said % f.att[0] if "%s" in said else said
			assert_eq(_choose(f, (BattleTacticChoice.LEAVE if left else "") + answer).status, "accepted", answer)
			assert_eq(f.battle.conduct.left_to_commander, left)
			if said != BattleTacticChoice.AS_PICKED:
				assert_eq(BattleTacticUse.of(f.battle, f.att[0]), "turtle")
			for side: String in Battle.SIDES:
				for code: String in f.battle.side(side).units:
					BattleReport._enroll(f.state, f.battle, code, side)
			var record := BattleReport._close_book(f.repo, f.state, Drawn.ID)
			assert_eq(BattleReport.for_realm(f.repo, record, String(f.repo.resolve_realm("player_realm"))).quiet, left)
	var g := _field(["infantry"], ["cavalry"])
	assert_eq(_choose(g, BattleTacticChoice.LEAVE + "%s=charge" % g.att[0]).status, "invalid")
	assert_false(g.battle.conduct.left_to_commander, "a refused answer leaves nothing")


func test_the_king_is_never_told_the_foes_tactic() -> void:
	var f := _field(["infantry"], ["cavalry"])
	var decision: KingQuestion = _offer(f).decision
	var truth := BattleTacticUse.of(f.battle, f.def[0])
	f.battle.conduct.hint = null
	var told := JSON.stringify([decision.to_dict(), (BattlePresentation._decision(f.repo, f.state, decision) as DecisionView.Tactics).units.map(
		func(unit: DecisionView.TacticUnit) -> Array: return [unit.code, unit.pick])])
	assert_false(truth in told, told)
	assert_false(f.def[0] in told, told)


## Before he orders a charge the king reads what it costs his horse to ride into spears.
func test_the_charge_warns_of_the_spears_before_it() -> void:
	for row: Array in [["spearman", true], ["halberdier", true], ["infantry", false]]:
		var f := _field(["cavalry"], [row[0]])
		var units := (BattlePresentation._decision(f.repo, f.state, _offer(f).decision) as DecisionView.Tactics).units
		for option in units[0].options:
			var warned: bool = row[1] and option.tactic in BattleCharge.CHARGES
			assert_eq(Msg.key_of(option.warning), "battle.tactic.into_spears" if warned else "", "%s %s" % [row[0], option.tactic])


func test_the_choice_survives_a_save() -> void:
	var f := _field(["infantry", "cavalry"], ["cavalry"])
	_offer(f)
	assert_not_null(f.battle.conduct.hint)
	var back := Drawn.roundtrip(f.state)
	assert_eq(back.to_dict(), f.state.to_dict())
	var asked := BattleTacticChoice.offer(f.repo, back, Drawn.ID)
	assert_eq(Rows.of(asked.decision), Rows.of(_offer(f).decision), "the same question, with no new draw for the hint")
	assert_eq(Rows.of(back.battle.battles[0].conduct.hint), Rows.of(f.battle.conduct.hint))


func test_a_battle_begun_before_tactics_is_fought_without_them() -> void:
	var f := _joined(["infantry"], ["infantry"], [])
	f.battle.conduct.tactics = null
	assert_eq(_offer(f).status, "none")
	assert_false(f.battle.conduct.tactics != null)
	assert_not_null(Drawn.fight(f))


func test_a_unit_that_joins_later_fights_by_its_own_commanders_tactic() -> void:
	var f := _joined(["infantry", "cavalry"], ["infantry"], ["turtle"])
	f.battle.conduct.tactics.erase(f.att[1])
	assert_eq(_offer(f).status, "none", "the king is not asked again")
	assert_ne(BattleTacticUse.of(f.battle, f.att[1]), "")
	assert_eq(BattleTacticUse.of(f.battle, f.att[0]), "turtle", "the first keeps his")


## Horse held to restrained tactics, whose realm has not learnt the envelopment, has none of its arm to take.
func _restrain(f: Dictionary, code: String) -> void:
	f.state.country.hold("unit:" + code, LawsHeld.new({"battle_tactics": LawVersion.new("restrained", 100)}))


func test_a_unit_with_no_tactic_to_take_does_not_stop_the_rounds_end() -> void:
	var f := _field(["cavalry", "cavalry"], ["infantry"])
	_restrain(f, f.att[0])
	assert_eq(_choose(f, BattleTacticChoice.AS_PICKED).status, "accepted")
	assert_eq(BattleTacticUse.of(f.battle, f.att[0]), "")
	assert_eq(_offer(f).status, "none", "his answer stands: he is not asked again")
	f.battle.conduct.tactics[f.att[1]] = "strike_flank"
	BattleReport._enroll(f.state, f.battle, f.att[1], "att")   # his 200 men are on the battle's book
	assert_true(Personnel.replace(f.repo, f.state, f.att[1], 80).is_ok())
	for day: int in 3:
		if f.battle.ground.joined_day >= 0:
			break
		Drawn.next_day(f)
	assert_not_null(Drawn.fight(f))
	assert_eq(BattleTacticUse.of(Battle.by_id(f.state, Drawn.ID), f.att[1]), "charge",
		"the wings listed after it, their middle gone, go over to the charge")


## The window sends a unit that has none to take with no name, and the foe set for it.
func test_the_king_answers_for_a_unit_with_no_tactic_to_take() -> void:
	var f := _field(["cavalry", "infantry"], ["infantry", "infantry"])
	_restrain(f, f.att[0])
	assert_eq(_choose(f, "%s=@%s,%s=turtle" % [f.att[0], f.def[1], f.att[1]]).status, "accepted")
	assert_eq(BattleTacticUse.of(f.battle, f.att[0]), "")
	assert_eq(f.battle.conduct.targets, {f.att[0]: f.def[1]})
	var g := _field(["cavalry"], ["infantry"])
	assert_eq(_choose(g, "%s=" % g.att[0]).status, "invalid", "one that has a tactic to take is not left without")


func test_tactics_decide_a_fight_of_even_units() -> void:
	var good := Drawn.fight(_joined(["cavalry"], ["archers"], ["charge", "volley"]))
	var bad := Drawn.fight(_joined(["cavalry"], ["archers"], ["charge", "shoot_at_will"]))
	assert_gt(good.drawn.pairs[0].outcome.odds, bad.drawn.pairs[0].outcome.odds, "archers drawn up to volley are ridden down")
	var turtle := Drawn.fight(_joined(["infantry"], ["infantry"], ["advance", "turtle"]))
	var open := Drawn.fight(_joined(["infantry"], ["infantry"], ["advance", "advance"]))
	assert_lt(turtle.drawn.pairs[0].outcome.odds, open.drawn.pairs[0].outcome.odds)


func test_when_nobody_would_attack_the_side_that_came_to_does() -> void:
	var f := _joined(["infantry"], ["infantry"], ["turtle", "guard_flanks"])
	assert_true(f.battle.ground.joined_day >= 0, "the lines close")
	assert_not_null(Drawn.fight(f), "and fight")


func test_two_units_that_would_both_hold_fight_while_others_attack() -> void:
	var f := _joined(["infantry", "cavalry"], ["infantry", "infantry"], ["guard_flanks", "charge", "guard_flanks", "turtle"])
	assert_eq(BattleLines.opposite(f.battle, f.att[0]), f.def[0])
	var pair := Drawn.pair_of(f, f.att[0])
	assert_not_null(pair, "the horse attack beside them, and they fight too")
	if pair == null:
		return
	assert_eq([pair.att, pair.def], [f.att[0], f.def[0]])
	for code: String in [f.att[0], f.def[0]]:
		assert_eq(BattleRounds.unit_action(f.repo, f.state, f.battle, code).kind, "hold", "each keeps to its tactic")


func test_a_unit_kept_in_reserve_brings_on_no_fight() -> void:
	var f := _joined(["infantry", "cavalry"], ["infantry", "infantry"], ["guard_flanks", "charge", "guard_flanks", "turtle"])
	f.battle.ground.reserves[f.att[0]] = Battle.Reserve.new(f.state.absolute_day(), Msg.make("battle.reason.keep_distance"))
	assert_null(Drawn.pair_of(f, f.att[0]))


func test_horse_of_the_second_line_ride_at_an_open_flank() -> void:
	var foot := ["infantry", "infantry", "infantry", "cavalry"]
	var f := _joined(foot, ["infantry"], ["advance", "advance", "advance", "strike_flank", "turtle"])
	assert_eq(BattleLines.cell_of(f.battle, f.att[3]).line, BattleCells.SECOND)
	assert_has(Drawn.pair_of(f, f.def[0])["att_flank"], f.att[3], "it leaves its cell and strikes")
	var closed := _joined(foot, ["infantry", "infantry", "infantry"], ["advance", "advance", "advance", "charge", "turtle", "turtle", "turtle"])
	assert_null(Drawn.pair_of(closed, closed.att[3]), "a charge goes at the front, from the front")


func test_no_order_changes_a_tactic_but_the_unit_may_still_leave() -> void:
	var f := _joined(["infantry"], ["infantry"], ["turtle", "advance"])
	var order := BattleOrder.Request.new("w", Drawn.ID, "att", "attack", 0, {"regiment": f.att[0]})
	assert_false(Msg.is_ok(BattleOrders._refusal(f.repo, f.state, order)))
	order.kind = "retreat"
	assert_true(Msg.is_ok(BattleOrders._refusal(f.repo, f.state, order)))
	var task := {"id": "t", "unit": f.att[0], "battle_id": Drawn.ID, "task": "charge"}
	assert_false(Msg.is_ok(BattleTaskSystem.refusal_of(f.repo, f.state, task)))
	assert_true(Msg.is_ok(BattleTaskSystem.refusal_of(f.repo, f.state, task.merged({"task": "retreat"}, true))))


func test_the_record_names_each_units_tactic_and_the_hint() -> void:
	var f := _field(["infantry"], ["cavalry"])
	_choose(f, "%s=turtle" % f.att[0])
	for side: String in Battle.SIDES:
		for code: String in f.battle.side(side).units:
			BattleReport._enroll(f.state, f.battle, code, side)
	var record := BattleReport._close_book(f.repo, f.state, Drawn.ID)
	assert_eq(Rows.of(record.hint), Rows.of(f.battle.conduct.hint))
	for unit in record.participants:
		assert_eq(unit.tactic, f.battle.conduct.tactics[unit.code])
	var realm := String(f.repo.resolve_realm("player_realm"))
	assert_eq(BattleReport.for_realm(f.repo, record, realm).foe_tactics.size(), 0, "the lines never closed: nobody saw the foe's tactic")
	record.rounds = 3
	var told := BattleReport.for_realm(f.repo, record, realm)
	assert_eq(told.foe_tactics, [f.battle.conduct.tactics[f.def[0]]] as Array[String])
	assert_eq(told.hint.did, f.battle.conduct.tactics[f.battle.conduct.hint.unit], "his word stands beside what they did")


## Two foes, of whom our one unit meets the nearer: the player sees his battles, so the report tells of
## both.
func test_the_report_tells_every_foes_tactic() -> void:
	var f := _joined(["infantry"], ["infantry", "cavalry"], ["advance", "turtle", "charge"])
	for side: String in Battle.SIDES:
		for code: String in f.battle.side(side).units:
			BattleReport._enroll(f.state, f.battle, code, side)
	var met: String = f.def[0]
	var unmet: String = f.def[1]
	f.battle.conduct.hint = Battle.Hint.new()
	f.battle.conduct.hint.unit = unmet
	f.battle.conduct.hint.tactic = "wave_charge"
	f.battle["rounds"] = 1
	var fights := BattlePairs._plan(f.battle, [f.att[0], met] as Array[String], [f.att[0]] as Array[String], [] as Array[String])
	BattleReport._note(f.battle, BattleNews._of_rows([{"kind": "round", "battle_id": Drawn.ID, "pairs": StateRecord.save_list(fights)}]))
	var end := BattleNews._of_row({"kind": "end", "battle_id": Drawn.ID, "rounds": 1, "why": "", "winner": "", "town": "",
		"place_x_m": Drawn.PLACE.x, "place_y_m": Drawn.PLACE.y})
	BattleReport._close_book(f.repo, f.state, Drawn.ID)
	var seen := MissiveWriter._king_report_payload(f.repo, f.state, [end]).details
	assert_eq(seen.foe_tactics, ["turtle", "charge"] as Array[String])
	assert_eq(seen.hint.did, "charge")


## The options of a unit of horse of the crown's of `men`, its realm at `tier` of chivalry: tactic -> why not, "" where it can.
func _horse_options(men: int, tier: int) -> Dictionary:
	var f := Drawn.draw_up(Drawn.field(SuiteData.with_standoff(SuiteData.repo()), 9471, ["cavalry"], ["cavalry"], men))
	f.state.country.development.get_or_add(Units.realm_of(f.repo, f.att[0], f.state), DevelopmentScore.new()).tier_chivalry = tier
	f.battle.conduct.tactics = null
	var out := {}
	for option in BattleTacticChoice.options(f.repo, f.state, f.battle, f.att[0]):
		out[option.tactic] = "" if Msg.is_ok(option.reason) else String(option.reason["key"]).get_slice(".", 3)
	return out


func test_waves_and_wings_need_their_men_and_the_wings_their_tier() -> void:
	assert_eq(_horse_options(1200, 2), {"charge": "", "wave_charge": "", "strike_flank": ""})
	assert_eq(_horse_options(700, 2), {"charge": "", "wave_charge": "", "strike_flank": "too_few"})
	assert_eq(_horse_options(500, 2), {"charge": "", "wave_charge": "too_few", "strike_flank": "too_few"})
	assert_eq(_horse_options(1200, 1)["strike_flank"], "not_learnt")
	var was := DevMode.on
	DevMode.on = true
	assert_eq(_horse_options(1200, 0)["strike_flank"], "", "developer mode opens it")
	DevMode.on = was


func test_the_king_sets_each_unit_to_face_one_foe_of_the_front() -> void:
	var f := Drawn.draw_up(Drawn.field(SuiteData.with_standoff(SuiteData.repo()), 9471, ["infantry", "infantry"], ["infantry", "infantry"], 400))
	f.battle.conduct.tactics = {}
	assert_eq(BattleTacticChoice.foes_to_face(f.battle, f.att[0]).size(), 2)
	var token := "tactics:%d:%d" % [f.battle.id, f.state.absolute_day()]
	var none := BattleTacticChoice.choose(f.repo, f.state, token, "%s=advance@nobody" % f.att[0])
	assert_eq(none.status, DecisionReply.INVALID)
	assert_eq(f.battle.conduct.targets, {}, "a refused answer writes nothing")
	var both := BattleTacticChoice.choose(f.repo, f.state, token, "%s=advance@%s,%s=advance@%s" % [f.att[0], f.def[1], f.att[1], f.def[1]])
	assert_true(both.is_ok())
	assert_eq(f.battle.conduct.targets, {f.att[0]: f.def[1], f.att[1]: f.def[1]}, "two may beset one")
	assert_eq(Battle.from_dict(f.battle.to_dict()).conduct.targets, f.battle.conduct.targets, "and the save keeps it")
