extends GutTest
## The depot at an invading host's camp (HostDepots; GAME_RULES.md, "Supply, hunger and conduct"): what it holds, what
## its realm brings, that a host sets out on it and not without it.

const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")

var repo: DataRepository
var s: GameState
var main := ""
var reserve := ""


func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.campaign(repo, 11)
	main = Play.host(repo, RaidHost.ROLE_MAIN)
	reserve = Play.host(repo, RaidHost.ROLE_RESERVE)
	for code: String in s.regiments.keys():
		Play.place(repo, s, code, Play.town_m(repo, TownStores.depot(repo, s)), ArmySystem.ORDER_STANDBY)
	for row in repo.raid_hosts:
		if row.host_code in [main, reserve]:
			EnemyAi.spawn(repo, s, row)
	__step(__appear(main) - 5)


func __step(day: int) -> Array[HostNews]:
	@warning_ignore("integer_division")
	s.tick = 1 + (day - 1) / Calendar.DAYS_PER_TICK
	s.day = 1 + (day - 1) % Calendar.DAYS_PER_TICK
	return Play.hosts_tell(s, EnemyAi.step_day.bind(repo, s))


func __appear(host: String) -> int:
	return HostMind.row_of(repo, s, host).appear_day


func __mode(host := main) -> String:
	return s.ai_hosts[host].mode


## What the live columns of the main host carry, each no more than it would start a campaign with.
func __set_supplies(units: int) -> void:
	for code: String in HostMind.regiments_of(s, main):
		Regiment.edit_of(s, code).supplies = units


func __carried() -> int:
	return HostMind.regiments_of(s, main).reduce(func(sum: int, c: String) -> int: return sum + s.foes[c].supplies, 0)


func test_a_host_at_its_camp_has_a_full_depot_of_its_own() -> void:
	for host in [main, reserve]:
		assert_eq(s.ai_hosts[host].units, HostDepots.need_of(repo, s, host, repo.ai_doctrines["main"].depot_days))
		assert_almost_eq(HostDepots.days_left(repo, s, host), repo.ai_doctrines["main"].depot_days, 1)
	var before := s.ai_hosts[main].units
	__step(__appear(main) - 1)
	assert_eq(s.ai_hosts[main].units, before, "its realm feeds it there")


func test_the_raiders_have_no_depot_and_the_save_says_nothing_of_it() -> void:
	var raiders := Play.host(repo, RaidHost.ROLE_RAIDER)
	assert_true(s.ai_hosts.has(raiders))
	assert_eq(s.ai_hosts[raiders].units, -1)
	assert_false(s.ai_hosts[raiders].to_dict().has("units"))
	assert_true(EnemyMuster.is_ready(repo, s, raiders), "and need none to set out")


func test_what_it_sets_out_with_comes_from_the_depot() -> void:
	__set_supplies(0)
	var held := s.ai_hosts[main].units
	__step(__appear(main))
	assert_eq(__mode(), HostMind.MODE_ADVANCE)
	assert_gt(__carried(), 0)
	assert_eq(held - s.ai_hosts[main].units, __carried())
	assert_true(ArmyStores.least_days(repo, s, main) >= int(repo.bal("army_start_supply_days")) - 1)


func test_a_depot_that_holds_too_little_for_all_gives_each_its_part_and_no_more_than_it_has() -> void:
	__set_supplies(0)
	HostMind.edit_of(s, main).put_depot(100)
	EnemyMuster.stock_up(repo, s, main)
	assert_eq([__carried(), s.ai_hosts[main].units], [100, 0])
	assert_true(HostMind.regiments_of(s, main).all(func(c: String) -> bool: return s.foes[c].supplies > 0))


func test_it_stays_while_the_depot_holds_too_little_and_the_reserve_with_it() -> void:
	HostMind.edit_of(s, main).put_depot(HostDepots.need_of(repo, s, main, int(repo.bal("host_set_out_days")) - 2))
	__step(__appear(main))
	__step(__appear(reserve))
	assert_eq([__mode(), __mode(reserve)], [HostMind.MODE_ASSEMBLE, HostMind.MODE_ASSEMBLE])
	EnemyMuster.fill_depots(repo, s)
	__step(__appear(reserve) + 1)
	assert_eq(__mode(), HostMind.MODE_ADVANCE)


func test_its_realm_brings_a_share_each_month_until_it_is_full() -> void:
	HostMind.edit_of(s, main).put_depot(0)
	EnemyMuster.fill_depots(repo, s)
	assert_eq(s.ai_hosts[main].units, HostDepots.need_of(repo, s, main, int(repo.bal("host_depot_refill_days"))))
	for month in 6:
		EnemyMuster.fill_depots(repo, s)
	var full := HostDepots.need_of(repo, s, main, repo.ai_doctrines["main"].depot_days)
	assert_eq(s.ai_hosts[main].units, full)
	HostMind.edit_of(s, main).put_depot(full + 50)
	EnemyMuster.fill_depots(repo, s)
	assert_eq(s.ai_hosts[main].units, full + 50, "a host that shrank loses no food by it")


