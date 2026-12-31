extends GutTest
## What the day's supply hands on (SupplyToday): a regiment's use is asked once while its men stand.
const SuiteData := preload("res://tests/suite_data.gd")
const Personnel := preload("res://tests/kernel/personnel_helpers.gd")

var repo: DataRepository
var state: GameState
var code := ""


func before_each() -> void:
	repo = SuiteData.repo()
	state = SuiteData.campaign(repo, 42)
	for c: String in state.force.regiments:
		if ArmySystem.fit_count(repo, state, c) > 100 and not Units.is_naval(repo, c, state):
			code = c
			break


func test_a_use_is_kept_for_its_day_until_men_leave_or_join() -> void:
	var row := Units.row(repo, code, state)
	var today := SupplyToday.new()
	var full := ArmyStores.supply_use(repo, row, state)
	assert_eq(ArmyStores.use_today(repo, state, row, today), full)
	Personnel.replace(repo, state, code, 50)
	var fewer := ArmyStores.supply_use(repo, row, state)
	assert_lt(fewer, full)
	assert_eq(ArmyStores.use_today(repo, state, row, today), fewer, "no day of its own: nothing was kept")
	today.day = state.absolute_day()
	assert_eq(ArmyStores.use_today(repo, state, row, today), fewer)
	Personnel.replace(repo, state, code, 20)
	assert_eq(ArmyStores.use_today(repo, state, row, today), fewer, "kept while it is not told")
	today.men_moved()
	assert_eq(ArmyStores.use_today(repo, state, row, today), ArmyStores.supply_use(repo, row, state))


func test_the_deserters_of_a_day_are_no_longer_fed_after_it() -> void:
	var entry := Regiment.edit_of(state, code)
	entry.morale = 0
	entry.training = 0
	entry.supplies = 0
	var today := SupplyToday.new()
	today.day = state.absolute_day()
	for c: String in state.force.regiments:
		ArmyStores.use_today(repo, state, Units.row(repo, c, state), today)
	var before := ArmySystem.living_count(repo, state, code)
	for i in 10:
		Regiment.edit_of(state, code).desertion.desert_day = -1
		ArmyConduct.day_step(repo, state, today)
	assert_lt(ArmySystem.living_count(repo, state, code), before, "men ran")
	for c: String in state.force.regiments:
		var row := Units.row(repo, c, state)
		assert_eq(ArmyStores.use_today(repo, state, row, today), ArmyStores.supply_use(repo, row, state), c)


func test_the_supply_weight_alone_is_the_profiles() -> void:
	for table: Dictionary in [state.force.regiments, state.force.foes]:
		for c: String in table:
			assert_eq(MilitaryQuality.supply_milli(repo, state, c), int(MilitaryQuality.profile(repo, state, c)["supply_milli"]), c)
