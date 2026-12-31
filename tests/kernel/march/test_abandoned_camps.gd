extends GutTest
## The camps left standing (AbandonedCamps; GAME_RULES.md, "Camps"): who leaves one, who lives in it next,
## when it falls, who sees it, and its place in the save.

const SuiteData := preload("res://tests/suite_data.gd")

var repo: DataRepository
var s: GameState
var code := ""
var other := ""
var field := Vector2i.ZERO


func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.campaign(repo, 3)
	s.force.foes.clear()
	SuiteData.clear_hosts(s)
	s.day = 1
	var land: Array[String] = []
	for r: Unit in Units.regiments_of(repo, repo.resolve_realm("player_realm"), s):
		if not r.is_naval and Regiment.militia_town_of(s, r.regiment_code) == "":
			land.append(r.regiment_code)
	code = land[0]
	other = land[1]
	field = __field()
	__put(code, field)
	__put(other, field + Vector2i(40000, 0))


## A place far from every town, on ground that takes a camp for some way round.
func __field() -> Vector2i:
	var centre := Units.at_m(repo, s, code)
	for ring in range(2, 60):
		for step in 24:
			var at := centre + Vector2i((Vector2.from_angle(TAU * step / 24.0) * ring * 5000.0).round())
			var px := MapCoords.metres_to_pack(repo, at)
			if MapEconomy.contains_land(repo, px) and not repo.burgs.values().any(func(b: Burg) -> bool:
					return b.at.distance_to(px) < 6.0) and not [0, 1500, 2000, 2500].any(func(off: int) -> bool:
					return CampSystem._too_steep(repo, at + Vector2i(off, 0)) or CampSystem._too_steep(repo, at - Vector2i(off, 0))):
				return at
	fail_test("no such place")
	return centre


func __put(unit: String, at: Vector2i) -> void:
	var e := Regiment.edit_of(s, unit)
	e.x_m = at.x
	e.y_m = at.y
	e.dest_x_m = at.x
	e.dest_y_m = at.y
	e.order = ArmySystem.ORDER_GARRISON
	e.camp_town = ""
	e.camp_state = null
	for town: String in s.land.seated.keys():
		if s.land.town(town).seat == unit:
			s.land.seat_unit(town, "")


func __encamp(unit: String, phase := CampSystem.CAMPED, progress := CampSystem.WHOLE) -> void:
	var camp := Regiment.edit_of(s, unit).camp_part()
	camp.phase = phase
	camp.build_progress = progress
	camp.site = Regiment.Site.new(s.force.regiments[unit].at())
	camp.last_updated_day = s.absolute_day() - 1


func __evening() -> void:
	CampSystem.finish_day(repo, s, s.absolute_day())
	s.day += 1


func __places() -> Array:
	return s.march.abandoned_camps.map(func(camp: AbandonedCamp) -> Vector2i: return camp.at())


# --- Who leaves one --------------------------------------------------------------------

func test_a_march_leaves_the_camp_standing_and_the_men_go_at_once() -> void:
	__encamp(code)
	ArmyRoute.set_march_m(repo, s, code, field + Vector2i(30000, 0))
	assert_eq(__places(), [field])
	assert_eq(s.march.abandoned_camps[0].left_day, s.absolute_day())
	assert_eq(CampSystem.standing(s.force.regiments[code]), 0)
	assert_true(CampSystem.can_march(s, code, s.absolute_day()))
	assert_null(s.force.regiments[code].march.departure)


func test_an_unfinished_camp_leaves_nothing_and_holds_nobody() -> void:
	__encamp(code, CampSystem.BUILDING, 600)
	ArmyRoute.set_march_m(repo, s, code, field + Vector2i(30000, 0))
	assert_eq(__places(), [])
	assert_true(CampSystem.can_march(s, code, s.absolute_day()))


func test_one_told_to_take_it_down_takes_it_down_before_it_marches() -> void:
	__encamp(code)
	CampSystem.strike(s, code, false)
	ArmyRoute.set_march_m(repo, s, code, field + Vector2i(30000, 0))
	assert_false(CampSystem.can_march(s, code, s.absolute_day()))
	for i in 5:
		CampSystem.work_substep(repo, s, 10)
	assert_true(CampSystem.can_march(s, code, s.absolute_day()))
	assert_eq(__places(), [], "that is what taking it down is for")


func test_the_enemy_leaves_his_standing_too() -> void:
	var foe := String(ArmySystem.host_units(repo, s, repo.raid_hosts[0])[0])
	s.force.put_foe(foe, s.force.regiments[code])
	s.force.regiments.erase(code)
	var camp := Regiment.edit_of(s, foe).camp_part()
	camp.phase = CampSystem.CAMPED
	camp.site = Regiment.Site.new(field)
	CampSystem.aim_with_camp_gate(repo, s, foe, field + Vector2i(30000, 0))
	assert_eq(__places(), [field])


