extends GutTest
## A regiment's camp (CampSystem; GAME_RULES.md, "Camps"): the days of rest and what breaks them, how a
## camp goes up and comes down, where none can stand, what it gives, and that a march waits for it.

const SuiteData := preload("res://tests/suite_data.gd")
const STEPS := 10

var repo: DataRepository
var s: GameState
var code := ""


func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.campaign(repo, 3)
	s.foes.clear()
	s.ai_hosts.clear()
	s.day = 1
	for r: Unit in Units.regiments_of(repo, repo.resolve_realm("player_realm"), s):
		if not r.is_naval and Regiment.militia_town_of(s, r.regiment_code) == "":
			code = r.regiment_code
			break
	__put(code, __field())


## A place in the open field that takes a camp, far from every town.
func __field(steep := false, from_towns_m := 6000.0) -> Vector2i:
	var centre := Units.at_m(repo, s, code)
	for ring in range(2, 60):
		for step in 24:
			var at := centre + Vector2i((Vector2.from_angle(TAU * step / 24.0) * ring * 5000.0).round())
			var px := MapCoords.metres_to_pack(repo, at)
			if not MapEconomy.contains_land(repo, px) or __town_near(px, from_towns_m):
				continue
			if CampSystem.too_steep(repo, at) == steep:
				return at
	fail_test("no such place")
	return centre


func __town_near(px: Vector2, metres: float) -> bool:
	var reach := maxf(metres / MapCoords.metres_per_pack_px(repo), 6.0)
	return repo.burgs.values().any(func(b: Burg) -> bool: return b.at.distance_to(px) < reach)


func __put(unit: String, at: Vector2i) -> void:
	var e := Regiment.edit_of(s, unit)
	e.x_m = at.x
	e.y_m = at.y
	e.dest_x_m = at.x
	e.dest_y_m = at.y
	e.order = ArmySystem.ORDER_GARRISON
	e.camp_town = ""
	e.camp_state = null
	for town: String in s.town_seat.keys():
		if s.town_seat[town] == unit:
			s.town_seat.erase(town)


func __encamp(progress := CampSystem.WHOLE, phase := CampSystem.CAMPED) -> void:
	var camp := Regiment.edit_of(s, code).camp_part()
	camp.phase = phase
	camp.build_progress = progress
	camp.site = Regiment.Site.new(s.regiments[code].at())
	camp.last_updated_day = s.absolute_day() - 1


func __camp() -> Regiment.Camp:
	return s.regiments[code].camp_state


func __steps(n: int) -> Array[CampSystem.Unpitched]:
	var out: Array[CampSystem.Unpitched] = []
	for i in n:
		out.append_array(CampSystem.work_substep(repo, s, STEPS))
	return out


## The camps' share of one whole day.
func __day() -> void:
	__steps(STEPS)
	CampSystem.finish_day(repo, s, s.absolute_day())
	ArmyTraining.camp_day(repo, s)
	s.day += 1


func __fight() -> void:
	s.battles.append(Battle.from_dict({"id": 1, "att": ["foe"], "def": [code]}))


func __foe_at(at: Vector2i) -> String:
	var foe := String(ArmySystem.host_units(repo, s, repo.raid_hosts[0])[0])
	s.foes[foe] = ArmySystem.starting_state(repo, Units.row(repo, foe))
	__put_foe(foe, at)
	return foe


func __put_foe(foe: String, at: Vector2i) -> void:
	var e := Regiment.edit_of(s, foe)
	e.x_m = at.x
	e.y_m = at.y
	e.order = ArmySystem.ORDER_STANDBY


# --- The days of rest -------------------------------------------------------------

func test_seven_days_of_rest_and_half_a_day_of_work_make_a_camp() -> void:
	assert_eq(int(repo.bal("army_camp_idle_days")), 7)
	for i in 6:
		__day()
		assert_eq(__camp().phase, CampSystem.NONE)
		assert_eq(__camp().idle_days, i + 1)
	__day()
	assert_eq(__camp().phase, CampSystem.BUILDING, "at the seventh day's end it begins")
	__steps(4)
	assert_eq(CampSystem.standing(s.regiments[code]), 800)
	__steps(1)
	assert_true(CampSystem.lives_in(s.regiments[code]), "half of the next day's steps")


func test_a_day_is_counted_once() -> void:
	CampSystem.finish_day(repo, s, s.absolute_day())
	CampSystem.finish_day(repo, s, s.absolute_day())
	assert_eq(__camp().idle_days, 1)


