extends GutTest
## The road an enemy host eats by (HostRoad; GAME_RULES.md, "Supply, hunger and conduct"): what it brings and what that
## costs the depot, who cuts it and where, and what a town it took feeds.

const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")

var repo: DataRepository
var s: GameState
var main := ""
## The crown's town nearest to the main host's camp, before which the host stands, and the next one on.
var town := ""
var beyond := ""
## A regiment of the crown's, far from everybody at first.
var ours := ""


func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.campaign(repo, 11)
	main = Play.host(repo, RaidHost.ROLE_MAIN)
	__clear_the_land()
	for row in repo.raid_hosts:
		if row.host_code == main:
			EnemyAi.spawn(repo, s, row)
	var camp := EnemyHost.home_m(repo, s, main)
	var towns := TownStores.realm_towns(repo, s)
	towns.sort_custom(func(a: String, b: String) -> bool:
		return MapCoords.dist2(Play.town_m(repo, a), camp) < MapCoords.dist2(Play.town_m(repo, b), camp))
	town = towns[0]
	beyond = towns[1]
	s.tick = 20
	s.day = 5
	EnemyMuster._ensure_depots(repo, s)
	HostIntent.turn(repo, s, main, EnemyHost.MODE_ADVANCE, "test")
	__stand_at(Play.town_m(repo, town))


## Every regiment of the crown's at the capital, but `ours` farther off than any road goes.
func __clear_the_land() -> void:
	var far := Play.town_m(repo, TownStores.depot(repo, s))
	ours = Play.land_regiments(repo)[0]
	for code: String in s.force.regiments.keys():
		Play.place(repo, s, code, far, ArmySystem.ORDER_STANDBY)


func __stand_at(at: Vector2i) -> void:
	for code: String in EnemyHost.regiments_of(s, main):
		Play.place(repo, s, code, at, ArmySystem.ORDER_STANDBY)


func __road() -> HostRoad:
	return HostRoad._of(repo, s, main)


## A day's bread and its eating.
func __day() -> void:
	s.enemy.mind_to_write(main)._owe_meal(s.absolute_day())
	EnemyHostMarch.eat_day(repo, s)
	if s.day < Calendar.DAYS_PER_TICK:
		s.day += 1
	else:
		s.day = 1
		s.tick += 1


func __days_in_hand() -> int:
	return ArmyStores.least_days(repo, s, main)


## A point `metres` away from the middle of `leg`, square to it.
func __beside(leg: PackedVector2Array, metres: int) -> Vector2i:
	@warning_ignore("integer_division")
	var i := leg.size() / 2
	var along := (leg[i] - leg[i - 1]).normalized()
	var at := (leg[i] + leg[i - 1]) / 2.0
	for turn: float in [1.0, -1.0]:
		var out := MapCoords.pack_to_metres(repo, at) + Vector2i((along.orthogonal() * turn * metres).round())
		var nearest := INF
		for k in range(1, leg.size()):
			var here := MapCoords.metres_to_pack(repo, out)
			nearest = minf(nearest, Geometry2D.get_closest_point_to_segment(here, leg[k - 1], leg[k]).distance_to(here))
		if absf(nearest * MapCoords.metres_per_pack_px(repo) - metres) < 200.0:
			return out
	fail_test("the road winds too much there")
	return Vector2i.ZERO


func __take(taken: String, stores: int, holder := main) -> void:
	s.land.occupy(Occupation.make(taken, EnemyHost.row_of(repo, s, main).role, repo.resolve_realm("player_realm"),
		"", holder, "", s.absolute_day(), {}))
	s.land.occupation_of(taken).put_stores(stores)


func test_an_open_road_feeds_it_and_the_depot_pays_the_loss_on_the_way() -> void:
	assert_null(__road().cut, "nobody of the crown's is near it")
	var held := s.force.hosts[main].units
	var days := __days_in_hand()
	for i in 10:
		__day()
	assert_true(__days_in_hand() >= days, "it eats what comes and not what it carries")
	assert_gt(held - s.force.hosts[main].units, HostDepots.need_of(repo, s, main, 10))


func test_a_hungry_host_fills_its_trains_again_behind_an_open_road() -> void:
	for code: String in EnemyHost.regiments_of(s, main):
		@warning_ignore("integer_division")
		Regiment.edit_of(s, code).supplies /= 2   # so much that it does not go hungry (HostHunger)
	var days := __days_in_hand()
	for i in 10:
		__day()
	assert_between(__days_in_hand(), days + 1, days + 3, "a fifth of a day's food more than it eats, each day")


func test_a_regiment_within_five_km_of_the_road_cuts_it() -> void:
	var leg := __road().camp_leg
	var reach := int(repo.bal("supply_cut_reach_m"))
	Play.place(repo, s, ours, __beside(leg, reach - 300), ArmySystem.ORDER_STANDBY)
	assert_eq([__road().cut.unit, __road().cut_leg], [ours, HostRoad.CAMP])
	var held := s.force.hosts[main].units
	__day()
	assert_eq(s.enemy.minds[main].cut.by, ours)
	assert_eq(s.force.hosts[main].units, held, "the depot sends nothing")
	assert_eq(SuiteData.reloaded(s).enemy.minds[main].cut.at(), s.enemy.minds[main].cut.at(), "the save keeps it")
	Play.place(repo, s, ours, __beside(leg, reach + 300), ArmySystem.ORDER_STANDBY)
	__day()
	assert_null(s.enemy.minds[main].cut)
	assert_false(s.enemy.minds[main].to_dict().has("cut"))