func test_a_regiment_that_is_gone_from_its_camp_leaves_it_behind() -> void:
	__encamp(code)
	Regiment.edit_of(s, code).x_m += 9000
	__encamp(other)
	Regiment.edit_of(s, other).tie.captured = true
	var second: Vector2i = s.force.regiments[other].at()
	__evening()
	assert_eq(__places(), [field, second], "driven out of it, or with nobody left")


# --- Who lives in it next ------------------------------------------------------------------

func test_whoever_halts_there_lives_in_it_that_evening() -> void:
	AbandonedCamps._leave(s, field)
	__put(code, field + Vector2i(2000, 0))
	Regiment.edit_of(s, code).march.moved_day = s.absolute_day()
	var training: int = s.force.regiments[code].training
	__evening()
	assert_true(CampSystem.lives_in(s.force.regiments[code]))
	assert_eq(CampSystem.defence_factor(repo, s, code), 1200)
	assert_eq(__places(), [])
	for i in 9:
		__evening()
		ArmyTraining.camp_day(repo, s)
	assert_eq(s.force.regiments[code].training, training, "his own ten days begin anew")
	__evening()
	ArmyTraining.camp_day(repo, s)
	assert_eq(s.force.regiments[code].training, training + 1)


func test_the_enemy_lives_in_ours() -> void:
	AbandonedCamps._leave(s, field)
	var foe := String(ArmySystem.host_units(repo, s, repo.raid_hosts[0])[0])
	assert_true(AbandonedCamps._near(repo, s, field))
	s.force.put_foe(foe, s.force.regiments[code].clone() as Regiment)
	s.force.regiments.erase(code)
	assert_eq(AbandonedCamps._move_in(repo, s, [foe]), [foe] as Array[String])


func test_the_nearest_of_two_has_it_and_the_other_counts_his_own_days() -> void:
	AbandonedCamps._leave(s, field)
	__put(code, field + Vector2i(2000, 0))
	__put(other, field - Vector2i(1500, 0))
	__evening()
	assert_true(CampSystem.lives_in(s.force.regiments[other]))
	assert_eq(s.force.regiments[code].camp_state.phase, CampSystem.NONE)


func test_who_does_not_move_in() -> void:
	AbandonedCamps._leave(s, field)
	__put(code, field + Vector2i(2300, 0))
	__evening()
	assert_eq(__places(), [field], "too far off")
	__put(code, field)
	Regiment.edit_of(s, code).order = ArmySystem.ORDER_MARCH
	__evening()
	assert_eq(__places(), [field], "on the march")
	Regiment.edit_of(s, code).order = ArmySystem.ORDER_GARRISON
	s.battle.add_battle(Battle.from_dict({"id": 1, "att": {"units": ["foe"]}, "def": {"units": [code]}}))
	__evening()
	assert_eq(__places(), [field], "in a battle")
	Battle.take_off(s, Battle.ids(s))
	__encamp(code)
	__evening()
	assert_eq(__places(), [field], "with a camp of his own")


# --- Its end, the crown's knowledge of it, the save --------------------------------------------

func test_it_falls_sixty_days_after_it_was_left() -> void:
	assert_eq(int(repo.bal("army_camp_abandoned_days")), 60)
	assert_eq(s.absolute_day(), 1)
	AbandonedCamps._leave(s, field)
	__put(code, field + Vector2i(50000, 0))
	s.tick = 2
	s.day = Calendar.DAYS_PER_TICK
	AbandonedCamps._fall(repo, s)
	assert_eq(s.absolute_day() - s.march.abandoned_camps[0].left_day, 59)
	assert_eq(__places(), [field])
	s.tick = 3
	s.day = 1
	AbandonedCamps._fall(repo, s)
	assert_eq(__places(), [])


func test_a_camp_left_twice_on_one_spot_is_one_camp() -> void:
	AbandonedCamps._leave(s, field)
	s.day += 5
	AbandonedCamps._leave(s, field)
	assert_eq(s.march.abandoned_camps.size(), 1)
	assert_eq(s.march.abandoned_camps[0].left_day, s.absolute_day())


func test_the_crown_knows_of_those_on_its_land_and_in_its_sight() -> void:
	var realm := repo.resolve_realm("player_realm")
	AbandonedCamps._leave(s, field)
	var abroad := Vector2i.ZERO
	for town: String in repo.burgs:
		var province := repo.province_of_burg(town)
		if s.land.realm_of(province) != realm:
			abroad = MapCoords.pack_to_metres(repo, repo.burgs[town].at)
			if not Sight.View.of(repo, s).sees(abroad):
				break
	AbandonedCamps._leave(s, abroad)
	assert_eq(Sight.abandoned_camps(repo, s).has(abroad), false)
	__put(code, abroad)
	assert_true(Sight.abandoned_camps(repo, s).has(abroad), "a regiment of ours beside it")


func test_the_save_keeps_them() -> void:
	AbandonedCamps._leave(s, field)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	var back := SuiteData.load_save(repo, saved)
	assert_eq(StateRecord.save_list(back.march.abandoned_camps), StateRecord.save_list(s.march.abandoned_camps))
