extends GutTest
## A side of the crown's with fewer than 200 fit men in a field battle: which of its four choices it may
## take, at what chance, and what each does to the battle, to its end and to a save.
const SuiteData := preload("res://tests/suite_data.gd")
const Drawn := preload("res://tests/fixtures/battle_drawn_up.gd")

const SEED := 9471
const LAW := "quarter"


## The day both lines stand drawn up: `ours` men of the crown's, one unit for each of `arms` with as many men
## as the rest, against one unit of `theirs` foot.
func _field(ours: int, theirs: int, arms: Array = ["infantry"]) -> Dictionary:
	@warning_ignore("integer_division")
	var f := Drawn.field(SuiteData.with_standoff(SuiteData.repo()), SEED, arms, ["infantry"], ours / arms.size())
	Drawn.set_arm(f.repo, f.state, f.def[0], "infantry", theirs)
	for day: int in 4:
		if BattleTacticChoice._due(f.repo, f.state, f.battle):
			break
		Drawn.next_day(f)
	assert_true(BattleTacticChoice._due(f.repo, f.state, f.battle), "the lines stand drawn up")
	f.battle.att.commander = _soldier(f)
	return f


## Somebody of the realm whom no table of the story speaks of, a plain man at everything.
func _soldier(f: Dictionary) -> String:
	var ids: Array = f.state.people.characters.keys().filter(func(id: String) -> bool: return id != "you" and not f.repo.story_needs.has(id))
	ids.sort()
	var man := Character.edit_of(f.state, ids[0])
	man.skills["sk_martial"] = 50
	man.attributes["boldness"] = 50
	man.attributes["prestige"] = 50
	return ids[0]


## Somebody the story still needs, now one of the first unit's men; who it is.
func _raise_one_the_story_needs(f: Dictionary) -> String:
	var ids: Array = f.repo.story_needs.keys().filter(func(id: String) -> bool: return StoryPeople.needed(f.state, id))
	var origin: MilitaryCohort = f.state.force.military_cohorts[f.state.force.military_rosters[f.att[0]].cohort_ids[-1]]
	var cohort := MilitaryCohort.of("fixture:needed", f.att[0], origin.source_province, origin.source_population_field, "noble", 1)
	f.state.force.unit_to_write(f.att[0]).set_men("infantry", 151)
	var raised := MilitaryRoster.mobilize(f.repo, f.state, "fixture:needed:raised", [cohort], "Test captain")
	assert_true(raised.is_ok(), str(raised.error))
	f.state.force.cohort_to_write("fixture:needed").person_id = ids[0]
	return ids[0]


func _take(f: Dictionary, choice: String) -> Array:
	return SmallForceFate._take(f.repo, f.state, f.battle, choice)


## The draw goes `won`'s way: the chance is set to all or nothing.
func _surely(f: Dictionary, choice: String, won: bool) -> void:
	for bound: String in ["least", "most"]:
		f.repo.balance["%s_%s_permille" % [choice, bound]] = 1000.0 if won else 0.0


func _open(f: Dictionary) -> Array:
	return SmallForce.options(f.repo, f.state, f.battle).filter(func(option: DecisionView.TacticOption) -> bool:
		return Msg.is_ok(option.reason)).map(func(option: DecisionView.TacticOption) -> String: return option.tactic)


## The battle's days until it is over, or `most` have passed; the last day's events.
func _fight_out(f: Dictionary, most := 60) -> Array[BattleNews]:
	var events: Array[BattleNews] = []
	for day: int in most:
		Drawn.next_day(f)
		events = BattleSystem.step_battle(f.repo, f.state, Drawn.ID).events
		Drawn.flee(f)
		if Battle.by_id(f.state, Drawn.ID) == null:
			return events
	return events


func _of_kind(events: Array, kind: String) -> Array:
	return events.filter(func(event: BattleNews) -> bool: return event.kind == kind)


func _living(f: Dictionary) -> int:
	return f.att.reduce(func(sum: int, code: String) -> int: return sum + MilitaryRoster.living(f.state, code), 0)


