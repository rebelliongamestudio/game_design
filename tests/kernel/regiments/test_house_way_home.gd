extends GutTest
## HouseWayHome (ECONOMY_SYSTEM.md §5.2): a house's regiment that an enemy stops on its way home.

const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")

var data: DataRepository
var s: GameState
var engine: TickEngine
var code := ""      # a regiment of Harrow's, sent home
var home := Vector2i.ZERO
var barrier := ""   # a Corwyn regiment, standing in its road
var keeper := ""    # another, at its home town: no way leads round it


func before_each() -> void:
	data = SuiteData.flat_ground(SuiteData.repo())
	for arm in data.arm_rules:
		data.arm_rules[arm].km_per_day = 100
	s = SuiteData.campaign(data, 44)
	engine = TickEngine.new(data)
	HouseLevies.ensure(data, s)
	for c: String in HouseMen.regiments_of(data, s, "Harrow"):
		if ArmySeats.seated_in(data, s, c) == "":
			code = c
			break
	home = HouseWayHome._home_m(data, s, code)
	var two: Array = []
	for c: String in s.force.army_roster.keys():
		var row: Unit = s.force.army_roster[c]
		if row.kingdom_code != data.resolve_realm("raider_realm") or s.force.foes.has(c):
			continue
		if two.size() < 2 and not row.is_naval and ArmySystem.living_count(data, s, c) > 0:
			two.append(c)
		else:
			s.force.drop_unit(c)
	barrier = two[0]
	keeper = two[1]
	__put(keeper, home + Vector2i(1000, 0))
	var capital := Play.town_m(data, data.kingdoms[data.resolve_realm("player_realm")].capital_burg)
	var start := home + Vector2i(Vector2(capital - home).normalized() * 90000.0)
	__put(barrier, start + Vector2i(Vector2(home - start).normalized() * 9000.0))
	Play.place(data, s, code, start, ArmySystem.ORDER_STANDBY)
	Regiment.edit_of(s, code).house_service.service = Regiment.Service.new(s.absolute_day())
	HouseLevies.send_home(data, s, "Harrow", [code], false)


## Stands a regiment no campaign moves at `at`: its row's place. It is an enemy under a truce
## (`let_go_until`), who bars a road and fights nobody.
func __put(c: String, at: Vector2i) -> void:
	var px := MapCoords.metres_to_pack(data, at)
	var row := s.force.army_roster[c].clone() as Unit
	row.x = px.x
	row.y = px.y
	s.force.army_roster = s.force.army_roster.duplicate()   # what is worked out from the roster is kept by the roster
	s.force.put_unit(c, row)
	s.force.put_foe(c, ArmySystem.starting_state(data, row, s))
	s.force.foes[c].tie.let_go_until = s.absolute_day() + 1000


func __gone(c: String) -> void:
	s.force.foes.erase(c)
	s.force.army_roster = s.force.army_roster.duplicate()
	s.force.drop_unit(c)


func _letters() -> Array:
	return s.post.missives.filter(func(m: Missive) -> bool: return m.kind == "cut_off")


func _days(n: int) -> void:
	for i in n:
		Play.day(engine, s, true)


func _dest() -> Vector2i:
	return Vector2i(int(s.force.regiments[code].dest_x_m), int(s.force.regiments[code].dest_y_m))


func _days_until(done: Callable, most: int) -> void:
	for i in most:
		if done.call():
			return
		_days(1)


func test_the_king_gets_one_letter_the_day_the_way_home_is_shut() -> void:
	_days_until(func() -> bool: return s.force.regiments[code].house_service.holds("cut_off"), 5)
	assert_eq(String(s.force.regiments[code].march.halted_by), barrier)
	assert_eq(_letters().size(), 1)
	var letter: Missive = _letters()[0]
	assert_eq(letter.day, int(s.force.regiments[code].house_service.cut_off), "the same day")
	assert_eq(String(letter.title["params"]["house"]), "Harrow")
	assert_eq(letter.subject.code, code, "the letter shows the regiment on the map")
	var said: Dictionary = letter.facts[0].told()["params"]
	assert_eq(String(said["regiment"]), code)
	assert_eq(said["foe"], ArmyAttack.name_of(data, s, barrier))
	assert_ne(str(said["place"]), "")
	_days(8)
	assert_eq(_letters().size(), 1, "one letter, however long it waits")


