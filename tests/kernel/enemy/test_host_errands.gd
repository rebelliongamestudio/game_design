extends GutTest
## The columns a host sends about its food (HostErrands; GAME_RULES.md, "Supply, hunger and conduct"): the party that
## opens its road again, the foragers, and what they take off the land (HostHunger._forage_day).

const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")

var repo: DataRepository
var s: GameState
var main := ""
## The crown's second town from the main host's camp: the host stands before it.
var town := ""
## Regiments of the crown's by their men, the smallest first, all at the capital.
var ours: Array = []


func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.campaign(repo, 11)
	main = Play.host(repo, RaidHost.ROLE_MAIN)
	var far := Play.town_m(repo, TownStores.depot(repo, s))
	for code: String in s.force.regiments.keys():
		Play.place(repo, s, code, far, ArmySystem.ORDER_STANDBY)
	ours = Play.land_regiments(repo).filter(func(c: String) -> bool: return Units.can_fight(repo, s, c))
	ours.sort_custom(func(a: String, b: String) -> bool: return ArmySystem.fit_count(repo, s, a) < ArmySystem.fit_count(repo, s, b))
	for row in repo.raid_hosts:
		if row.host_code == main:
			EnemyAi.spawn(repo, s, row)
	var camp := EnemyHost.home_m(repo, s, main)
	var towns := TownStores.realm_towns(repo, s)
	towns.sort_custom(func(a: String, b: String) -> bool:
		return MapCoords.dist2(Play.town_m(repo, a), camp) < MapCoords.dist2(Play.town_m(repo, b), camp))
	town = towns[1]
	__date(20)
	EnemyMuster._ensure_depots(repo, s)
	HostIntent.turn(repo, s, main, EnemyHost.MODE_ADVANCE, "test")
	s.force.host_to_write(main).aim(EnemyHost.KIND_TOWN, town)
	for code: String in EnemyHost.regiments_of(s, main):
		Play.place(repo, s, code, Play.town_m(repo, town), ArmySystem.ORDER_STANDBY)


func __date(month: int) -> void:
	s.tick = month
	s.day = 5


## `count` regiments of the crown's on the host's road, half way, and the host knows of it.
func __cut_with(codes: Array) -> Vector2i:
	var leg := HostRoad._of(repo, s, main).camp_leg
	@warning_ignore("integer_division")
	var at := MapCoords.pack_to_metres(repo, leg[leg.size() / 2])
	for code: String in codes:
		Play.place(repo, s, code, at, ArmySystem.ORDER_STANDBY)
	EnemyHostMarch._bring_food(repo, s, main, HostRoad.blockers(repo, s))
	assert_not_null(s.enemy.minds[main].cut, "the road is cut")
	return at


func __hungry(rung: String) -> void:
	s.force.host_to_write(main).go_hungry(rung)


func test_with_an_open_road_and_food_nobody_goes() -> void:
	assert_eq(HostErrands._of_day(repo, s, main), {})


func test_it_sends_as_few_as_would_take_the_fight_and_never_the_column_its_wagons_go_to() -> void:
	var at := __cut_with([ours[0]])
	var party := HostErrands._road_party(repo, s, main)
	assert_gt(party.size(), 0)
	assert_true(EnemyAnswer._engages(repo, s, main, party, [ours[0]]))
	assert_false(EnemyAnswer._engages(repo, s, main, party.slice(0, -1), [ours[0]]), "one fewer would not do")
	assert_false(HostRoad.lead_of(repo, s, main) in party)
	EnemyAi.march_host(repo, s, main)
	for code in party:
		assert_eq([s.force.foes[code].order, Vector2i(s.force.foes[code].dest_x_m, s.force.foes[code].dest_y_m)], [ArmySystem.ORDER_MARCH, at], code)


func test_it_sends_nobody_against_an_army_it_would_not_fight() -> void:
	var army := ours.slice(-20)
	for code: String in army:
		Regiment.edit_of(s, code).morale = 100
		Regiment.edit_of(s, code).training = 100
	for code: String in EnemyHost.regiments_of(s, main):
		Regiment.edit_of(s, code).morale = 25
	__cut_with(army)
	assert_eq(HostErrands._road_party(repo, s, main), [] as Array[String])


func test_nobody_goes_on_half_rations_nor_against_men_in_a_town() -> void:
	__cut_with([ours[0]])
	__hungry("half")
	assert_eq(HostErrands._road_party(repo, s, main), [] as Array[String], "on half rations")
	__hungry("")
	assert_gt(HostErrands._road_party(repo, s, main).size(), 0)
	Play.place(repo, s, ours[0], Play.town_m(repo, TownStores.depot(repo, s)), ArmySystem.ORDER_GARRISON)
	assert_ne(ArmyGround.garrison_town(repo, s, ours[0]), "")
	assert_eq(HostErrands._road_party(repo, s, main), [] as Array[String], "behind the walls")


func test_a_fight_comes_before_the_road() -> void:
	repo.ai_doctrines["main"].engage_odds_permille = 1
	__cut_with([ours[0]])
	var gone: String = HostErrands._road_party(repo, s, main)[0]
	var field := Play.town_m(repo, town) + Vector2i(9000, 0)
	var fighter := HostRoad.lead_of(repo, s, main)
	Play.place(repo, s, fighter, field, ArmySystem.ORDER_STANDBY)
	Play.place(repo, s, ours[1], field + Vector2i(4000, 0), ArmySystem.ORDER_MARCH)
	assert_true(BattleContacts.start_battle(repo, s, ours[1], fighter, "", []))
	assert_true(EnemyAnswer._called(repo, s, main).has(gone), "the fight has room for it")
	EnemyAi.march_host(repo, s, main)
	assert_eq(Vector2i(s.force.foes[gone].dest_x_m, s.force.foes[gone].dest_y_m), s.battle.battles[0].at())