func test_the_boundary_numbers() -> void:
	var repo := SuiteData.repo()
	assert_true(SmallForce._is_small(repo, 199))
	assert_false(SmallForce._is_small(repo, 200), "200 is no small force")
	assert_false(SmallForce._outnumbered(repo, 150, 300), "twice our number is not more than twice")
	assert_true(SmallForce._outnumbered(repo, 150, 301))
	assert_true(Msg.is_ok(SmallForce._formation_refusal(repo, 200)))
	assert_eq(Msg.key_of(SmallForce._formation_refusal(repo, 199)), "battle.tactic.refused.force_small")


func test_every_choice_is_shown_and_a_closed_one_says_why() -> void:
	var f := _field(150, 200)
	assert_eq(_open(f), [SmallForce._HARRY, SmallForce.NIGHT_RAID])
	f = _field(150, 400)
	assert_eq(_open(f), [SmallForce._BREAK_OUT, SmallForce._LAST_STAND])
	f = _field(200, 400)
	assert_eq(_open(f), [])
	for option in SmallForce.options(f.repo, f.state, f.battle):
		assert_eq(Msg.key_of(option.reason), "battle.tactic.refused.force_large")
	assert_eq(SmallForce.options(f.repo, f.state, f.battle).size(), 4)


func test_the_whole_side_is_counted_and_not_one_unit() -> void:
	assert_eq(_open(_field(240, 200, ["infantry", "infantry"])), [], "two of 120 are 240 men")
	assert_eq(_open(_field(150, 200, ["infantry", "artillery"])), [SmallForce._HARRY, SmallForce.NIGHT_RAID])


func test_the_enemy_counts_as_the_scouts_reckon_him() -> void:
	var f := _field(140, 270)
	assert_eq(SmallForce._reckoned_foe(f.repo, f.state, f.battle), 300)
	assert_eq(_open(f), [SmallForce._BREAK_OUT, SmallForce._LAST_STAND], "270 are not twice 140, but our men take them for 300")
	assert_eq(_open(_field(60, 90)), [SmallForce._HARRY, SmallForce.NIGHT_RAID], "a handful is no host")


func test_the_chances() -> void:
	var repo := SuiteData.repo()
	assert_eq(SmallForce._raid_permille(repo, 50, 50), 500)
	assert_eq(SmallForce._raid_permille(repo, 60, 40), 520)
	assert_eq([SmallForce._raid_permille(repo, 0, 0), SmallForce._raid_permille(repo, 100, 100)], [250, 750])
	assert_eq(SmallForce._break_out_permille(repo, 100, 200, 0, 50), 550)
	assert_eq(SmallForce._break_out_permille(repo, 100, 300, 0, 50), 450, "one multiple more")
	assert_eq(SmallForce._break_out_permille(repo, 100, 250, 0, 50), 500, "half a one")
	assert_eq(SmallForce._break_out_permille(repo, 100, 300, 1000, 60), 700, "all horse, and an able man")
	assert_eq([SmallForce._break_out_permille(repo, 10, 5000, 0, 0), SmallForce._break_out_permille(repo, 100, 200, 1000, 100)], [150, 850])


func test_a_chance_is_told_in_words() -> void:
	var repo := SuiteData.repo()
	assert_eq([399, 400, 600, 601].map(func(chance: int) -> String: return Msg.key_of(SmallForce.chance_word(repo, chance)).get_slice(".", 3)),
		["poor", "even", "even", "good"])


func test_the_commander_picks_of_himself() -> void:
	var f := _field(150, 200)
	assert_eq(SmallForce.pick(f.repo, f.state, f.battle), SmallForce._HARRY)
	Character.edit_of(f.state, f.battle.att.commander).skills["sk_martial"] = 80
	assert_eq(SmallForce.pick(f.repo, f.state, f.battle), SmallForce.NIGHT_RAID)
	f = _field(150, 400)
	assert_eq(SmallForce.pick(f.repo, f.state, f.battle), SmallForce._BREAK_OUT)
	f = _field(40, 1000)
	assert_eq(SmallForce.pick(f.repo, f.state, f.battle), SmallForce._LAST_STAND, "there is no way through so many")
	f = _field(200, 400)
	assert_eq(SmallForce.pick(f.repo, f.state, f.battle), "")


