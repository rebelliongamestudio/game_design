extends GutTest
## The invasion's main host, beaten or short of food, goes home, gathers and comes again, so many times as its
## doctrine says (EnemyMuster, `comes_again` in data/battle/ai_doctrines.csv; GAME_RULES.md, "The enemy").

const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")

var repo: DataRepository
var s: GameState
var main := ""
var reserve := ""
var doctrine: AiDoctrine


func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.campaign(repo, 11)
	main = Play.host(repo, RaidHost.ROLE_MAIN)
	reserve = Play.host(repo, RaidHost.ROLE_RESERVE)
	doctrine = repo.ai_doctrines[RaidHost.ROLE_MAIN]
	for code: String in s.force.regiments.keys():
		Play.place(repo, s, code, Play.town_m(repo, TownStores.depot(repo, s)), ArmySystem.ORDER_STANDBY)
	for row in repo.raid_hosts:
		if row.host_code in [main, reserve]:
			EnemyAi.spawn(repo, s, row)


func _at_day(day: int) -> void:
	@warning_ignore("integer_division")
	s.tick = 1 + (day - 1) / Calendar.DAYS_PER_TICK
	s.day = 1 + (day - 1) % Calendar.DAYS_PER_TICK
	assert_eq(s.absolute_day(), day)


func _step(day: int) -> Array:
	_at_day(day)
	return Play.hosts_tell(s, EnemyAi.step_day.bind(repo, s))


func _mode(host := main) -> String:
	return s.force.hosts[host].mode


func _appear(host: String) -> int:
	return EnemyHost.row_of(repo, s, host).appear_day


func _put_home(host := main) -> void:
	for code: String in EnemyHost.regiments_of(s, host):
		Play.place(repo, s, code, EnemyHost.home_m(repo, s, host), ArmySystem.ORDER_STANDBY)


## Over the border on `day`, beaten there, and home the day after; the day it is home.
func _out_and_beaten(day: int) -> int:
	_step(day)
	assert_eq(_mode(), EnemyHost.MODE_ADVANCE, "it sets out on day %d" % day)
	s.enemy.mind_to_write(main)._lost_field(day)
	_step(day + 1)
	assert_eq(_mode(), EnemyHost.MODE_RETREAT)
	_put_home()
	_step(day + 2)
	return day + 2


func test_a_beaten_main_host_comes_again_twice_and_no_more() -> void:
	var out := _appear(main)
	for times: int in doctrine.comes_again:
		var home := _out_and_beaten(out)
		assert_eq([_mode(), s.enemy.minds[main].returns], [EnemyHost.MODE_ASSEMBLE, times + 1])
		out = home + doctrine.muster_days
		_step(out - 1)
		assert_eq(_mode(), EnemyHost.MODE_ASSEMBLE, "a season at its camp")
	_out_and_beaten(out)
	assert_eq(_mode(), EnemyHost.MODE_RETREAT, "that was the last time")
	_step(out + 2 + 2 * doctrine.muster_days)
	assert_eq(_mode(), EnemyHost.MODE_RETREAT)


func test_it_comes_again_with_full_stores_its_dead_missing_and_its_defeat_behind_it() -> void:
	var first := EnemyHost.regiments_of(s, main)[0] as String
	var fit := ArmySystem.fit_count(repo, s, first)
	var home := _out_and_beaten(_appear(main))
	for code: String in EnemyHost.regiments_of(s, main):
		Regiment.edit_of(s, code).supplies = 0
	_step(home + doctrine.muster_days)
	assert_eq(_mode(), EnemyHost.MODE_ADVANCE)
	assert_gt(ArmyStores.least_days(repo, s, main), int(repo.bal("ai_retreat_supply_days")))
	assert_eq(EnemyAi._should_retreat(repo, s, main), "")
	assert_eq(ArmySystem.fit_count(repo, s, first), fit, "nobody joins it at the camp")


## A beaten host needs heart too, and only one that has been out or was beaten regains it at the camp.
func test_it_takes_heart_at_its_camp_and_does_not_set_out_without() -> void:
	var column: String = EnemyHost.regiments_of(s, main)[0]
	var before := s.force.foes[column].morale
	_step(_appear(main) - 1)
	assert_eq(s.force.foes[column].morale, before)
	var home := _out_and_beaten(_appear(main))
	for code: String in EnemyHost.regiments_of(s, main):
		Regiment.edit_of(s, code).morale = doctrine.muster_morale - 3
	_step(home + doctrine.muster_days)
	assert_eq(_mode(), EnemyHost.MODE_ASSEMBLE, "its season is out, its heart is not back")
	assert_eq(s.force.foes[column].morale, doctrine.muster_morale - 3 + int(repo.bal("muster_morale_day")))
	_step(home + doctrine.muster_days + 1)
	_step(home + doctrine.muster_days + 2)
	assert_eq(_mode(), EnemyHost.MODE_ADVANCE)


