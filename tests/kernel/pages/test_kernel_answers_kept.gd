extends GutTest
## KernelAnswers, the base of `kernel.units` and the others: when what was laid out is made anew
## (docs/architecture/KERNEL_INTERFACE.md §6.1).

const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")


class Counted extends KernelAnswers:
	var made := 0

	func ask() -> Array[int]:
		return _once(&"ask", func() -> Array[int]:
			made += 1
			return [made] as Array[int])


var state := GameState.new()
var revision := 1


func after_each() -> void:
	DevMode.on = false


func test_an_answer_is_kept_until_something_it_rests_on_moves() -> void:
	var of := Counted.new(null, func() -> GameState: return state, func() -> int: return revision)
	of.ask()
	of.ask()
	assert_eq(of.made, 1, "the same step, the same answer")
	assert_true(of.ask().is_read_only(), "which nobody who asks can change")
	revision += 1
	of.ask()
	assert_eq(of.made, 2, "the kernel stepped")
	state = GameState.new()
	of.ask()
	assert_eq(of.made, 3, "another state")
	DevMode.on = true
	of.ask()
	of.ask()
	assert_eq(of.made, 4, "DEV MODE was switched while the clock stood")


func test_nothing_is_kept_for_a_state_no_kernel_steps() -> void:
	var of := Counted.new(null, func() -> GameState: return state)
	of.ask()
	of.ask()
	assert_eq(of.made, 2)


## A day is worked out over several frames, and the revision moves only at its end. Meanwhile the kept answers
## still name a unit that has left the roster (TownMilitia.stand_down); who asks about it is told of no unit.
func test_a_unit_that_left_the_roster_part_way_through_a_day_is_no_unit() -> void:
	var repo := SuiteData.repo()
	repo.balance["player_sight_km"] = 12.0
	state = SuiteData.campaign(repo, 11)
	var land := Play.land_regiments(repo)
	var own := String(land[0])
	var foe: String = state.foes.keys()[0]
	var at := EnemyHost.home_m(repo, state, state.foes[foe].host)
	Play.place(repo, state, own, at, ArmySystem.ORDER_STANDBY)
	Play.place(repo, state, String(land[1]), at, ArmySystem.ORDER_STANDBY)
	Play.place(repo, state, foe, at, ArmySystem.ORDER_STANDBY)
	Sight.update(repo, state)
	var state_fn := func() -> GameState: return state
	var revision_fn := func() -> int: return revision
	var sight := SightAnswers.new(repo, state_fn, revision_fn)
	var units := UnitAnswers.new(repo, state_fn, revision_fn, sight)
	var later := UnitAnswers.new(repo, state_fn, revision_fn, sight)
	var named: Array[String] = []
	for sign in units.signs():
		named.append(sign.code)
	assert_true(own in named and foe in named)
	for code: String in [own, foe]:
		for id: String in UnitRoster.cohort_ids_of(state, code):
			state.military_cohorts.erase(id)
		MilitaryIndex.removed(state)
		state.military_rosters.erase(code)
		state.army_roster.erase(code)
		state.regiments.erase(code)
		state.foes.erase(code)
	var left := named.filter(func(code: String) -> bool: return not code in [own, foe])
	var ranked := units.largest_first(named)
	assert_eq(ranked.size(), left.size(), "the counters make way for those there are")
	assert_false(own in ranked or foe in ranked)
	assert_eq(later.signs().size(), left.size(), "the signs, first asked for now")
	assert_true(sight.ghosts().all(func(ghost: Sight.Ghost) -> bool: return ghost.key != foe), "the ghosts, first asked for now")
	for code: String in [own, foe]:
		assert_false(units.has(code))
		assert_null(units.sign_of(code))
		assert_eq([units.position_of(code), units.order_of(code), units.facing_of(code), units.heading_of(code),
			units.day_march_m(code), units.road_of(code).size(), units.commander_of(code), units.has_fit(code)],
			[Vector2.ZERO, ArmySystem.ORDER_STANDBY, Vector2.ZERO, Vector2.ZERO, 0, 0, "", false], code)
		assert_true(units.has_fallen(code))
		assert_eq([sight.reckoned_men(code), sight.men_drawn(code)], [0, 0], code)
		units.destination_of(code)
		units.day_walk_of(code)
