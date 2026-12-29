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


func __step(day: int) -> Array:
	@warning_ignore("integer_division")
	s.tick = 1 + (day - 1) / Calendar.DAYS_PER_TICK
	s.day = 1 + (day - 1) % Calendar.DAYS_PER_TICK
	return EnemyAi.step_day(repo, s)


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
	assert_true(HostDepots.is_ready(repo, s, raiders), "and need none to set out")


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
	HostDepots.stock_up(repo, s, main)
	assert_eq([__carried(), s.ai_hosts[main].units], [100, 0])
	assert_true(HostMind.regiments_of(s, main).all(func(c: String) -> bool: return s.foes[c].supplies > 0))


func test_it_stays_while_the_depot_holds_too_little_and_the_reserve_with_it() -> void:
	HostMind.edit_of(s, main).put_depot(HostDepots.need_of(repo, s, main, int(repo.bal("host_set_out_days")) - 2))
	__step(__appear(main))
	__step(__appear(reserve))
	assert_eq([__mode(), __mode(reserve)], [HostMind.MODE_ASSEMBLE, HostMind.MODE_ASSEMBLE])
	HostDepots.settle_month(repo, s)
	__step(__appear(reserve) + 1)
	assert_eq(__mode(), HostMind.MODE_ADVANCE)


func test_its_realm_brings_a_share_each_month_until_it_is_full() -> void:
	HostMind.edit_of(s, main).put_depot(0)
	HostDepots.settle_month(repo, s)
	assert_eq(s.ai_hosts[main].units, HostDepots.need_of(repo, s, main, int(repo.bal("host_depot_refill_days"))))
	for month in 6:
		HostDepots.settle_month(repo, s)
	var full := HostDepots.need_of(repo, s, main, repo.ai_doctrines["main"].depot_days)
	assert_eq(s.ai_hosts[main].units, full)
	HostMind.edit_of(s, main).put_depot(full + 50)
	HostDepots.settle_month(repo, s)
	assert_eq(s.ai_hosts[main].units, full + 50, "a host that shrank loses no food by it")


func test_an_old_save_in_mid_war_gets_a_full_depot() -> void:
	__step(__appear(main))
	var saved := s.to_dict()
	(saved["ai_hosts"][main] as Dictionary).erase("units")
	s = GameState.from_dict(saved)
	assert_eq(s.ai_hosts[main].units, -1)
	__step(__appear(main) + 1)
	assert_eq(s.ai_hosts[main].units, HostDepots.need_of(repo, s, main, repo.ai_doctrines["main"].depot_days))
	assert_eq(GameState.from_dict(s.to_dict()).ai_hosts[main].units, s.ai_hosts[main].units)


func test_a_host_with_nobody_left_needs_nothing_and_does_not_set_out() -> void:
	for code: String in HostMind.regiments_of(s, main):
		s.foes.erase(code)
	assert_eq([HostDepots.need_of(repo, s, main, 30), HostDepots.days_left(repo, s, main)], [0, 0])
	assert_false(HostDepots.is_ready(repo, s, main))