func test_a_march_begins_the_count_anew() -> void:
	for i in 3:
		__day()
	Regiment.edit_of(s, code).order = ArmySystem.ORDER_MARCH
	__day()
	assert_eq(__camp().idle_days, 0)
	Regiment.edit_of(s, code).order = ArmySystem.ORDER_GARRISON
	Regiment.edit_of(s, code).march.moved_day = s.absolute_day()
	__day()
	assert_eq(__camp().idle_days, 0, "nor is the day on which it halted a day of rest")
	__day()
	assert_eq(__camp().idle_days, 1)


func test_a_battle_begins_the_count_anew_though_it_is_over_by_evening() -> void:
	for i in 3:
		__day()
	__fight()
	__steps(1)
	s.battles.clear()
	__steps(STEPS - 1)
	CampSystem.finish_day(repo, s, s.absolute_day())
	assert_eq(__camp().idle_days, 0)


func test_an_order_carried_out_begins_the_count_anew() -> void:
	for i in 3:
		__day()
	CourierArrivals.deliver_local(repo, s, code, CourierOrder.new("ARMY_GARRISON"))
	assert_eq(__camp().idle_days, 0)
	__day()
	assert_eq(__camp().idle_days, 1, "an order that no courier brought leaves the rest of the day")
	CampSystem.stir(s, code, true)
	__day()
	assert_eq(__camp().idle_days, 0, "a courier's comes as the day ends")


func test_an_enemy_in_sight_stops_the_count_and_leaves_a_camp_standing() -> void:
	var here: Vector2i = s.regiments[code].at()
	var sight := roundi(repo.bal("battle_sight_km") * 1000.0)
	for i in 3:
		__day()
	var foe := __foe_at(here + Vector2i(sight - 100, 0))
	__day()
	assert_eq(__camp().idle_days, 0)
	__put_foe(foe, here + Vector2i(sight + 100, 0))
	__day()
	assert_eq(__camp().idle_days, 1, "beyond that he disturbs nobody")
	__encamp()
	__put_foe(foe, here + Vector2i(sight - 100, 0))
	__day()
	assert_true(CampSystem.lives_in(s.regiments[code]))


func test_the_enemys_regiments_keep_the_same_rule() -> void:
	var foe := __foe_at(s.regiments[code].at() + Vector2i(roundi(repo.bal("battle_sight_km") * 1000.0) + 5000, 0))
	__put_foe(foe, __field(false, repo.bal("army_spread_reach_m") * 1.5))
	assert_false(CampSystem.is_quartered(repo, s, foe), "premise: no town near it")
	s.regiments.clear()
	for i in 7:
		__day()
	assert_eq(s.foes[foe].camp_state.phase, CampSystem.BUILDING)


func test_a_besieger_goes_into_camp_after_two_days_with_the_garrison_in_sight() -> void:
	assert_eq(int(repo.bal("army_camp_siege_idle_days")), 2)
	var siege := Siege.new()
	siege.units = [code]
	siege.town = String(repo.burgs.keys()[0])
	s.sieges["s1"] = siege
	__foe_at(s.regiments[code].at() + Vector2i(500, 0))
	__day()
	CampSystem.stir(s, code, true)
	assert_eq(__camp().idle_days, 1, "an order of the siege does not break its rest")
	__day()
	assert_eq(__camp().phase, CampSystem.BUILDING)


# --- Where none can stand -----------------------------------------------------------

func test_no_camp_on_steep_ground_by_itself_or_by_order() -> void:
	__put(code, __field(true))
	for i in 9:
		__day()
	assert_eq(__camp().phase, CampSystem.NONE)
	assert_eq(Msg.key_of(CampOrders.pitch_refusal(repo, s, code)), "order.refused.camp_too_steep")


func test_a_mountain_takes_no_camp_however_flat_the_grid_says_it_is() -> void:
	var at := s.regiments[code].at()
	assert_false(CampSystem.too_steep(repo, at))
	repo.army_camp_blocked[ArmyTerrain.terrain_at(repo, MapCoords.metres_to_pack(repo, at))] = true
	assert_true(CampSystem.too_steep(repo, at))


func test_a_regiment_at_a_town_has_no_camp_and_loses_one_there() -> void:
	var quartered := ""
	for r: Unit in Units.regiments_of(repo, repo.resolve_realm("player_realm"), s):
		if not r.is_naval and ArmyGround.garrison_town(repo, s, r.regiment_code) != "":
			quartered = r.regiment_code
			break
	assert_ne(quartered, "", "premise")
	code = quartered
	for i in 9:
		__day()
	assert_eq(__camp().phase, CampSystem.NONE)
	assert_eq(Msg.key_of(CampOrders.pitch_refusal(repo, s, code)), "order.refused.camp_at_town")
	__encamp()
	__day()
	assert_eq(__camp().phase, CampSystem.NONE, "a town has taken it in")


