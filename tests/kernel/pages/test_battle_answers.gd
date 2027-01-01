extends GutTest
## `kernel.battles` (BattleAnswers, docs/architecture/KERNEL_INTERFACE.md §6): the kernel answers about the
## battles by a unit's code or a battle's id with what its rules hold, tells nothing of a foe the crown cannot
## know, and answers anew once a step has changed it.

const SuiteData := preload("res://tests/suite_data.gd")
const Rows := preload("res://tests/view_rows.gd")
const Scenario := preload("res://tests/fixtures/battle_scenario.gd")

var repo: DataRepository
var state: GameState
var battle: Battle
var battles: BattleAnswers
var revision := 1  ## the kernel's, as the answers read it
var own: String
var foe: String


func before_each() -> void:
	repo = SuiteData.no_clearance(SuiteData.open_country(SuiteData.with_standoff(SuiteData.repo())))
	state = SuiteData.summoned(repo, Scenario.contact(repo, 10))
	BattleContacts._detect_contacts(repo, state)
	battle = state.battle.battles[0]
	foe = (battle.att.units + battle.def.units).filter(func(code: String) -> bool: return Units.is_foe(state, code))[0]
	own = (battle.att.units + battle.def.units).filter(func(code: String) -> bool: return not Units.is_foe(state, code))[0]
	battles = BattleAnswers.new(repo, func() -> GameState: return state, func() -> int: return revision)


func after_each() -> void:
	DevMode.on = false


func test_the_stands_are_the_rules_own() -> void:
	for code: String in battle.att.units + battle.def.units:
		var stand := battles.stand_of(code)
		assert_eq(stand.battle, battle.id)
		assert_eq(stand.facing_deg, BattleDeployment.facing(repo, state, battle, code))
		assert_eq(stand.fires, BattleRanged._fires(repo, state, battle, code))
		assert_eq(stand.engaged, BattlePresentation._unit_phase(repo, state, battle, code) == "fight")
		assert_eq(stand.shooter, BattleLines.is_shooter(repo, state, code))
		assert_eq(stand.men, KnownStrength.of(repo, state, battle, code).men)
		assert_true((foe if code == own else own) in stand.foes)
		assert_eq(battles.battle_of(code), battle.id)
	assert_null(battles.stand_of("nobody"))
	assert_eq(battles.battle_of("nobody"), -1)


## The same through a battle's course: the lines apart, met, a unit on its way out, and in DEV MODE. A foe's
## tactic is the one answer that is less than the rules hold, while the lines are apart.
func test_through_a_battles_course_the_stands_are_the_rules_own() -> void:
	battle.conduct.tactics = {own: "turtle", foe: "charge"}
	for course: Array in [["apart", func() -> void: battle.ground.joined_day = -1],
			["met", func() -> void:
				battle.ground.joined_day = state.absolute_day()
				battle.rounds = 1],
			["on its way out", func() -> void:
				Regiment.edit_of(state, own).tie.battle_retreat = true
				battle.ground.cells.erase(own)],
			["DEV MODE", func() -> void: DevMode.on = true],
			["DEV MODE, apart", func() -> void: battle.ground.joined_day = -1]]:
		(course[1] as Callable).call()
		revision += 1
		var pairs := BattleEngagement.pairs(repo, state, battle)
		assert_eq(battles.fights(battle.id).map(func(p: LinePair) -> Dictionary: return p.to_dict()),
			pairs.map(func(p: LinePair) -> Dictionary: return p.to_dict()), course[0])
		for code: String in [own, foe]:
			var stand := battles.stand_of(code)
			var joined := battle.ground.joined_day >= 0
			var axis := BattleDeployment.axis_of(battle)
			var struck := pairs.any(func(p: LinePair) -> bool: return code in p.fighters("att") + p.fighters("def"))
			var wants := [BattleDeployment.facing(repo, state, battle, code),
				MapCoords.facing_deg(-axis if code in battle.att.units else axis),
				joined or not BattleDeployment.standoff_on(repo, battle),
				BattleTacticUse.of(battle, code) if joined or DevMode.on or code == own else "",
				BattleLines.cell_of(battle, code) == null and BattleEngagement.leaving(state, battle, code) and not struck,
				BattleRanged._fires(repo, state, battle, code),
				BattlePresentation._unit_phase(repo, state, battle, code) == "fight",
				KnownStrength.of(repo, state, battle, code).men]
			assert_eq([stand.facing_deg, stand.lay_deg, stand.closed, stand.tactic, stand.gone, stand.fires,
				stand.engaged, stand.men], wants, "%s: %s" % [course[0], code])


## Nothing of a foe that the crown cannot see changes an answer about him, and no answer hands on the battle.
func test_what_the_crown_cannot_know_changes_nothing() -> void:
	var told := func() -> Array:
		revision += 1
		var stand := battles.stand_of(foe)
		var contact := battles.contact(battle.id)
		return [stand.tactic, stand.men, stand.foes, contact.place, contact.agreements, contact.att, contact.def,
			contact.ours_attack, Rows.of(battles.decision(KingQuestion.of_battle("encounter", "t", ["continue"], battle.id)))]
	state.sight.sightings[foe] = Sighting.from_dict({"kind": "unit", "code": foe, "x_m": 100, "y_m": 200, "day": 8, "source": "spy", "men": 500})
	battle.ground.joined_day = -1
	var before: Array = told.call()
	var record := Regiment.edit_of(state, foe)
	record.morale = 1
	record.order = "secret"
	battle.conduct.tactics = {foe: "charge"}
	battle.pending_round = PendingRound.from_dict({"roll": 53})
	assert_eq(told.call(), before)