func test_one_choice_is_every_units_guns_too() -> void:
	var f := _field(150, 200, ["infantry", "artillery"])
	_take(f, SmallForce._HARRY)
	for code: String in f.att:
		assert_eq(BattleTacticUse.of(f.battle, code), SmallForce._HARRY)
	assert_false(f.battle.conduct.tactics.has(f.def[0]))


func test_men_who_harry_lose_less_and_wear_the_enemy_down() -> void:
	var f := _field(150, 200)
	var plain := _field(150, 200)
	for g: Dictionary in [f, plain]:
		Drawn.fixed_losses(g.repo, 200)
	_take(f, SmallForce._HARRY)
	plain.battle.conduct.tactics = {}
	for g: Dictionary in [f, plain]:
		Drawn.next_day(g)
	var fought := Drawn.fight(f)
	var other := Drawn.fight(plain)
	assert_eq([other.results[f.att[0]].dead, fought.results[f.att[0]].dead], [30, 18], "60 per cent of the usual")
	assert_eq(other.results[f.def[0]].morale, 0)
	assert_lt(fought.results[f.def[0]].morale, 0, "each round costs him heart")
	assert_lt(fought.drawn.att_power, other.drawn.att_power, "and they strike less")


func test_men_who_harry_leave_at_no_price() -> void:
	var f := _field(150, 200)
	_take(f, SmallForce._HARRY)
	Drawn.next_day(f)
	var entry: Regiment = f.state.force.regiments[f.att[0]]
	var before := [entry.morale, entry.supplies]
	assert_true(Msg.is_ok(SmallForce._retreat_refusal(f.repo, f.state, f.battle, f.att[0])))
	assert_true(BattleRetreat._start_retreat(f.repo, f.state, f.att[0], f.battle))
	entry = f.state.force.regiments[f.att[0]]
	assert_eq([entry.morale, entry.supplies], before)
	assert_true(entry.tie.battle_retreat)


func test_a_victory_of_men_who_harried_brings_no_plunder() -> void:
	var f := _field(150, 200)
	_take(f, SmallForce._HARRY)
	assert_true(SmallForce.harried(f.repo, f.state, Drawn.ID))
	f.battle.conduct.tactics[f.att[0]] = "advance"
	assert_false(SmallForce.harried(f.repo, f.state, Drawn.ID))
	assert_false(SmallForce.harried(f.repo, f.state, -5))


func test_a_night_raid_that_comes_off() -> void:
	var f := _field(150, 200)
	_surely(f, SmallForce.NIGHT_RAID, true)
	var line: BattleNews.SmallForceNews = _take(f, SmallForce.NIGHT_RAID)[0]
	assert_true(line.won)
	assert_eq([f.state.force.foes[f.def[0]].morale, f.state.force.regiments[f.att[0]].morale], [90, 100])
	var permilles: Array = []
	for day: int in 3:
		Drawn.next_day(f)
		permilles.append(BattleEvents._factors(f.state, f.battle, f.def[0]).map(func(row: BattleStrength.Factor) -> int: return row.permille))
	assert_eq(permilles, [[700], [700], []], "his first two rounds")


func test_a_night_raid_that_fails() -> void:
	var f := _field(150, 200)
	_surely(f, SmallForce.NIGHT_RAID, false)
	assert_false(_take(f, SmallForce.NIGHT_RAID)[0]["won"])
	assert_eq([f.state.force.foes[f.def[0]].morale, f.state.force.regiments[f.att[0]].morale], [100, 90])
	var permilles: Array = []
	for day: int in 2:
		Drawn.next_day(f)
		permilles.append(BattleEvents._factors(f.state, f.battle, f.att[0]).map(func(row: BattleStrength.Factor) -> int: return row.permille))
	assert_eq(permilles, [[750], []], "our first round")


