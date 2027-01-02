extends GutTest
## Leaving a battle costs men (BattlePursuit): the foes who stand strike whoever sets out, once, with
## nobody ordering them to; how hard, whom not, and who reckons with it.
const SuiteData := preload("res://tests/suite_data.gd")
const Drawn := preload("res://tests/fixtures/battle_drawn_up.gd")

const MEN := 600


## The crown's units, one for each arm of `ours`, face to face with the foe's; both sides hold, and every
## fight takes 100 per mille of both blocks. `apart`: the lines stand drawn up and have not closed.
func _field(ours: Array, theirs: Array, apart := false) -> Dictionary:
	var repo := SuiteData.no_clearance(SuiteData.repo())
	if apart:
		SuiteData.with_standoff(repo)
	Drawn.fixed_losses(repo, 100)
	repo.balance["battle_pursuit_blow_permille"] = 1000
	repo.balance["battle_pursuit_loss_max_permille"] = 250
	var f := Drawn.draw_up(Drawn.field(repo, 1998, ours, theirs, MEN))
	for side: String in Battle.SIDES:
		f.battle.side(side).order = Battle.Order.new("hold")
	for code: String in f.att + f.def:
		Regiment.edit_of(f.state, code).supplies = 10000
	assert_eq(BattlePursuit._apart(repo, f.battle), apart)
	return f


func _leave(f: Dictionary, side := "att") -> void:
	f.battle.side(side).order = Battle.Order.new("retreat")


## The day of the battle, and its blow at those who left, null for none.
func _day(f: Dictionary) -> BattleNews.Pursuit:
	var events: Array[BattleNews] = []
	f.ended = BattleSystem._fight(f.repo, f.state, f.battle, events)["ended"]
	f.events = events
	var blows := events.filter(func(e: BattleNews) -> bool: return e.kind == BattleNews.PURSUIT)
	assert_lte(blows.size(), 1)
	return null if blows.is_empty() else blows[0]


func _lost(f: Dictionary, code: String) -> int:
	return MEN - MilitaryRoster.fit(f.state, code)


func test_a_side_that_leaves_after_the_lines_closed_is_struck_with_nobody_ordering_it() -> void:
	for side: String in Battle.SIDES:
		var f := _field(["infantry"], ["infantry"])
		_leave(f, side)
		var blow := _day(f)
		assert_eq(_lost(f, f[side][0]), 90, "100 per mille of 600, by the pursuit's 1500")
		assert_eq(_lost(f, f["def" if side == "att" else "att"][0]), 0, "who strikes loses nobody")
		assert_eq(blow.results[f[side][0]].dead, 90)
		assert_eq(f.battle.rounds, 0, "it is no round of the battle")


func test_before_the_lines_close_less_of_the_blow_lands() -> void:
	var f := _field(["infantry"], ["infantry"], true)
	_leave(f)
	_day(f)
	assert_eq(_lost(f, f.att[0]), 60, "what a round would cost")
	assert_true(f.att[0] in f.battle.att.units, "it is here for the day, however far apart they stand")


func test_horse_ride_down_foot_and_foot_hardly_reach_horse() -> void:
	var ridden_down := _field(["infantry"], ["cavalry"])
	_leave(ridden_down)
	_day(ridden_down)
	assert_eq(_lost(ridden_down, ridden_down.att[0]), 150, "twice 150, but at most 250 per mille")
	var away := _field(["cavalry"], ["infantry"])
	_leave(away)
	_day(away)
	assert_eq(_lost(away, away.att[0]), 45, "150 by half")


func test_one_who_leaves_alone_is_struck_by_one_and_his_neighbour_is_not() -> void:
	var f := _field(["infantry", "infantry"], ["infantry", "infantry"])
	Drawn.order(f, "go", f.att[0], "retreat")
	var blow := _day(f)
	assert_eq(blow.strikes.size(), 1)
	assert_eq(_lost(f, f.att[0]), 90)
	assert_eq(_lost(f, f.att[1]), 0)


func test_when_a_whole_side_leaves_nobody_goes_free_while_a_foe_doubles_up() -> void:
	var f := _field(["infantry", "infantry"], ["infantry", "infantry", "infantry"])
	_leave(f)
	var blow := _day(f)
	assert_eq(blow.strikes.size(), 3)
	for code: String in f.att:
		assert_eq(_lost(f, code), 90)