func test_a_town_its_militia_and_men_who_cannot_fight_cut_nothing() -> void:
	Play.place(repo, s, ours, __beside(__road().camp_leg, 500), ArmySystem.ORDER_STANDBY)
	Regiment.edit_of(s, ours).tie.captured = true
	assert_null(__road().cut)
	Regiment.edit_of(s, ours).tie.captured = false
	Regiment.edit_of(s, ours).militia_town = town
	assert_null(__road().cut)
	Regiment.edit_of(s, ours).militia_town = ""
	assert_not_null(__road().cut)


func test_the_garrison_of_the_town_it_lies_before_does_not_cut_its_road() -> void:
	Play.place(repo, s, ours, Play.town_m(repo, town), ArmySystem.ORDER_GARRISON)
	assert_not_null(__road().cut, "on its march past, the garrison stands by its road")
	for mode: String in [EnemyHost.MODE_DEPLOYING, EnemyHost.MODE_SIEGE]:
		HostIntent.turn(repo, s, main, mode, "test")
		s.force.host_to_write(main).aim(EnemyHost.KIND_TOWN, town)
		assert_null(__road().cut, mode)


func test_a_town_it_took_feeds_it_behind_a_cut_road_until_it_is_empty() -> void:
	Play.place(repo, s, ours, __beside(__road().camp_leg, 1000), ArmySystem.ORDER_STANDBY)
	__take(town, HostDepots.need_of(repo, s, main, 5))
	assert_eq([__road().cut_leg, __road().town], [HostRoad.CAMP, town])
	var days := __days_in_hand()
	for i in 4:
		__day()
	assert_true(__days_in_hand() >= days - 1)
	for i in 6:
		__day()
	assert_eq(s.land.occupation_of(town).stores, 0)
	assert_lt(__days_in_hand(), days - 2, "then it eats what it carries")


func test_a_cut_behind_the_town_it_left_stops_the_towns_wagons_too() -> void:
	var garrison := EnemyGarrison._key_of(main, town)
	EnemyRoll.raise(s, garrison, EnemyHost.make(EnemyHost.MODE_HOLD, EnemyHost.KIND_TOWN, town, s.absolute_day(), main))
	__take(town, 5000, garrison)
	__stand_at(Play.town_m(repo, beyond))
	var road := __road()
	assert_null(road.cut)
	assert_eq(road.town_leg[-1], MapCoords.metres_to_pack(repo, Play.town_m(repo, beyond)))
	Play.place(repo, s, ours, __beside(road.town_leg, 1000), ArmySystem.ORDER_STANDBY)
	assert_eq(__road().cut_leg, HostRoad.TOWN)
	__day()
	assert_eq(s.land.occupation_of(town).stores, 5000)


func test_a_host_in_its_own_towns_camps_is_not_cut_off_from_its_stores() -> void:
	__take(town, 5000)
	__stand_at(Play.town_m(repo, town) + Vector2i(6000, 0))
	assert_true(SiegeGround.at_town(repo, s, __road().lead, town), "it camps by the town")
	Play.place(repo, s, ours, Play.town_m(repo, town) + Vector2i(3000, 0), ArmySystem.ORDER_STANDBY)
	assert_eq(__road().cut_leg, HostRoad.CAMP, "nothing comes from the camp")
	__day()
	assert_lt(s.land.occupation_of(town).stores, 5000)


func test_the_town_pays_first_and_the_depot_the_rest() -> void:
	__take(town, 7)
	var held := s.force.hosts[main].units
	__day()
	assert_eq(s.land.occupation_of(town).stores, 0)
	assert_lt(s.force.hosts[main].units, held)


func test_a_garrison_it_left_eats_by_the_road_to_its_town() -> void:
	var garrison := EnemyGarrison._key_of(main, town)
	var stays: String = EnemyHost.regiments_of(s, main)[0]
	EnemyRoll.raise(s, garrison, EnemyHost.make(EnemyHost.MODE_HOLD, EnemyHost.KIND_TOWN, town, s.absolute_day(), main))
	Regiment.edit_of(s, stays).host = garrison
	__take(town, 300, garrison)
	s.enemy.mind_to_write(garrison)._owe_meal(s.absolute_day())
	var held := s.force.hosts[main].units
	EnemyHostMarch.eat_day(repo, s)
	assert_lt(s.land.occupation_of(town).stores, 300)
	assert_eq(s.force.hosts[main].units, held, "while the town has food the depot sends it none")
	assert_eq(__road().town, town, "and the host's own road goes through the town it left")


func test_a_column_far_from_the_host_eats_what_it_carries() -> void:
	var apart: String = EnemyHost.regiments_of(s, main).filter(func(c: String) -> bool: return c != HostRoad.lead_of(repo, s, main))[0]
	Play.shift(s, apart, Vector2i(int(repo.bal("host_ration_reach_m")) + 1000, 0))
	var before := s.force.foes[apart].supplies
	__day()
	assert_lt(s.force.foes[apart].supplies, before)


func test_a_foray_has_no_road_and_a_host_at_its_camp_none_either() -> void:
	var raiders := Play.host(repo, RaidHost.ROLE_RAIDER)
	HostIntent.turn(repo, s, raiders, EnemyHost.MODE_ADVANCE, "test")
	assert_null(HostRoad._of(repo, s, raiders))
	HostIntent.turn(repo, s, main, EnemyHost.MODE_ASSEMBLE, "test")
	assert_null(__road())


func test_a_host_home_for_good_is_fed_there() -> void:
	HostIntent.turn(repo, s, main, EnemyHost.MODE_WITHDRAW, "test")
	__stand_at(EnemyHost.home_m(repo, s, main))
	var days := __days_in_hand()
	for i in 5:
		__day()
	assert_true(__days_in_hand() >= days)