func test_one_who_asks_cannot_change_the_answer_of_the_next() -> void:
	assert_true(battles.stand_of(own).foes.is_read_only())
	assert_true(battles.fights(battle.id).is_read_only())


## The friend before a unit is the one who holds the cell ahead in its own file, and a front unit has none.
func test_the_friend_ahead_holds_the_cell_before_it() -> void:
	var side := Battle.side_of(battle, own)
	battle.side(side).units.append("behind")
	battle.ground.cells[own] = Battle.Cell.new(BattleCells.FRONT, 1)
	battle.ground.cells["behind"] = Battle.Cell.new(BattleCells.FRONT + 1, 1)
	assert_eq(battles.stand_of("behind").ahead, own)
	assert_eq(battles.stand_of(own).ahead, "")


func test_a_foes_tactic_is_told_once_the_lines_have_met() -> void:
	battle.conduct.tactics = {own: "turtle", foe: "charge"}
	battle.ground.joined_day = -1
	assert_eq(battles.stand_of(foe).tactic, "")
	assert_eq(battles.stand_of(own).tactic, "turtle", "the crown knows what its own do")
	DevMode.on = true
	assert_eq(battles.stand_of(foe).tactic, "charge", "DEV MODE shows the truth, though no step has been run")
	DevMode.on = false
	assert_eq(battles.stand_of(foe).tactic, "")
	battle.ground.joined_day = state.absolute_day()
	revision += 1
	assert_eq(battles.stand_of(foe).tactic, "charge")


## What every frame asks for is kept until the revision moves, and is then worked out anew.
func test_the_answers_of_every_frame_last_until_the_next_step() -> void:
	var stand := battles.stand_of(own)
	var fights := battles.fights(battle.id)
	assert_false(battles.crown_is_fighting())
	assert_true(is_same(battles.stand_of(own), stand))
	assert_true(is_same(battles.fights(battle.id), fights))
	battle.rounds = 1
	revision += 1
	assert_false(is_same(battles.stand_of(own), stand))
	assert_true(battles.crown_is_fighting())
	Battle.take_off(state, Battle.ids(state))
	revision += 1
	assert_null(battles.stand_of(own))
	assert_false(battles.is_on(battle.id))
	assert_eq(battles.fights(battle.id), [] as Array[LinePair])
	assert_false(battles.crown_is_fighting())


## A battle that joined another goes on under its own id.
func test_a_battle_that_joined_another_is_still_on() -> void:
	state.battle.merge_into(77, battle.id)
	assert_true(battles.is_on(77))
	assert_eq(battles.name_of(77), battles.name_of(battle.id))


func test_the_contact_names_both_forces_and_who_attacks() -> void:
	var contact := battles.contact(battle.id)
	assert_eq(contact.att, battle.att.units)
	assert_eq(contact.def, battle.def.units)
	assert_eq(contact.ours_attack, own in battle.att.units)
	assert_eq(contact.place, battles.name_of(battle.id))
	contact.att.append("another")
	assert_false("another" in battle.att.units, "the view holds a copy")
	assert_null(battles.contact(9999))


## To leave is asked for those of the units that stand in the first one's battle.
func test_the_price_of_leaving_counts_the_units_of_one_battle() -> void:
	assert_eq(battles.retreat_text([own, "elsewhere"], "free", "struck"),
		BattlePresentation._retreat_text(repo, state, battle, [own], "free", "struck"))


func test_without_a_reign_there_is_no_battle() -> void:
	var none := BattleAnswers.new(repo, func() -> GameState: return null)
	assert_null(none.stand_of(own))
	assert_eq(none.battle_of(own), -1)
	assert_eq(none.stance_of(own), "")
	assert_false(none.is_on(1))
	assert_false(none.crown_is_fighting())


## The kernel's own object answers for the reign that runs.
func test_the_kernel_answers_for_its_reign() -> void:
	var k := Kernel.new(SuiteData.repo())
	k.campaign_maker = SuiteData.campaign
	k.post(&"start_campaign", [44])
	k.step()
	var code: String = k.state.force.regiments.keys()[0]
	assert_eq(k.battles.battle_of(code), -1)
	k.post(&"fixture", [func(s: GameState) -> void:
		Battle.take_off(s, Battle.ids(s))
		s.battle.add_battle(Battle.from_dict({"id": 5, "att": {"units": [code]}, "def": {"units": []}}))])
	k.step()
	assert_eq(k.battles.battle_of(code), 5)
	assert_true(k.battles.is_on(5))


func test_whether_there_is_any_battle() -> void:
	assert_true(battles.has_any())
	state = GameState.new()
	assert_false(battles.has_any())
	state = null
	assert_false(battles.has_any(), "nor with no reign")
