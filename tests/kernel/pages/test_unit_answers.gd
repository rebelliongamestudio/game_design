extends GutTest
## `kernel.units` (UnitAnswers, docs/architecture/KERNEL_INTERFACE.md §6): the kernel answers by a unit's
## code what its rules hold of the unit, and answers anew once a step has changed it.

const SuiteData := preload("res://tests/suite_data.gd")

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


## What the rules say of every unit, crown's and foe's, is what the kernel answers.
func test_the_answers_are_the_rules_own() -> void:
	var repo := k.data
	var state := k.state
	assert_gt(k.units.all().size(), 10)
	var wrong: Array[String] = []
	for unit in k.units.all():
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
	var unit := units.row(units.all()[0].regiment_code)
	assert_eq(units.position_of(unit.regiment_code), Vector2(float(unit.x), float(unit.y)))
	assert_eq(units.order_of(unit.regiment_code), ArmySystem.ORDER_STANDBY)
	assert_eq(units.day_march_m(unit.regiment_code), 0)
	assert_eq(units.commander_of(unit.regiment_code), "")
	assert_eq(units.position_of("nobody"), Vector2.ZERO, "no such unit")
