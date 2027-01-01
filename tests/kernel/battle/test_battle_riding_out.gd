extends GutTest
## Who rides out today, asked while the day runs (BattleTacticUse.riding_out): the map draws the ride
## from it before the kernel fights the round, so it must name every ride the round then has, no other.
const SuiteData := preload("res://tests/suite_data.gd")
const Drawn := preload("res://tests/fixtures/battle_drawn_up.gd")

const SEED := 9471


func _battle(tactic: String, att := ["infantry", "cavalry"], def := ["infantry", "infantry"]) -> Dictionary:
	var f := Drawn.field(SuiteData.with_standoff(SuiteData.repo()), SEED, att, def, 400)
	f.battle.conduct.tactics = {f.att[1]: tactic}
	return f


## Runs the day as the game does: the lines close and the round is fought in one step.
func _day(f: Dictionary) -> void:
	BattleDay._settle_day(f.repo, f.state)
	f.state.day += 1


func test_every_charge_is_foreseen_on_its_morning_the_closing_day_included() -> void:
	var f := _battle("charge")
	var horse: String = f.att[1]
	var foreseen: Array[int] = []
	var ridden: Array[int] = []
	for i: int in 8:
		if f.state.battle.battles.is_empty():
			break
		var today: int = f.state.absolute_day()
		var frozen := SaveLoad._state_hash(f.state)
		if BattleTacticUse.riding_out(f.repo, f.state, f.battle).has(horse):
			foreseen.append(today)
		assert_eq(SaveLoad._state_hash(f.state), frozen, "asking changes nothing")
		_day(f)
		if (Units.record(f.state, horse).tie.charge.ready_day if Units.record(f.state, horse).tie.charge != null else 0) == today + 2:
			ridden.append(today)
	assert_eq(foreseen, ridden)
	assert_gt(ridden.size(), 1, "it charged, regrouped a day and charged again")
	assert_eq(ridden[0], int(f.battle.ground.joined_day), "the first over the open ground, as the lines close")


func test_the_ride_names_the_foe_it_goes_for() -> void:
	var f := _battle("strike_flank")
	while not BattleDeployment._closes_today(f.repo, f.state, f.battle):
		assert_eq(BattleTacticUse.riding_out(f.repo, f.state, f.battle), {}, "nobody rides out of the stand-off")
		_day(f)
	var foe := BattleLines.opposite(f.battle, f.att[1])
	var out := BattleTacticUse.riding_out(f.repo, f.state, f.battle)
	assert_eq(out.keys(), [f.att[1]])
	assert_eq(out[f.att[1]].foe, foe)


func test_a_charge_says_whether_spears_are_set_against_it() -> void:
	for row: Array in [["charge", "spearman", true], ["charge", "infantry", false], ["wave_charge", "spearman", true], ["strike_flank", "spearman", false]]:
		var f := _battle(row[0], ["infantry", "cavalry"], [row[1], row[1]])
		while not BattleDeployment._closes_today(f.repo, f.state, f.battle):
			_day(f)
		var ride: BattleTacticUse.RideOut = BattleTacticUse.riding_out(f.repo, f.state, f.battle).get(f.att[1])
		assert_not_null(ride, str(row))
		assert_eq(ride != null and ride.into_spears, row[2], str(row))


## Outside the kernel it is asked by the battle's id (BattleAnswers): the same ride, and none for a battle that is over.
func test_the_kernels_answer_is_the_same_ride() -> void:
	var f := _battle("charge", ["infantry", "cavalry"], ["spearman", "spearman"])
	while not BattleDeployment._closes_today(f.repo, f.state, f.battle):
		_day(f)
	var answers := BattleAnswers.new(f.repo, func() -> GameState: return f.state)
	var ride: BattleTacticUse.RideOut = answers.riding_out(f.battle.id).get(f.att[1])
	assert_not_null(ride)
	if ride != null:
		assert_eq(ride.foe, BattleLines.opposite(f.battle, f.att[1]))
		assert_true(ride.into_spears)
	assert_true(answers.riding_out(9999).is_empty())


func _horse(own: String, foe: String, men := 1200) -> Dictionary:
	var f := Drawn.field(SuiteData.with_standoff(SuiteData.repo()), SEED, ["cavalry"], ["cavalry"], men)
	f.battle.conduct.tactics = {f.att[0]: own, f.def[0]: foe}
	while not BattleDeployment._closes_today(f.repo, f.state, f.battle):
		_day(f)
	return f


func test_two_units_of_horse_both_ride_every_day_and_begin_anew_every_second() -> void:
	var f := _horse("charge", "wave_charge")
	var days: Array[int] = []
	for i: int in 4:
		if f.state.battle.battles.is_empty():
			break
		var out := BattleTacticUse.riding_out(f.repo, f.state, f.battle)
		if out.size() < 2:
			break
		assert_true(out[f.att[0]].clash and out[f.def[0]].clash)
		assert_eq(out[f.att[0]].foe, f.def[0])
		assert_eq(out[f.att[0]].day, out[f.def[0]].day, "both rides are one")
		days.append(out[f.att[0]].day)
		_day(f)
	assert_eq(days.slice(0, 2), [0, 1] as Array[int])


func test_horse_that_meet_horse_lose_heart_and_few_men() -> void:
	var f := _horse("charge", "charge")
	f.battle.ground.joined_day = f.state.absolute_day()
	for code: String in [f.att[0], f.def[0]]:
		var context := Drawn.context(f, code)
		assert_eq(context.loss_permille, int(f.repo.bal("battle_context_clash_permille")))
		assert_ne(context.kind, "shock", "nobody stands to be charged")
	assert_gt(int(f.repo.bal("battle_clash_morale_permille")), 1000)


func test_enveloping_horse_go_wide_of_the_waves_under_the_abler_commander_only() -> void:
	var f := _horse("strike_flank", "wave_charge")
	var own: Character = f.state.people.characters.values()[0]
	f.state.force.military_rosters[f.att[0]].commander_id = f.state.people.characters.keys()[0]
	f.state.post.missives.clear()
	for row: Array in [[100, true], [0, false]]:
		own.skills["sk_martial"] = row[0]
		assert_eq(BattleTacticUse._goes_wide(f.repo, f.state, f.battle, f.att[0], f.def[0]), row[1], "martial %d" % row[0])
	assert_false(BattleTacticUse._goes_wide(f.repo, f.state, f.battle, f.def[0], f.att[0]), "waves have no wings")


func test_enveloping_horse_whose_middle_is_gone_go_on_as_a_charge() -> void:
	var f := _horse("strike_flank", "charge")
	BattleReport._enroll(f.state, f.battle, f.att[0], "att")
	BattleTacticUse._settle(f.repo, f.state, f.battle)
	assert_eq(BattleTacticUse.of(f.battle, f.att[0]), "strike_flank")
	for id: String in f.battle.book.personnel_entries:
		f.battle.book.personnel_entries[id].counts["fit"] *= 2   # as many again came with it, and are lost
	BattleTacticUse._settle(f.repo, f.state, f.battle)
	assert_eq(BattleTacticUse.of(f.battle, f.att[0]), "charge")