func test_a_field_held_is_the_commanders_honour() -> void:
	for row: Array in [[SmallForce._HARRY, 200, 0], [SmallForce.NIGHT_RAID, 200, 5], [SmallForce._LAST_STAND, 400, 15]]:
		var f := _field(150, row[1])
		var training: int = f.state.force.regiments[f.att[0]].training
		_take(f, row[0])
		var events: Array[BattleNews] = []
		BattleSystem.close(f.repo, f.state, f.battle, "rout_defender", events)
		assert_eq(int(f.state.people.characters[f.battle.att.commander].attributes["prestige"]), 50 + int(row[2]), row[0])
		assert_eq(f.state.force.regiments[f.att[0]].training, mini(100, training + (10 if row[0] == SmallForce._LAST_STAND else 0)))
		assert_eq(_of_kind(events, BattleNews.SMALL_FORCE).size(), int(row[2] > 0))
	var lost := _field(150, 400)
	_take(lost, SmallForce._LAST_STAND)
	BattleSystem.close(lost.repo, lost.state, lost.battle, "rout_attacker", [])
	assert_eq(int(lost.state.people.characters[lost.battle.att.commander].attributes["prestige"]), 50, "nothing for a field lost")


## The enemy draws off from men sworn to stand: nobody is named the winner, but the field is theirs.
func test_a_field_the_enemy_left_to_a_last_stand_is_held() -> void:
	for rounds: int in [0, 2]:
		var f := _field(150, 400)
		_take(f, SmallForce._LAST_STAND)
		f.battle.rounds = rounds
		var events: Array[BattleNews] = []
		BattleSystem.close(f.repo, f.state, f.battle, "withdrawn", events, [BattleNews.Leaver.new(f.def[0], "def", "withdrawn")])
		assert_eq(_of_kind(events, "end")[0].winner, "")
		assert_eq(int(f.state.people.characters[f.battle.att.commander].attributes["prestige"]), 65 if rounds > 0 else 50, "%d rounds" % rounds)
		assert_eq(_of_kind(events, BattleNews.SMALL_FORCE).size(), int(rounds > 0))


## The lines wait a day longer for somebody who came late: the raid still tells on its number of rounds.
func test_a_night_raid_counts_by_rounds_and_not_by_days() -> void:
	for won: bool in [true, false]:
		var f := _field(150, 200)
		_surely(f, SmallForce.NIGHT_RAID, won)
		_take(f, SmallForce.NIGHT_RAID)
		var hurt: String = f.def[0] if won else f.att[0]
		f.state.day += 4
		var felt: Array = []
		for round_before: int in 3:
			f.battle.rounds = round_before
			SmallForceFate._hold_raid(f.repo, f.state, f.battle)
			felt.append(BattleEvents._factors(f.state, f.battle, hurt).size())
			f.state.day += 1
		assert_eq(felt, [1, 1, 0] if won else [1, 0, 0])


## A unit ordered off, and one already on its way out, turn back when the force swears to stand.
func test_a_last_stand_turns_back_who_was_leaving() -> void:
	var f := _field(150, 200, ["infantry", "infantry", "infantry"])
	Drawn.order(f, "off", f.att[0], "retreat")
	BattleRetreat._start_retreat(f.repo, f.state, f.att[1], f.battle)
	assert_true(BattleEngagement.leaving(f.state, f.battle, f.att[1]))
	Drawn.set_arm(f.repo, f.state, f.def[0], "infantry", 400)
	_take(f, SmallForce._LAST_STAND)
	for code: String in f.att:
		assert_false(BattleEngagement.leaving(f.state, f.battle, code), code)
		assert_null(BattleTaskSystem._current(f.state, code))
		assert_ne(BattleRounds.unit_action(f.repo, f.state, f.battle, code).kind, "retreat")


func test_a_break_out_that_comes_off() -> void:
	var f := _field(150, 400, ["infantry", "infantry"])
	_surely(f, SmallForce._BREAK_OUT, true)
	var events := _take(f, SmallForce._BREAK_OUT)
	assert_null(Battle.by_id(f.state, Drawn.ID), "the battle is over")
	assert_eq(_living(f), 128, "15 per cent of 150 are lost")
	for code: String in f.att:
		var entry: Regiment = f.state.force.regiments[code]
		assert_eq(entry.supplies, 50000, "half its stores")
		assert_eq(entry.order, ArmySystem.ORDER_MARCH, "on its way to a town of ours")
		assert_eq(entry.tie.let_go_until, f.state.absolute_day() + int(f.repo.bal("battle_disengage_days")))
	var end: BattleNews.Over = _of_kind(events, "end")[0]
	assert_eq([end.why, end.winner], [SmallForceFate.BROKE_OUT, "def"])