func test_with_an_enemy_at_its_home_it_waits_at_a_town_of_ours_until_he_is_gone() -> void:
	_days_until(func() -> bool: return s.force.regiments[code].house_service.holds("cut_off"), 5)
	_days_until(func() -> bool: return ArmySeats.camped_by(data, s, code) != "", 30)
	var town := ArmySeats.camped_by(data, s, code)
	assert_true(ArmySeats.holds(data, s, data.resolve_realm("player_realm"), town), "it waits at a town of ours: " + town)
	assert_ne(town, HouseLevies._home_town(data, s, code))
	assert_eq(String(_letters()[0].facts[0].told()["params"]["town"]), town, "the one the letter named")
	_days(3)
	assert_eq(ArmySeats.camped_by(data, s, code), town, "he still stands at its home: it stays")
	__gone(keeper)
	_days(1)
	assert_eq(String(s.force.regiments[code].order), ArmySystem.ORDER_MARCH, "he is gone from its home: it sets out")
	assert_eq(_dest(), home)
	_days_until(func() -> bool: return not s.force.regiments[code].house_service.holds("cut_off"), 30)
	assert_eq(ArmySeats.camped_by(data, s, code), HouseLevies._home_town(data, s, code), "it is home")
	assert_eq(_letters().size(), 1)


func test_a_regiment_cut_off_goes_round_the_enemy_in_its_road_and_gets_home() -> void:
	__gone(keeper)
	_days_until(func() -> bool: return s.force.regiments[code].house_service.holds("cut_off"), 5)
	assert_eq(String(s.force.regiments[code].march.halted_by), barrier)
	assert_eq(Msg.key_of(_letters()[0].facts[0].told()), "letter.cut_off.goes_round")
	var stood := Units.at_m(data, s, barrier)
	_days_until(func() -> bool: return not s.force.regiments[code].house_service.holds("cut_off"), 30)
	assert_eq(ArmySeats.camped_by(data, s, code), HouseLevies._home_town(data, s, code), "it is home")
	assert_eq(Units.at_m(data, s, barrier), stood, "and he has not moved")


func test_with_no_town_in_reach_it_stands_where_it_was_stopped() -> void:
	for town: String in TownStores.realm_towns(data, s):
		if town != HouseLevies._home_town(data, s, code):
			s.land.occupy(Occupation.from_dict({"town": town, "occupier": data.resolve_realm("raider_realm"), "cells": {}, "host": ""}))
	_days_until(func() -> bool: return s.force.regiments[code].house_service.holds("cut_off"), 5)
	assert_eq(Msg.key_of(_letters()[0].facts[0].told()), "letter.cut_off.waits_here")
	var here := Units.at_m(data, s, code)
	_days(3)
	assert_eq(Units.at_m(data, s, code), here)
	assert_ne(String(s.force.regiments[code].order), ArmySystem.ORDER_MARCH)


func test_a_regiment_that_fell_back_into_another_town_does_not_stay_as_its_garrison() -> void:
	var capital := data.kingdoms[data.resolve_realm("player_realm")].capital_burg
	Play.place(data, s, code, Play.town_m(data, capital), ArmySystem.ORDER_GARRISON)
	Regiment.edit_of(s, code).camp_town = capital
	s.land.seat_unit(capital, code)
	for mark: String in ["service", "going_home"]:
		Regiment.edit_of(s, code).house_service.unset(mark)
	assert_eq(ArmySeats.seated_in(data, s, code), capital)
	HouseLevies.defend_day(data, s)
	assert_eq(String(s.force.regiments[code].order), ArmySystem.ORDER_MARCH)
	assert_eq(_dest(), home)


func test_summoned_again_it_goes_on_home_until_an_order_of_the_kings_reaches_it() -> void:
	_days_until(func() -> bool: return s.force.regiments[code].house_service.holds("cut_off"), 5)
	Regiment.edit_of(s, code).house_service.service = Regiment.Service.new(s.absolute_day())
	ArmyRoute.forget_orders(Regiment.edit_of(s, code))   # as a summons does (HouseSummons)
	BattleSystem.forget_stance_orders(Regiment.edit_of(s, code))
	_days(1)
	assert_true(s.force.regiments[code].house_service.holds("cut_off"), "no order yet: it goes round the enemy still")
	Regiment.edit_of(s, code).order_id = s.post.next_courier_id
	_days(1)
	assert_false(s.force.regiments[code].house_service.holds("cut_off"), "the king leads it: it halts before an enemy again")


func test_a_garrison_in_its_road_fights_it_and_it_gets_home_all_the_same() -> void:
	__gone(keeper)
	s.force.foes.erase(barrier)   # a regiment in its quarters, not met yet
	_days(1)
	assert_true(s.force.foes.has(barrier), "seen, he is an enemy as any other")
	assert_true(Battle.of(s, code) != null and Battle.of(s, code) == Battle.of(s, barrier), "and the two fight")
	_days_until(func() -> bool: return ArmySeats.camped_by(data, s, code) == HouseLevies._home_town(data, s, code), 30)
	assert_eq(ArmySeats.camped_by(data, s, code), HouseLevies._home_town(data, s, code), "it is home")