func test_an_old_save_in_mid_war_gets_a_full_depot() -> void:
	__step(__appear(main))
	var saved := s.to_dict()
	(saved["ai_hosts"][main] as Dictionary).erase("units")
	s = SuiteData.load_save(repo, saved)
	assert_eq(s.ai_hosts[main].units, -1)
	__step(__appear(main) + 1)
	assert_eq(s.ai_hosts[main].units, HostDepots.need_of(repo, s, main, repo.ai_doctrines["main"].depot_days))
	assert_eq(SuiteData.reloaded(s).ai_hosts[main].units, s.ai_hosts[main].units)


func test_a_host_with_nobody_left_needs_nothing_and_does_not_set_out() -> void:
	for code: String in HostMind.regiments_of(s, main):
		s.foes.erase(code)
	assert_eq([HostDepots.need_of(repo, s, main, 30), HostDepots.days_left(repo, s, main)], [0, 0])
	assert_false(EnemyMuster.is_ready(repo, s, main))


# --- the guard at the camp -------------------------------------------------------

func __guard(host := main) -> String:
	return EnemyGarrison.key_of(host, EnemyGarrison.CAMP)


func test_the_least_of_its_columns_guards_the_camp_when_it_sets_out() -> void:
	var all := HostMind.regiments_of(s, main)
	var least: String = Play.by_size(repo, all, true)[0]
	__step(__appear(main))
	assert_eq(HostMind.regiments_of(s, __guard()), [least])
	assert_eq(HostMind.regiments_of(s, main).size(), all.size() - 1)
	assert_true(HostMind.guards_camp(s, __guard()))
	__step(__appear(main) + 40)
	assert_eq(__mode(__guard()), HostMind.MODE_ASSEMBLE, "it never sets out")
	assert_true(MapCoords.within_m(s.foes[least].at(), HostMind.home_m(repo, s, main), int(repo.bal("army_spread_reach_m"))))


func test_a_host_of_one_column_leaves_nobody_and_a_foray_neither() -> void:
	for code: String in HostMind.regiments_of(s, main).slice(1):
		s.foes.erase(code)
	__step(__appear(main))
	assert_eq(__mode(), HostMind.MODE_ADVANCE)
	assert_false(s.ai_hosts.has(__guard()))
	assert_false(s.ai_hosts.has(__guard(Play.host(repo, RaidHost.ROLE_RAIDER))))


func test_the_guard_is_no_part_of_the_war_the_story_counts() -> void:
	__step(__appear(main))
	assert_eq(HostMind.hosts_in(repo, s, RaidHost.ROLE_MAIN), [main] as Array[String])
	for code: String in HostMind.regiments_of(s, main):
		s.foes.erase(code)
	assert_true(WarBeats.gone(repo, s, main), "the war is over though the guard still stands")
	HostMind.edit_of(s, __guard()).lost_field(s.absolute_day())
	assert_false(EnemyAi.beaten(repo, s, RaidHost.ROLE_MAIN), "a beaten guard is no beaten host")


func test_the_guard_is_its_host_s_own_column_again_when_that_is_home() -> void:
	var all := HostMind.regiments_of(s, main)
	__step(__appear(main))
	HostIntent.turn(repo, s, main, HostMind.MODE_RETREAT, "test")
	var events := __step(__appear(main) + 1)
	assert_true(events.any(func(e: HostNews) -> bool: return e.host == main and e is HostNews.Turn and (e as HostNews.Turn).mode == HostMind.MODE_ASSEMBLE),
		"it comes home, and the day goes on past the guard it had")
	assert_eq(HostMind.regiments_of(s, main), all)
	assert_false(s.ai_hosts.has(__guard()))


# --- a burned depot --------------------------------------------------------------

func test_a_burnt_depot_gets_nothing_for_its_days_and_the_host_waits_for_it() -> void:
	assert_gt(HostDepots.burn(s, main), 0)
	assert_eq([s.ai_hosts[main].units, s.ai_hosts[main].burnt_day], [0, s.absolute_day()])
	var burnt := s.absolute_day()
	var free := burnt + int(repo.bal("host_depot_burnt_days"))
	var told := HostDepots.sets_out_on(repo, s, main)
	assert_gt(told, free)
	var ready := -1
	while ready < 0 and s.absolute_day() < burnt + 400:
		if s.day == Calendar.DAYS_PER_TICK:
			EnemyMuster.fill_depots(repo, s)
			if s.absolute_day() < free:
				assert_eq(s.ai_hosts[main].units, 0, "nothing comes on day %d" % s.absolute_day())
		__step(s.absolute_day() + 1)
		if __mode() == HostMind.MODE_ADVANCE:
			ready = s.absolute_day()
	assert_eq(ready, told, "it sets out on the day that was foretold")


func test_the_save_says_of_a_fire_only_after_one() -> void:
	assert_false(s.ai_hosts[main].to_dict().has("burnt_day"))
	HostDepots.burn(s, main)
	assert_eq(SuiteData.reloaded(s).ai_hosts[main].burnt_day, s.absolute_day())