func test_a_unit_is_struck_once() -> void:
	var f := _field(["infantry"], ["infantry"])
	f.repo.balance["battle_quiet_end_days"] = 99
	f.battle.att.order = Battle.Order.new("attack")
	_leave(f, "def")
	assert_not_null(_day(f))
	Drawn.next_day(f)   # it has not marched: it stands before a foe who attacks
	assert_null(_day(f))
	assert_eq(_lost(f, f.def[0]), 90)
	Drawn.order(f, "after", f.att[0], "pursue")
	Drawn.next_day(f)
	_day(f)
	assert_gt(_lost(f, f.def[0]), 90, "one ordered to pursue goes on")


func test_one_out_of_sight_is_not_struck() -> void:
	var f := _field(["infantry"], ["infantry"])
	Regiment.edit_of(f.state, f.def[0]).x_m -= int(f.repo.bal("battle_sight_km") * 1000)
	_leave(f)
	assert_null(_day(f))


func test_a_unit_that_breaks_is_struck_as_it_flees() -> void:
	var f := _field(["infantry"], ["infantry"])
	f.battle.def.order = Battle.Order.new("attack")
	Regiment.edit_of(f.state, f.att[0]).morale = 10
	var blow := _day(f)
	assert_true(f.battle.flight.broken.has(f.att[0]))
	assert_eq(blow.results[f.att[0]].dead, 90)


func test_no_blow_where_the_terms_the_law_or_the_choice_forbid_it() -> void:
	var by_terms := _field(["infantry"], ["infantry"])
	by_terms.battle.talk.parley.agreed["safe_withdrawal"] = ParleyTerms.Term.from_dict({"policy": "protect", "until_day": 0})
	var by_law := _field(["infantry"], ["infantry"])
	Regiment.edit_of(by_law.state, by_law.def[0]).received_laws = {"battle_tactics": LawVersion.new("restrained", 0)}
	var harrying := _field(["infantry"], ["infantry"])
	harrying.battle.conduct.tactics = {harrying.att[0]: SmallForce._HARRY}
	for f: Dictionary in [by_terms, by_law, harrying]:
		_leave(f)
		var dice: Dictionary = f.state.rng.to_dict()
		assert_null(_day(f))
		assert_eq(_lost(f, f.att[0]), 0)
		assert_eq(f.state.rng.to_dict(), dice, "no draw")


func test_the_forecast_names_what_the_blow_then_takes() -> void:
	var f := _field(["infantry", "infantry"], ["infantry", "infantry"], true)
	var price := BattlePursuit.forecast(f.repo, f.state, f.battle, f.att)
	assert_eq([price.least, price.most], [120, 120], "one tier for every draw")
	assert_eq(BattlePursuit.price_permille(f.repo, f.state, f.battle, "att"), 100)
	var told := BattlePresentation._retreat_text(f.repo, f.state, f.battle, f.att, "battle.effect.retreat", "battle.effect.retreat_struck")
	assert_string_contains(Words.text(NameAnswers._of(f.repo, f.state), told), "120")
	_leave(f)
	_day(f)
	assert_eq(_lost(f, f.att[0]) + _lost(f, f.att[1]), 120)


func test_the_letter_tells_no_victory_of_a_field_left_before_the_first_round() -> void:
	for side: String in Battle.SIDES:
		var f := _field(["infantry"], ["infantry"])
		var end := BattleNews._of_row({"kind": "end", "battle_id": f.battle.id, "why": "emptied", "winner": "def" if side == "att" else "att",
			"att": f.att if side == "def" else [], "def": f.def if side == "att" else [], "rounds": 0, "town": "",
			"place_x_m": f.battle.at().x, "place_y_m": f.battle.at().y, "left": [{"code": f[side][0], "side": side, "why": "retreat"}]})
		var told := MissiveWriter._battle_report(f.repo, f.state, [end]).facts.map(func(fact: Missive.Fact) -> String: return Msg.key_of(fact.told()))
		assert_has(told, "letter.battle.battle_end_unfought_ours" if side == "att" else "letter.battle.battle_end_unfought")


func test_the_letter_names_the_loss() -> void:
	var f := _field(["infantry"], ["infantry"])
	_leave(f)
	var blow := _day(f)
	var letter := MissiveWriter._battle_report(f.repo, f.state, [blow])
	assert_true(letter.facts.any(func(fact: Missive.Fact) -> bool:
		return Msg.key_of(fact.told()) == "letter.battle.battle_pursuit_ours" and int(fact.told()["params"]["dead"]) == 90))
	assert_false(BattleLetters._tells(blow), "it waits for the battle's next letter")
