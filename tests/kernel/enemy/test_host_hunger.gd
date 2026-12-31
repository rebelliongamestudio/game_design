extends GutTest
## What a host does as its food runs out (HostHunger; GAME_RULES.md, "The enemy"): the rungs, what each stops, the men
## it loses, when it goes home, and what it leaves in a town.

const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")

var repo: DataRepository
var s: GameState
var main := ""
var town := ""


func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.campaign(repo, 11)
	main = Play.host(repo, RaidHost.ROLE_MAIN)
	var depot := TownStores.depot(repo, s)
	for code: String in s.force.regiments.keys():
		Play.place(repo, s, code, Play.town_m(repo, depot), ArmySystem.ORDER_STANDBY)
	for row in repo.raid_hosts:
		if row.host_code == main:
			EnemyAi.spawn(repo, s, row)
	var camp := EnemyHost.home_m(repo, s, main)
	for t: String in TownStores.realm_towns(repo, s):
		if town == "" or MapCoords.dist2(Play.town_m(repo, t), camp) < MapCoords.dist2(Play.town_m(repo, town), camp):
			town = t
	s.tick = 20
	s.day = 5
	EnemyMuster._ensure_depots(repo, s)
	HostIntent.turn(repo, s, main, EnemyHost.MODE_ADVANCE, "test")
	s.force.host_to_write(main).aim(EnemyHost.KIND_TOWN, town)
	for code: String in EnemyHost.regiments_of(s, main):
		Play.place(repo, s, code, Play.town_m(repo, town) + Vector2i(15000, 0), ArmySystem.ORDER_STANDBY)


func __host() -> EnemyHost:
	return s.force.hosts[main]


func __mind() -> HostMind:
	return s.enemy.minds[main]


## Every column of `host` carries `days` days of food.
func __give(days: int, host := main) -> void:
	for code: String in EnemyHost.regiments_of(s, host):
		@warning_ignore("integer_division")
		Regiment.edit_of(s, code).supplies = (ArmyStores.supply_use(repo, Units.row(repo, code, s), s) * days + 29) / 30


## A day's meal with nothing on the road: the depot is empty.
func __hungry_days(days: int) -> void:
	for i in days:
		s.force.host_to_write(main).put_depot(0)
		s.enemy.mind_to_write(main)._owe_meal(s.absolute_day())
		EnemyHostMarch.eat_day(repo, s)
		s.day += 1
		if s.day > Calendar.DAYS_PER_TICK:
			s.day = 1
			s.tick += 1


func __men() -> int:
	return EnemyHost.regiments_of(s, main).reduce(func(sum: int, c: String) -> int: return sum + ArmySystem.living_count(repo, s, c), 0)


func test_the_rungs_go_down_at_once_and_up_with_days_to_spare() -> void:
	for row: Array in [[10, "", ""], [9, "", "forage"], [4, "forage", "half"], [0, "half", "none"], [0, "", "none"],
			[5, "half", "half"], [8, "half", "forage"], [12, "forage", "forage"], [13, "forage", ""], [20, "none", ""]]:
		assert_eq(HostHunger._rung_of(repo, row[0], row[1]), row[2], str(row))


func test_a_host_whose_food_stops_goes_down_the_rungs_and_home() -> void:
	var seen: Array[String] = []
	var days := 0
	var men := __men()
	while EnemyAi._should_retreat(repo, s, main) == "" and days < 90:
		__hungry_days(1)
		days += 1
		if not __host().hunger in seen:
			seen.append(__host().hunger)
	assert_eq(seen, EnemyHost.HUNGER, "every rung in its turn")
	assert_eq(EnemyAi._should_retreat(repo, s, main), EnemyAi.STARVED)
	assert_between(days, 25, 60, "days from the last wagon to its going home")
	assert_lt(__men(), men, "and men have run")
	gut.p("home after %d days, %d of %d men deserted, morale %d" % [days, men - __men(), men, ArmyStores.mean_morale(repo, s, main)])


func test_on_half_rations_it_eats_half_and_attacks_nobody() -> void:
	for province: String in repo.provinces:
		s.land.strip_to(province, 1000)   # nothing from the land
	__give(4)
	__hungry_days(1)
	assert_eq([__host().hunger, __host().is_weak()], ["half", true])
	var column: String = EnemyHost.regiments_of(s, main)[0]
	var before := s.force.foes[column].supplies
	var bite := ArmyStores.day_bite(ArmyStores.supply_use(repo, Units.row(repo, column, s), s), s.day)
	__hungry_days(1)
	@warning_ignore("integer_division")
	assert_eq(before - s.force.foes[column].supplies, (bite + 1) / 2)
	# one that nobody has sent to open the host's road for its wagons
	column = EnemyHost.regiments_of(s, main).filter(func(code: String) -> bool: return not HostErrands._of_day(repo, s, main).has(code))[0]
	Regiment.edit_of(s, column).order = ArmySystem.ORDER_MARCH
	EnemyAi.step_day(repo, s)
	assert_ne(s.force.foes[column].order, ArmySystem.ORDER_MARCH, "it halts where it is")
	s.force.host_to_write(main).aim("", "")
	assert_eq(Play.hosts_tell(s, EnemyAi._think.bind(repo, s, main)), [], "it stands, and does not go home for want of a target")
	assert_eq(__host().mode, EnemyHost.MODE_ADVANCE)
	assert_eq(s.force.hosts[main].target_id, "", "nor takes one")


