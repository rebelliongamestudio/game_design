extends GutTest
## `kernel.plans` (PlanAnswers): the WAR ROOM's plans as a copy that follows them.

const SuiteData := preload("res://tests/suite_data.gd")
const AT := Vector2(400.0, 400.0)

var data: DataRepository
var state: GameState
var plans: PlanAnswers


func before_each() -> void:
	data = SuiteData.repo()
	state = GameState.new()
	plans = PlanAnswers.new(data, func() -> GameState: return state)


## Every way to write the plans, by its name: each changes the paper and its key.
func test_every_write_turns_the_key_and_the_paper() -> void:
	var held := func() -> WarPlans: return WarPlans.edit_of(state)
	var piece: String = __place(AT)
	var stroke: String = held.call().draw(data, "front", "blue", PackedVector2Array([AT, AT + Vector2(20, 0)]), 0.0, "")
	assert_ne(stroke, "", "a stroke to write on")
	var before := plans.paper().clone()
	var writes: Dictionary[String, Callable] = {
		"place": func() -> void: __place(AT + Vector2(5, 5)),
		"move": func() -> void: held.call().move_piece(data, piece, AT + Vector2(9, 0), true, 90),
		"edit": func() -> void: held.call().edit_piece(data, piece, String(WarPlans.arms(data)[1]), 5000, WarPlans.UNKNOWN),
		"draw": func() -> void: held.call().draw(data, "front", "red", PackedVector2Array([AT, AT + Vector2(0, 20)]), 0.0, ""),
		"reshape": func() -> void: held.call().reshape(data, stroke, PackedVector2Array([AT, AT + Vector2(30, 0)])),
		"shift": func() -> void: held.call().shift(data, stroke, Vector2(4, 4)),
		"restyle": func() -> void: held.call().restyle(data, stroke, {"dashed": true}),
		"remove": func() -> void: held.call().remove(stroke),
		"clear": func() -> void: held.call().clear(data, WarPlans.PIECES, Rect2(AT - Vector2(100, 100), Vector2(200, 200))),
		"restore": func() -> void: held.call().restore(before),
	}
	for name in writes:
		var key := plans.key()
		var was := plans.paper().to_dict()
		writes[name].call()
		assert_ne(plans.key(), key, name)
		assert_ne(plans.paper().to_dict(), was, name)
		assert_eq(plans.paper().to_dict(), state.orders.war_plans.to_dict(), name)


func test_the_paper_is_one_copy_until_it_changes() -> void:
	var id := __place(AT)
	var paper := plans.paper()
	assert_same(plans.paper(), paper)
	paper.pieces.erase(id)
	assert_true(state.orders.war_plans.pieces.has(id), "the reign's own are not touched")


func test_another_reigns_plans_are_its_own() -> void:
	__place(AT)
	assert_eq(plans.paper().pieces.size(), 1)
	var key := plans.key()
	state = GameState.new()
	__place(AT)
	__place(AT)
	state.orders.war_plans.rev = 1   # changed as often as the other's
	assert_ne(plans.key(), key)
	assert_eq(plans.paper().pieces.size(), 2)
	state = null
	assert_true(plans.paper().pieces.is_empty(), "blank with no reign")
	assert_eq(plans.key(), 0)


func __place(at: Vector2) -> String:
	return WarPlans.edit_of(state).place(data, String(WarPlans.arms(data)[0]), 1000, WarPlans.UNKNOWN, at, true)
