extends GutTest
## `kernel.units` (UnitAnswers, docs/architecture/KERNEL_INTERFACE.md §6): the kernel answers by a unit's
## code what its rules hold of the unit, and answers anew once a step has changed it.

const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")

var k: Kernel
var code: String


func before_each() -> void:
	k = Kernel.new(SuiteData.repo())
	k.campaign_maker = SuiteData.campaign
	k.post(&"start_campaign", [44])
	k.step()
	for unit in k.units.of_realm(k.data.resolve_realm("player_realm")):
		if not unit.is_naval and k.units.day_march_m(unit.regiment_code) > 0:
			code = unit.regiment_code
			return


func after_each() -> void:
	DevMode.on = false


## What the rules say of every unit is what the kernel answers: of the crown's, and in DEV MODE of every realm's.
func test_the_answers_are_the_rules_own() -> void:
	__agrees(Units.regiments_of(k.data, k.data.resolve_realm("player_realm"), k.state))
	DevMode.on = true
	__agrees(k.state.force.army_roster.values())


func __agrees(units: Array) -> void:
	var repo := k.data
	var state := k.state
	assert_gt(units.size(), 10)
	var wrong: Array[String] = []
	for unit: Unit in units:
		var c := unit.regiment_code
		if k.units.position_of(c) != Units.position_of(repo, state, unit) \
				or k.units.order_of(c) != ArmyRoute.order_of(repo, state, c) \
				or k.units.facing_of(c) != ArmyRoute.facing_of(state, c) \
				or k.units.fit(c) != MilitaryRoster.fit(state, c) or k.units.row(c) != unit:
			wrong.append(c)
		if k.units.marching(true).has(c) != (ArmyRoute.order_of(repo, state, c) == ArmySystem.ORDER_MARCH):
			wrong.append(c + " marches")
	assert_eq(wrong, [] as Array[String])


func test_a_step_that_moves_a_unit_moves_the_answer() -> void:
	var was := k.units.position_of(code)
	assert_eq(k.units.order_of(code), ArmyRoute.order_of(k.data, k.state, code))
	k.post(&"fixture", [func(state: GameState) -> void:
		var record := Regiment.edit_of(state, code)
		record.x_m += 5000
		record.order = ArmySystem.ORDER_MARCH
		record.dest_x_m = record.x_m + 9000
		record.dest_y_m = record.y_m])
	k.step()
	assert_almost_eq(k.units.position_of(code).x - was.x, 5000.0 / MapCoords.metres_per_pack_px(k.data), 0.001)
	assert_eq(k.units.order_of(code), ArmySystem.ORDER_MARCH)
	assert_true(k.units.marching().has(code))
	assert_gt(k.units.heading_of(code).x, 0.9, "it goes east")
	assert_eq(k.units.facing_of(code), Vector2.ZERO, "and holds no front")


## A new reign is another state: nothing of the one before is left.
func test_another_reign_is_answered_for() -> void:
	var was := k.units.position_of(code)
	k.post(&"fixture", [func(state: GameState) -> void: Regiment.edit_of(state, code).x_m += 5000])
	k.step()
	assert_ne(k.units.position_of(code), was)
	k.post(&"restart")
	k.post(&"start_campaign", [44])
	k.step()
	assert_eq(k.units.position_of(code), was)


## A state that no kernel steps, as the title's preview has, is asked each time.
func test_a_state_no_kernel_steps_is_read_each_time() -> void:
	var state := SuiteData.campaign(k.data, 7)
	var units := UnitAnswers.new(k.data, func() -> GameState: return state)
	var was := units.position_of(code)
	Regiment.edit_of(state, code).x_m += 5000
	assert_ne(units.position_of(code), was)


## No reign at all: a unit stands where the pack puts it, under no order, led by nobody.
func test_without_a_reign_a_unit_stands_where_the_pack_puts_it() -> void:
	var units := UnitAnswers.new(k.data, func() -> GameState: return null)
	var unit := units.of_realm(k.data.resolve_realm("player_realm"))[0]
	assert_eq(units.position_of(unit.regiment_code), Vector2(float(unit.x), float(unit.y)))
	assert_eq(units.order_of(unit.regiment_code), ArmySystem.ORDER_STANDBY)
	assert_eq(units.day_march_m(unit.regiment_code), 0)
	assert_eq(units.commander_of(unit.regiment_code), "")
	assert_eq(units.position_of("nobody"), Vector2.ZERO, "no such unit")


## Another realm's unit: what is seen of it while the crown sees it, nothing while it does not, and never what
## the king cannot know; in DEV MODE all of it.
func test_another_realms_unit_tells_only_what_is_seen_of_it() -> void:
	var foe: String = k.state.force.foes.keys()[0]
	__park(foe, 0)
	assert_true(k.sight.sees(foe), "premise: he stands beside us")
	assert_eq(k.units.at_m(foe), k.state.force.foes[foe].at())
	var seen := k.units.sign_of(foe)
	var row := k.state.force.army_roster[foe]
	assert_eq([seen.code, seen.realm, seen.label, seen.piece], [foe, row.kingdom_code, row.label, Units.piece_of(k.data, row)])
	assert_true(k.units.has(foe) and k.units.has_fit(foe))
	assert_true(k.units.signs().has(seen), "the same sign for everybody")
	assert_true(__unknown(foe), "how many, what he carries, where he is bound for")
	__park(foe, 400000)
	assert_false(k.units.has(foe) or k.units.has_fit(foe))
	assert_null(k.units.sign_of(foe))
	assert_null(k.units.day_walk_of(foe))
	assert_eq([k.units.position_of(foe), k.units.at_m(foe), k.units.day_march_m(foe)], [Vector2.ZERO, Vector2i.ZERO, 0])
	assert_eq([k.units.order_of(foe), k.units.facing_of(foe), k.units.heading_of(foe), k.units.commander_of(foe)],
		[ArmySystem.ORDER_STANDBY, Vector2.ZERO, Vector2.ZERO, ""])
	assert_true(__unknown(foe))
	assert_eq(k.units.label_of(foe), row.label, "the king's letters name him")
	DevMode.on = true
	assert_eq([k.units.row(foe), k.units.fit(foe), k.units.at_m(foe)], [row, MilitaryRoster.fit(k.state, foe), k.state.force.foes[foe].at()])
	assert_eq(k.units.signs().size(), k.state.force.army_roster.size())