func test_a_break_out_that_fails_leaves_nobody() -> void:
	for quarter: String in ["give", "refuse"]:
		var f := _field(150, 400, ["infantry", "infantry"])
		_surely(f, SmallForce._BREAK_OUT, false)
		Regiment.edit_of(f.state, f.def[0]).received_laws[LAW] = LawVersion.new(quarter, 100)
		var events := _take(f, SmallForce._BREAK_OUT)
		assert_eq(_living(f), 0, quarter)
		assert_null(Battle.by_id(f.state, Drawn.ID))
		var held := PrisonerBatch.held_counts(f.state, f.def[0]).total()
		assert_eq(held, 76 if quarter == "give" else 0, "%s: half of each unit's 75 fall, the rest are taken" % quarter)
		assert_eq(_of_kind(events, "end")[0]["why"], SmallForceFate.WIPED_OUT)
		var record := BattleRecord.find(f.state, Drawn.ID)
		assert_eq([record.personnel.att.dead, record.personnel.att.captured], [150 - held, held])


func test_a_last_stand_never_breaks_and_leaves_no_prisoner() -> void:
	var f := _field(150, 1000, ["infantry", "archers"])
	_take(f, SmallForce._LAST_STAND)
	for code: String in f.att:
		Regiment.edit_of(f.state, code).morale = 0
		Regiment.edit_of(f.state, code).stance = "evade"
	var days := 0
	while Battle.by_id(f.state, Drawn.ID) != null and days < 90:
		days += 1
		Regiment.edit_of(f.state, f.def[0]).morale = 100
		var fit: int = SmallForce._men(f.repo, f.state, f.battle, "att")
		Drawn.next_day(f)
		BattleSystem.step_battle(f.repo, f.state, Drawn.ID)
		Drawn.flee(f)
		if fit > 0 and Battle.by_id(f.state, Drawn.ID) != null:
			assert_eq(f.battle.flight.routed_side, "", "day %d: nobody breaks while one of them stands" % days)
	assert_gt(days, int(f.repo.bal("battle_max_rounds")), "no draw ends it")
	assert_lt(days, 90, "but it ends")
	assert_eq(_living(f), 0, "the wounded die with the rest")
	assert_eq(PrisonerBatch.held_counts(f.state, f.def[0]).total(), 0)
	assert_eq(BattleRecord.find(f.state, Drawn.ID).outcome.winner, "def")


func test_a_last_stand_ends_when_the_enemy_breaks() -> void:
	var f := _field(150, 400)
	_take(f, SmallForce._LAST_STAND)
	Regiment.edit_of(f.state, f.def[0]).morale = 22
	_fight_out(f)
	assert_eq(BattleRecord.find(f.state, Drawn.ID).outcome.winner, "att")
	assert_gt(_living(f), 0)


func test_an_ordinary_retreat_is_closed_to_a_force_that_must_choose() -> void:
	var f := _field(150, 400)
	assert_eq(Msg.key_of(SmallForce._retreat_refusal(f.repo, f.state, f.battle, f.att[0])), "battle.tactic.refused.no_retreat")
	assert_eq(Msg.key_of(BattleTaskSystem.refusal_of(f.repo, f.state, {"id": "t", "unit": f.att[0], "battle_id": Drawn.ID, "task": "retreat"})),
		"battle.tactic.refused.no_retreat")
	Regiment.edit_of(f.state, f.att[0]).stance = "evade"
	assert_eq(BattleRetreat._exits(f.repo, f.state, f.battle), [], "nor does its stance take it out")
	assert_eq(f.battle.att.units, [f.att[0]] as Array[String])
	assert_true(Msg.is_ok(SmallForce._retreat_refusal(f.repo, f.state, f.battle, f.def[0])), "the enemy goes as he likes")
	_take(f, SmallForce._LAST_STAND)
	assert_eq(Msg.key_of(SmallForce._retreat_refusal(f.repo, f.state, f.battle, f.att[0])), "battle.tactic.refused.sworn")
	for open: Dictionary in [_field(150, 200), _field(200, 1000)]:
		assert_true(Msg.is_ok(SmallForce._retreat_refusal(open.repo, open.state, open.battle, open.att[0])))