func test_one_that_found_nothing_worth_taking_stays_at_home() -> void:
	_step(_appear(main))
	HostIntent.turn(repo, s, main, EnemyHost.MODE_WITHDRAW, "test")
	_put_home()
	_step(_appear(main) + 1)
	_step(_appear(main) + 2 * doctrine.muster_days)
	assert_eq([_mode(), s.enemy.minds[main].returns], [EnemyHost.MODE_WITHDRAW, 0])


## A king who strikes the camp first wins the season, and the rear host waits with it.
func test_beaten_in_its_camp_it_gathers_anew_and_the_reserve_waits() -> void:
	var beaten := _appear(main) - 10
	_at_day(beaten)
	s.enemy.mind_to_write(main)._lost_field(beaten)
	EnemyAi.step_day(repo, s)
	assert_eq([_mode(), s.enemy.minds[main].returns], [EnemyHost.MODE_ASSEMBLE, 0])
	assert_eq(EnemyHost.sets_out_on(repo, s, main), beaten + doctrine.muster_days)
	assert_eq(EnemyHost.sets_out_on(repo, s, reserve), beaten + doctrine.muster_days)
	_step(_appear(reserve))
	assert_eq([_mode(), _mode(reserve)], [EnemyHost.MODE_ASSEMBLE, EnemyHost.MODE_ASSEMBLE])
	WarBeats.settle_day(repo, s)
	assert_eq(s.court.event_state.told_of(main), -1, "nobody has crossed yet")
	_step(beaten + doctrine.muster_days)
	assert_eq(_mode(), EnemyHost.MODE_ADVANCE)
	_step(beaten + doctrine.muster_days + 1)
	assert_eq(_mode(reserve), EnemyHost.MODE_ADVANCE)


func test_a_rumour_tells_of_it_a_week_before_it_comes_again() -> void:
	var home := _out_and_beaten(_appear(main))
	var lead := int(repo.bal("raid_rumour_lead_days"))
	HostIntent.turn(repo, s, reserve, EnemyHost.MODE_WITHDRAW, "test")
	_at_day(home + doctrine.muster_days - lead - 1)
	assert_eq(Sight.rumoured_host(repo, s), "")
	_at_day(home + doctrine.muster_days - lead)
	assert_eq(Sight.rumoured_host(repo, s), main)
	_at_day(home + doctrine.muster_days - lead + 1)
	assert_eq(Sight.rumoured_host(repo, s), "")


## The council hears how the war went while the host gathers at home, as it does of one that is home for good.
func test_the_aftermath_does_not_wait_for_a_host_that_gathers() -> void:
	_step(_appear(main))
	s.force.host_to_write(reserve).keep_home("a test")
	WarBeats.settle_day(repo, s)
	assert_eq(s.court.event_state.told_of(main), _appear(main))
	s.enemy.mind_to_write(main)._lost_field(_appear(main))
	_step(_appear(main) + 1)
	_put_home()
	_step(_appear(main) + 2)
	assert_eq(_mode(), EnemyHost.MODE_ASSEMBLE)
	assert_true(WarBeats._gone(repo, s, main))
	assert_true(EnemyAi.beaten(repo, s, RaidHost.ROLE_MAIN), "and it is known to have been beaten")
	_at_day(_appear(main) + Calendar.DAYS_PER_TICK)
	WarBeats.settle_day(repo, s)
	assert_eq(s.court.event_state._told_the_end_of(main), s.absolute_day())


func test_a_garrison_that_comes_home_joins_the_host_only_at_the_camp() -> void:
	_step(_appear(main))
	var garrison := EnemyGarrison._key_of(main, "a town")
	var column: String = EnemyHost.regiments_of(s, main)[0]
	EnemyRoll.raise(s, garrison, EnemyHost.make(EnemyHost.MODE_RETREAT, "", "", s.absolute_day(), main))
	Regiment.edit_of(s, column).host = garrison
	_put_home(garrison)
	_step(_appear(main) + 1)
	assert_true(s.force.hosts.has(garrison), "its host is in the field")
	HostIntent.turn(repo, s, main, EnemyHost.MODE_RETREAT, "test")
	_put_home()
	_step(_appear(main) + 2)
	_step(_appear(main) + 3)
	assert_false(s.force.hosts.has(garrison))
	assert_true(column in EnemyHost.regiments_of(s, main))


func test_the_count_is_saved() -> void:
	_out_and_beaten(_appear(main))
	assert_eq(SuiteData.reloaded(s).enemy.minds[main].returns, 1)
	assert_false(s.enemy.minds[reserve].to_dict().has("returns"), "left out while it is none")
