extends GutTest
## A unit that leaves a battle is told of on the bus, once, with what the battle's own news says of it (UnitLeft).
const SuiteData := preload("res://tests/suite_data.gd")
const BattleScenario := preload("res://tests/fixtures/battle_scenario.gd")
const People := preload("res://tests/fixtures/military_people.gd")

var repo: DataRepository
var state: GameState


func before_each() -> void:
	repo = SuiteData.open_country(SuiteData.repo())
	state = BattleScenario.contact(repo, 10)
	BattleDay.prepare_day(repo, state)
	assert_eq(state.battle.battles.size(), 1)


## A broken unit with nowhere to run is out of the battle where it stands: the battle has one side left, and ends.
func test_each_is_told_of_once_as_the_battles_own_news_has_it() -> void:
	var battle := Battle.edit_of(state, state.battle.battles[0].id)
	var place := battle.at()
	for code: String in battle.att.units:
		battle.flight.broken[code] = true
		assert_true(People.move(repo, state, code, "fit", "dead", MilitaryRoster.fit(state, code), "nobody is left:" + code).is_ok())
	var step := BattleSystem.step_battle(repo, state, battle.id)
	assert_true(step.is_ok())
	var wrote := {}
	for event in step.events:
		for gone in event.leavers():
			wrote[gone.code] = [event.battle_id, gone.side, gone.why]
	assert_gt(wrote.size(), 0, "somebody left")
	for told: Array[UnitLeft] in [EnemyListener._units_left(state), CouncilListener._of_battles(state).left]:
		assert_eq(told.size(), wrote.size(), "each once")
		for gone in told:
			assert_eq([gone.battle_id, gone.side, gone.why], wrote.get(gone.code), gone.code)
			assert_eq(Vector2i(gone.place_x_m, gone.place_y_m), place)
	assert_eq(EnemyListener._units_left(state).size(), 0, "read, and gone")


## The raids' inbox holds one day's news, whether or not a host stands in the land.
func test_a_day_without_hosts_empties_the_raids_inbox_too() -> void:
	NewsBus.post(repo, state, UnitLeft._of(state.battle.battles[0], BattleNews.Leaver.new("x", "att", "rout")))
	SuiteData.clear_hosts(state)
	assert_eq(RaidSystem.settle_day(repo, state), [])
	assert_eq(EnemyListener._units_left(state).size(), 0)