func __unknown(foe: String) -> bool:
	return k.units.row(foe) == null and k.units.fit(foe) == 0 and k.units.carry_days(foe) == 0 and k.units.road_of(foe).is_empty() \
		and k.units.waypoints_of(foe).is_empty() and k.units.destination_of(foe) == k.units.position_of(foe) \
		and k.units.loads(foe, Vector2(9, 9), []).is_empty() and k.units.arrival_days(foe, Vector2(9, 9), []) == 0 \
		and k.units.of_realm(k.state.force.army_roster[foe].kingdom_code).is_empty()


## `foe` stands `off_m` from the crown's unit `code`, which stands where no town of its own is near.
func __park(foe: String, off_m: int) -> void:
	k.post(&"fixture", [func(state: GameState) -> void:
		var at := EnemyHost.home_m(k.data, state, state.force.foes[foe].host)
		Play.park_army(k.data, state, at)
		Play.place(k.data, state, code, at, ArmySystem.ORDER_STANDBY)
		Play.place(k.data, state, foe, at + Vector2i(off_m, 0), ArmySystem.ORDER_STANDBY)])
	k.step()


func test_a_sign_is_made_again_when_the_row_is_written() -> void:
	var was := k.units.sign_of(code)
	k.post(&"fixture", [func(state: GameState) -> void: state.force.unit_to_write(code).label = "The Renamed"])
	k.step()
	assert_ne(k.units.sign_of(code), was)
	assert_eq(k.units.sign_of(code).label, "The Renamed")


func test_a_march_is_reckoned_by_the_rules() -> void:
	var from := k.units.position_of(code)
	var to := from + Vector2(6, 0)
	assert_eq(k.units.march_days(code, from, to, 3, []), MarchForecast.march_days_between(k.data, k.state, code, from, to, 3, []))
	assert_eq(k.units.arrival_days(code, to, []), MarchForecast.arrival_days(k.data, k.state, code, to))
	assert_eq(k.units.loads(code, to, []).map(func(load_row: MarchLoad) -> Array: return [load_row.days, load_row.arrive, load_row.lasts]),
		MarchLoad.of(k.data, k.state, code, to, []).map(func(load_row: MarchLoad) -> Array: return [load_row.days, load_row.arrive, load_row.lasts]))


func test_the_order_of_size_is_the_rolls() -> void:
	var codes: Array[String] = []
	codes.assign(k.state.force.army_roster.keys())
	var men := k.units.largest_first(codes).map(func(unit: String) -> float: return ArmySystem.headcount(k.data, k.state.force.army_roster[unit]))
	var sorted := men.duplicate()
	sorted.sort()
	sorted.reverse()
	assert_eq(men, sorted)


## A camp is the crown's to see, or a foe's in sight, and who asks holds a copy.
func test_a_units_camp() -> void:
	var foe := ""
	for unit: Unit in ArmySystem.roster(k.data, k.state).values():
		if unit.kingdom_code != k.data.resolve_realm("player_realm") and not k.sight.sees(unit.regiment_code):
			foe = unit.regiment_code
			break
	assert_ne(foe, "", "a unit out of sight")
	k.post(&"fixture", [func(state: GameState) -> void:
		Regiment.edit_of(state, code).camp_state = Regiment.Camp.new()
		state.force.put_foe(foe, Regiment.new())
		state.force.foes[foe].camp_state = Regiment.Camp.new()])
	k.step()
	assert_not_null(k.units.camp_of(code))
	assert_ne(k.units.camp_of(code), Regiment.of(k.state, code).camp_state, "a copy")
	assert_not_null(Regiment.of(k.state, foe).camp_state)
	assert_null(k.units.camp_of(foe), "out of sight")
	assert_null(k.units.camp_of("nobody"))


func test_the_crowns_own_regiments() -> void:
	assert_eq(k.units.ours(), Array(k.state.force.regiments.keys(), TYPE_STRING, &"", null))
	assert_true(k.units.is_ours(code))
	var stranger: String = k.state.force.army_roster.keys().filter(func(c: String) -> bool: return not k.state.force.regiments.has(c))[0]
	assert_false(k.units.is_ours(stranger), "another realm's")
	assert_false(k.units.lives_in_camp(stranger))
	assert_false(k.units.is_pitching(stranger))


func test_a_camp_is_made_and_then_lived_in() -> void:
	var seen: Array = []
	for phase: String in ["", CampSystem.BUILDING, CampSystem.CAMPED, CampSystem.PACKING]:
		k.post(&"fixture", [func(s: GameState) -> void:
			var camp := Regiment.Camp.new()
			camp.phase = phase
			camp.site = Regiment.Site.new(s.force.regiments[code].at())
			Regiment.edit_of(s, code).camp_state = camp if phase != "" else null])
		k.step()
		seen.append([k.units.is_pitching(code), k.units.lives_in_camp(code)])
	assert_eq(seen, [[false, false], [true, false], [false, true], [false, false]])