func test_no_second_party_goes_while_the_first_is_fighting_on_the_road() -> void:
	repo.ai_doctrines["main"].engage_odds_permille = 1
	var at := __cut_with([ours[0]])
	var gone: String = HostErrands._road_party(repo, s, main)[0]
	Play.place(repo, s, gone, at + Vector2i(1000, 0), ArmySystem.ORDER_STANDBY)
	assert_eq(HostErrands._road_party(repo, s, main), [gone] as Array[String])
	assert_true(BattleContacts.start_battle(repo, s, gone, ours[0], "", []))
	assert_eq(HostErrands._road_party(repo, s, main), [] as Array[String])


func test_half_of_what_it_can_spare_forages_in_the_next_province_and_stays_at_it() -> void:
	__hungry("forage")
	var free := EnemyAnswer._spared(repo, s, main)
	free.erase(HostRoad.lead_of(repo, s, main))
	free.sort()
	@warning_ignore("integer_division")
	var half: Array = free.slice(0, free.size() / 2)
	assert_gt(half.size(), 0)
	assert_eq(HostErrands._foragers(repo, s, main) as Array, half)
	var ground := HostErrands._foraging_ground(repo, s, main)
	EnemyAi.march_host(repo, s, main)
	for code: String in half:
		assert_eq(Vector2i(s.force.foes[code].dest_x_m, s.force.foes[code].dest_y_m), ground, code)
		Play.place(repo, s, code, ground, ArmySystem.ORDER_STANDBY)
	var province := ArmyTerrain.province_of(repo, s, Units.row(repo, half[0], s))
	assert_ne(province, ArmyTerrain.province_of(repo, s, Units.row(repo, HostRoad.lead_of(repo, s, main), s)))
	assert_eq(Forage.land_kind(repo, s, province), Forage.HOME, "it is the crown's")
	assert_eq(HostErrands._foragers(repo, s, main) as Array, half, "the same ones when they are there")
	EnemyAi.march_host(repo, s, main)
	assert_ne(s.force.foes[half[0]].order, ArmySystem.ORDER_MARCH, "and they stay")
	__hungry("")
	EnemyAi.march_host(repo, s, main)
	assert_eq(s.force.foes[half[0]].order, ArmySystem.ORDER_MARCH, "fed again, they come back")


func test_the_besiegers_who_keep_the_town_do_not_forage() -> void:
	HostIntent.turn(repo, s, main, EnemyHost.MODE_SIEGE, "test")
	s.force.host_to_write(main).aim(EnemyHost.KIND_TOWN, town)
	__hungry("forage")
	var keepers := EnemyAnswer._keepers(repo, s, main, town, ArmySystem.live_regiments(repo, s, main))
	for code in HostErrands._foragers(repo, s, main):
		assert_false(code in keepers, code)


## Per mille of a month's food that the land gives a host standing in two provinces.
func __share_of_a_month(month: int) -> int:
	__date(month)
	s.day = 1
	SuiteData.grow_again(s)
	__hungry("forage")
	var ground := HostErrands._foraging_ground(repo, s, main)
	for code in HostErrands._foragers(repo, s, main):
		Play.place(repo, s, code, ground, ArmySystem.ORDER_STANDBY)
	var got := 0
	for day in range(1, 31):
		s.day = day
		for code: String in EnemyHost.regiments_of(s, main):
			Regiment.edit_of(s, code).supplies = 0
		s.enemy.mind_to_write(main)._owe_meal(s.absolute_day())
		HostHunger._forage_day(repo, s)
		for code: String in EnemyHost.regiments_of(s, main):
			got += s.force.foes[code].supplies
	@warning_ignore("integer_division")
	return got * 1000 / HostDepots.need_of(repo, s, main, 30)


func test_the_land_feeds_part_of_it_in_summer_and_little_in_winter() -> void:
	var summer := __share_of_a_month(17)
	assert_eq(Calendar.season_of_day(s.absolute_day()), "summer")
	var winter := __share_of_a_month(23)
	assert_eq(Calendar.season_of_day(s.absolute_day()), "winter")
	gut.p("the land gives %d per mille in summer, %d in winter" % [summer, winter])
	assert_between(summer, 250, 700)
	assert_lt(winter, 200)


func test_what_they_take_leaves_the_land_the_poorer_and_its_manors_raided() -> void:
	__hungry("forage")
	var lead := HostRoad.lead_of(repo, s, main)
	var province := ArmyTerrain.province_of(repo, s, Units.row(repo, lead, s))
	Regiment.edit_of(s, lead).supplies = 0
	s.land.strip_to(province, int(repo.bal("forage_hazard_strip_permille")) - 1)
	for day in 10:
		s.day += 1
		s.enemy.mind_to_write(main)._owe_meal(s.absolute_day())
		HostHunger._forage_day(repo, s)
	assert_gt(s.force.foes[lead].supplies, 0)
	assert_gt(Forage.stripped(s, province), int(repo.bal("forage_hazard_strip_permille")) - 1)
	assert_true(Hazards.is_active(s, ArmyConduct._HAZARD_PREFIX + province))


func test_wasted_land_feeds_nobody() -> void:
	__hungry("forage")
	for province: String in repo.provinces:
		s.land.strip_to(province, 1000)
	var before := s.force.foes.values().map(func(column: Regiment) -> int: return column.supplies)
	s.enemy.mind_to_write(main)._owe_meal(s.absolute_day())
	HostHunger._forage_day(repo, s)
	assert_eq(s.force.foes.values().map(func(column: Regiment) -> int: return column.supplies), before)