func test_an_army_worn_down_to_a_few_may_still_retreat() -> void:
	var f := _field(300, 1000)
	f.battle.conduct.tactics = {f.att[0]: "turtle"}
	Drawn.set_arm(f.repo, f.state, f.att[0], "infantry", 100)
	assert_true(Msg.is_ok(SmallForce._retreat_refusal(f.repo, f.state, f.battle, f.att[0])), "it has made its choice")


func test_somebody_the_story_needs_gets_away() -> void:
	for quarter: String in ["give", "refuse"]:
		var f := _field(150, 400)
		_surely(f, SmallForce._BREAK_OUT, false)
		Regiment.edit_of(f.state, f.def[0]).received_laws[LAW] = LawVersion.new(quarter, 100)
		var who := _raise_one_the_story_needs(f)
		assert_true(StoryPeople.needed(f.state, who), who)
		_take(f, SmallForce._BREAK_OUT)
		var after: MilitaryCohort = f.state.force.military_cohorts["fixture:needed"]
		assert_eq([after.dead, after.captured_current, after.released], [0, 0, 1], quarter)
		assert_eq(_living(f), 0)


func test_the_same_save_gives_the_same_end() -> void:
	for choice: String in SmallForce._CHOICES:
		var f := _field(150, 400 if choice in SmallForce._DESPERATE else 200)
		var back := {"repo": f.repo, "state": Drawn.roundtrip(f.state), "att": f.att, "def": f.def}
		back["battle"] = Battle.edit_of(back.state, Drawn.ID)
		var ends: Array = []
		for g: Dictionary in [f, back]:
			_take(g, choice)
			if choice != SmallForce._BREAK_OUT:
				_fight_out(g, 4)
			ends.append(JSON.stringify(g.state.to_dict(), "", true))
		assert_true(ends[0] == ends[1], "%s: the same dice, the same end" % choice)


func test_a_march_near_a_strong_enemy_is_warned_of() -> void:
	var f := _field(150, 1000)
	Battle.take_off(f.state, Battle.ids(f.state))
	for code: String in f.state.force.foes.keys():
		if code != f.def[0]:
			f.state.force.foes.erase(code)
	f.state.sight.sightings.clear()
	var foe: Vector2i = f.state.force.foes[f.def[0]].at()
	var away := foe + Vector2i(500000, 0)
	var past: Array[Vector2i] = [foe + Vector2i(-60000, 9000), foe + Vector2i(60000, 9000)]
	var far: Array[Vector2i] = [foe + Vector2i(-60000, 30000), foe + Vector2i(60000, 30000)]
	var near := SmallForceMarch.warning(f.repo, f.state, f.att, past)
	assert_eq(Msg.key_of(near), "battle.small_force.march_warning", "he stands in sight")
	assert_eq(near["params"]["men"], 150)
	assert_true(Msg.is_ok(SmallForceMarch.warning(f.repo, f.state, f.att, far)), "he is a long way off")
	for code: String in f.state.force.regiments:
		Drawn.stand(f.state, code, away)
	assert_true(Msg.is_ok(SmallForceMarch.warning(f.repo, f.state, f.att, past)), "nobody has seen him: nothing gives him away")
	Sighting._record(f.state, f.def[0], Sighting._make(Sighting.KIND_UNIT, f.def[0], foe, 1, Sighting.SPY, 300))
	assert_true(Msg.is_ok(SmallForceMarch.warning(f.repo, f.state, f.att, past)), "a spy told of 300, no more than twice our number")
	Drawn.set_arm(f.repo, f.state, f.att[0], "infantry", 200)
	Sighting._record(f.state, f.def[0], Sighting._make(Sighting.KIND_UNIT, f.def[0], foe, 2, Sighting.SPY, 1000))
	assert_true(Msg.is_ok(SmallForceMarch.warning(f.repo, f.state, f.att, past)), "200 men are no small force")