func test_a_camp_that_cannot_go_up_where_the_march_ended_is_told_once() -> void:
	__put(code, __field(true))
	CampSystem.pitch(s, code, false)
	var failed := __steps(3)
	assert_eq(failed.size(), 1)
	assert_eq(failed[0].regiment, code)
	assert_eq(Msg.key_of(failed[0].why), "order.refused.camp_too_steep")
	assert_eq(__camp().phase, CampSystem.NONE)
	var letter := OrderLetters.no_camp(repo, s, failed[0])
	assert_eq(Msg.key_of(letter.title), "letter.title.no_camp")


# --- Up and down ----------------------------------------------------------------------

func test_what_stands_is_what_protects() -> void:
	CampSystem.pitch(s, code, false)
	assert_eq(CampSystem.defence_factor(repo, s, code), 1000)
	__steps(2)
	assert_eq(CampSystem.defence_factor(repo, s, code), 1080, "two fifths of 200")
	__steps(3)
	assert_eq(CampSystem.defence_factor(repo, s, code), 1200)
	CampSystem.strike(s, code, false)
	__steps(1)
	assert_eq(CampSystem.defence_factor(repo, s, code), 1160)
	Regiment.edit_of(s, code).x_m += 5000
	assert_eq(CampSystem.defence_factor(repo, s, code), 1000, "away from it, nothing")


func test_an_order_that_comes_as_the_day_ends_is_done_from_the_next() -> void:
	CampSystem.pitch(s, code, true)
	__steps(5)
	assert_eq(CampSystem.standing(s.regiments[code]), 0)
	s.day += 1
	__steps(5)
	assert_true(CampSystem.lives_in(s.regiments[code]))


func test_an_attack_stops_the_building_and_not_the_taking_down() -> void:
	CampSystem.pitch(s, code, false)
	__steps(2)
	__fight()
	__steps(3)
	assert_eq(__camp().build_progress, 400, "nobody builds while he fights, and what stands stays")
	s.battles.clear()
	__steps(3)
	assert_true(CampSystem.lives_in(s.regiments[code]))
	CampSystem.strike(s, code, false)
	__fight()
	__steps(5)
	assert_eq(__camp().phase, CampSystem.NONE)


func test_nothing_is_left_of_a_camp_taken_down_and_the_rest_begins_anew() -> void:
	__encamp()
	CampSystem.strike(s, code, false)
	assert_true(CampSystem.is_packing(s.regiments[code]))
	__steps(5)
	assert_eq(CampSystem.standing(s.regiments[code]), 0)
	assert_eq(__camp().idle_days, 0)


func test_a_camp_that_comes_down_can_be_put_up_again() -> void:
	__encamp()
	CampSystem.strike(s, code, false)
	__steps(2)
	assert_eq(__camp().build_progress, 600)
	CampSystem.pitch(s, code, false)
	__steps(2)
	assert_true(CampSystem.lives_in(s.regiments[code]))


func test_a_camp_of_which_nothing_stands_is_given_up_at_once() -> void:
	CampSystem.pitch(s, code, false)
	CampSystem.strike(s, code, false)
	assert_eq(__camp().phase, CampSystem.NONE)
	assert_true(CampSystem.can_march(s, code, s.absolute_day()))


# --- The march --------------------------------------------------------------------------

func test_a_march_waits_for_a_camp_that_was_told_to_come_down() -> void:
	__encamp()
	CampSystem.strike(s, code, false)
	ArmyRoute.set_march_m(repo, s, code, s.regiments[code].at() + Vector2i(30000, 0))
	var entry: Regiment = s.regiments[code]
	assert_true(CampSystem.is_packing(entry))
	assert_true(entry.march.departure != null)
	assert_eq(CampSystem.steps_to_come_down(repo, entry, STEPS), 5)
	assert_eq(CampSystem.marching_permille(repo, entry, s.absolute_day()), 500)
	__steps(4)
	assert_false(CampSystem.can_march(s, code, s.absolute_day()))
	__steps(1)
	assert_true(CampSystem.can_march(s, code, s.absolute_day()))
	assert_null(s.regiments[code].march.departure)


func test_a_new_destination_does_not_begin_the_work_anew() -> void:
	__encamp()
	CampSystem.strike(s, code, false)
	var origin: Vector2i = s.regiments[code].at()
	ArmyRoute.set_march_m(repo, s, code, origin + Vector2i(30000, 0))
	__steps(3)
	ArmyRoute.set_march_m(repo, s, code, origin + Vector2i(0, 30000))
	assert_eq(__camp().build_progress, 400)


func test_the_forecast_leaves_the_camp_alone() -> void:
	__encamp()
	assert_eq(CampSystem.forecast_departure(__camp()).phase, CampSystem.NONE, "a march would leave it behind")
	assert_eq(__camp().phase, CampSystem.CAMPED)
	CampSystem.strike(s, code, false)
	assert_eq(CampSystem.forecast_departure(__camp()).phase, CampSystem.PACKING, "and wait for this one")