func test_with_nothing_left_men_leave_by_the_crowns_own_rule() -> void:
	__give(0)
	var column := HostRoad.lead_of(repo, s, main)
	Regiment.edit_of(s, column).morale = 60
	var fit := ArmySystem.fit_count(repo, s, column)
	__hungry_days(1)
	@warning_ignore("integer_division")
	assert_eq(Desertion.total(s, column), fit * int(repo.bal("desert_permille_per_day")) / 1000)
	assert_eq(s.force.foes[column].morale, 60 - int(repo.bal("army_morale_starving_day")))


func test_seven_days_with_nothing_on_end_send_it_home_and_a_fed_one_starts_the_count_again() -> void:
	__give(0)
	__hungry_days(6)
	assert_eq([__mind().empty_days, EnemyAi._should_retreat(repo, s, main)], [6, ""])
	__give(3)
	__hungry_days(1)
	assert_eq(__mind().empty_days, 0)
	__give(0)
	__hungry_days(7)
	assert_eq(EnemyAi._should_retreat(repo, s, main), EnemyAi.STARVED)
	EnemyAi.step_day(repo, s)
	assert_eq(__host().mode, EnemyHost.MODE_RETREAT)


func test_one_that_starved_comes_again_as_a_beaten_one_does_and_well_fed() -> void:
	__give(0)
	__hungry_days(7)
	EnemyAi.step_day(repo, s)
	for code: String in EnemyHost.regiments_of(s, main):
		Play.place(repo, s, code, EnemyHost.home_m(repo, s, main), ArmySystem.ORDER_STANDBY)
	EnemyAi.step_day(repo, s)
	assert_eq([__host().mode, __mind().returns], [EnemyHost.MODE_ASSEMBLE, 1])
	assert_eq([__host().hunger, __mind().empty_days], ["", 0])


func test_a_foray_still_goes_home_with_under_three_days() -> void:
	var raiders := Play.host(repo, RaidHost.ROLE_RAIDER)
	__give(2, raiders)
	assert_true(EnemyAi._should_retreat(repo, s, raiders).begins_with("supplies for"))
	__give(2)
	assert_eq(EnemyAi._should_retreat(repo, s, main), "", "the main host has its rungs")


func test_a_hungry_host_still_reckons_with_a_road_when_it_chooses() -> void:
	var reach := EnemyTargets._supply_reach_days(repo, s, main)
	__give(1)
	assert_eq(EnemyTargets._supply_reach_days(repo, s, main), reach)


func __hold_the_town(stores: int) -> void:
	for code: String in EnemyHost.regiments_of(s, main):
		Play.place(repo, s, code, Play.town_m(repo, town), ArmySystem.ORDER_GARRISON)
	HostIntent.turn(repo, s, main, EnemyHost.MODE_HOLD, "test")
	var realm := Units.realm_of(repo, EnemyHost.regiments_of(s, main)[0], s)
	s.land.occupy(Occupation.make(town, realm, repo.resolve_realm("player_realm"), "", main, "", s.absolute_day(), {}))
	s.land.occupation_of(town).put_stores(stores)


func test_it_leaves_a_town_with_full_trains_and_burns_the_rest() -> void:
	var ours := TownStores.stock_of(s, town).crown
	__give(1)
	__hold_the_town(100000)
	HostIntent.turn(repo, s, main, EnemyHost.MODE_RETREAT, "test")
	HostSieges.settle_day(repo, s, [])
	assert_true(ArmyStores.least_days(repo, s, main) >= int(repo.bal("army_supply_max_days")) - 1)
	assert_false(s.land.occupation_of(town) != null)
	assert_eq(TownStores.stock_of(s, town).crown, ours, "nothing of theirs is left there")


func test_beaten_there_it_leaves_the_crown_the_stores() -> void:
	var ours := TownStores.stock_of(s, town).crown
	__hold_the_town(700)
	s.enemy.mind_to_write(main)._lost_field(s.absolute_day())
	HostIntent.turn(repo, s, main, EnemyHost.MODE_RETREAT, "test")
	HostSieges.settle_day(repo, s, [])
	assert_eq(TownStores.stock_of(s, town).crown, ours + 700)


func test_the_save_keeps_its_hunger_and_says_nothing_of_a_fed_one() -> void:
	assert_false(__host().to_dict().has("hunger"))
	s.force.host_to_write(main).go_hungry("none")
	s.enemy.mind_to_write(main)._count_empty(true)
	var back := SuiteData.reloaded(s)
	assert_eq([back.force.hosts[main].hunger, back.enemy.minds[main].empty_days], ["none", 1])