func test_the_whole_day_takes_a_camp_down_and_walks_the_rest_of_the_day() -> void:
	repo = SuiteData.flat_ground(SuiteData.no_clearance(repo))
	var home: Vector2i = s.regiments[code].at()
	var free := s.copy()
	__encamp()
	CampSystem.strike(s, code, false)
	var engine := TickEngine.new(repo)
	var walked: Array[int] = []
	for state: GameState in [s, free]:
		ArmyRoute.set_march_m(repo, state, code, home + Vector2i(200000, 0))
		engine.resolve_day(state)
		walked.append(roundi(Vector2(state.regiments[code].at() - home).length()))
	assert_gt(walked[0], 0)
	assert_almost_eq(float(walked[0]) / walked[1], 0.5, 0.06)
	assert_eq(CampSystem.standing(s.regiments[code]), 0)


func test_the_days_told_are_the_days_it_takes() -> void:
	repo = SuiteData.flat_ground(SuiteData.no_clearance(repo))
	SuiteData.summoned(repo, s)   # a house's men who do not serve would turn for home
	for key: String in repo.weather_odds:
		repo.weather_odds[key] = {"clear": 1}
	var home: Vector2i = s.regiments[code].at()
	var a_day := ArmyRoute.day_march_m(repo, s, code)
	for tenths: int in [4, 14, 24]:   # the last tenths of the road fall in the half day the camp takes, or after it
		__put(code, home)
		__encamp()
		CampSystem.strike(s, code, false)
		@warning_ignore("integer_division")
		var end := home + Vector2i(a_day * tenths / 10, 0)
		var told := MarchForecast.march_days_between(repo, s, code, MapCoords.metres_to_pack(repo, home), MapCoords.metres_to_pack(repo, end))
		ArmyRoute.set_march_m(repo, s, code, end)
		var engine := TickEngine.new(repo)
		var days := 0
		while s.regiments[code].order == ArmySystem.ORDER_MARCH and days < 9:
			engine.resolve_day(s)
			days += 1
		assert_eq(days, told, "%d tenths of a day's road" % tenths)


# --- What it gives -----------------------------------------------------------------------

func test_ten_full_days_in_a_camp_teach_a_point_up_to_the_most() -> void:
	assert_eq(int(repo.bal("army_camp_training_days")), 10)
	CampSystem.pitch(s, code, false)
	var before: int = s.regiments[code].training
	for i in 10:
		__day()
	assert_eq(s.regiments[code].training, before, "the day it goes up is no full day")
	__day()
	assert_eq(s.regiments[code].training, before + 1)
	Regiment.edit_of(s, code).training = int(repo.bal("drill_training_most"))
	for i in 10:
		__day()
	assert_eq(s.regiments[code].training, int(repo.bal("drill_training_most")))


func test_a_company_that_came_with_more_keeps_it() -> void:
	__encamp()
	Regiment.edit_of(s, code).training = 55
	for i in 11:
		__day()
	assert_eq(s.regiments[code].training, 55)


func test_a_whole_camp_alone_loses_less_on_the_supply_road() -> void:
	assert_eq(CampSystem.reduced_supply_loss(repo, s, code, 200), 200)
	__encamp()
	assert_eq(CampSystem.reduced_supply_loss(repo, s, code, 200), 100)
	CampSystem.strike(s, code, false)
	assert_eq(CampSystem.reduced_supply_loss(repo, s, code, 200), 200)
	assert_eq(CampSystem.reduced_supply_loss(repo, s, "missing", 200), 200)


# --- Saves --------------------------------------------------------------------------------

func test_a_camp_half_up_goes_on_after_a_save() -> void:
	CampSystem.pitch(s, code, false)
	__steps(2)
	s = GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_eq(__camp().build_progress, 400)
	__steps(3)
	assert_true(CampSystem.lives_in(s.regiments[code]))


func test_a_save_of_the_older_rule_loads() -> void:
	__encamp()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	var row: Dictionary = saved["regiments"][code]
	row["hold_days"] = 6
	row["camp_state"].merge({"phase": "packing", "build_progress": 1000, "pack_start_day": 3, "move_not_before_day": 4}, true)
	var loaded := GameState.from_dict(saved)
	assert_true(CampSystem.is_packing(loaded.regiments[code]), "it goes on coming down")
	var again: Dictionary = loaded.to_dict()["regiments"][code]
	assert_false(again.has("hold_days"))
	assert_false(again["camp_state"].has("pack_start_day"))
	assert_false(again["camp_state"].has("move_not_before_day"))
