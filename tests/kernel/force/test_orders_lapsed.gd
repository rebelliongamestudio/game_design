extends GutTest
## A regiment whose orders have lapsed is under no task and has no supply line by the time whoever posted it goes on
## (OrdersLapsed), and the others keep theirs.
const SuiteData := preload("res://tests/suite_data.gd")

var repo: DataRepository
var state: GameState
var code := ""
var other := ""


func before_each() -> void:
	repo = SuiteData.repo()
	state = SuiteData.campaign(repo, 42)
	var land := ArmySystem.ordered(repo, state, state.force.regiments.keys()).filter(func(c: String) -> bool:
		return ArmyGroups.eligible(repo, state, c))
	code = land[0]
	other = land[1]
	var task := ArmyTask.new("AT1", [code, other])
	var given := ArmyTask.Revision.new()
	given.kind = "patrol"
	given.radius_m = 1000
	given.sequence = 1
	given.issued_day = 1
	task.revisions.append(given)
	for unit: String in [code, other]:
		task.units[unit].status = ArmyTask.Member.RECEIVED
		task.units[unit].received_revision = 1
		state.march.set_line(unit, SupplyLines._new_record(TownStores.realm_towns(repo, state)[0], 1000, 1))
		var tasks := UnitTasks.new()
		tasks.give(UnitTask.Request.of_row({"id": "bt:" + unit, "unit": unit}), Msg.make("army.task.awaits_delivery"), 1)
		state.battle.unit_tasks[unit] = tasks
	state.army.add_task(task)


func test_all_three_are_ended_at_once_for_that_regiment_alone() -> void:
	var line := state.march.line_to_write(code)
	line.m_drawn = 7
	var why := Msg.make("army.task.went_over")
	NewsBus.post(repo, state, OrdersLapsed.of(code, why))
	assert_eq(state.march.supply_lines.keys(), [other])
	assert_eq(int(state.force.regiments[code].provisions.month.m_drawn), 7, "what the line cost this month is kept")
	assert_null(ArmyTasks._current(state, code))
	assert_not_null(ArmyTasks._current(state, other))
	assert_eq(ArmyTask.find(state, "AT1").units[code].status, ArmyTask.Member.CANCELLED)
	assert_eq(state.battle.unit_tasks[code].orders["bt:" + code].status, UnitTask.INVALID)
	assert_eq(state.battle.unit_tasks[code].orders["bt:" + code].reason, why)
	assert_eq(state.battle.unit_tasks[other].orders["bt:" + other].status, UnitTask.PENDING)
	assert_does_not_have(state.to_dict(), "news_box", "nobody waits with it")


## The last of its men gone, the same day and with the reason; one who is only wounded keeps it under its orders.
func test_a_regiment_with_nobody_left_is_under_no_order() -> void:
	state.march.line_to_write(code).m_drawn = 7
	__all("wounded", "army hurt")
	assert_not_null(ArmyTasks._current(state, code), "its wounded are there yet")
	__all("dead", "army gone")
	assert_false(MilitaryRoster.has_living(state, code))
	assert_eq(state.march.supply_lines.keys(), [other])
	assert_eq(int(state.force.regiments[code].provisions.month.m_drawn), 7, "what the line cost this month is kept")
	assert_null(ArmyTasks._current(state, code))
	assert_not_null(ArmyTasks._current(state, other))
	assert_eq(state.battle.unit_tasks[code].orders["bt:" + code].status, UnitTask.INVALID)
	assert_eq(state.battle.unit_tasks[code].orders["bt:" + code].reason["key"], "army.task.nobody_left")
	assert_eq(state.battle.unit_tasks[other].orders["bt:" + other].status, UnitTask.PENDING)


## Every man of `code` who can come to `fate` does.
func __all(fate: String, event: String) -> void:
	var moves: Array[MenMove.OfCohort] = []
	for id: String in UnitRoster.cohort_ids_of(state, code):
		for from: String in ["fit", "wounded"]:
			var men := state.force.military_cohorts[id].count_of(from)
			if from != fate and men > 0:
				moves.append(MenMove.OfCohort.new(id, from, fate, men))
	var done := MilitaryRoster.transition(repo, state, event, moves, "a test")
	assert_true(done.is_ok(), str(done.error))


## The march halts it as it hears of it, and the tasks leave its road alone.
func test_a_regiment_on_its_way_for_a_task_stands_where_it_is() -> void:
	for withdraws: bool in [false, true]:
		before_each()
		var entry := Regiment.edit_of(state, code)
		entry.order = ArmySystem.ORDER_MARCH
		entry.dest_x_m = entry.x_m + 9000
		entry.march.travel_task_id = "AT1"
		entry.tie.battle_retreat = withdraws
		NewsBus.post(repo, state, OrdersLapsed.of(code, Msg.make("army.task.went_over")))
		var after := state.force.regiments[code]
		assert_eq(after.march.travel_task_id, "")
		assert_eq(after.order, ArmySystem.ORDER_MARCH if withdraws else ArmySystem.ORDER_GARRISON, "a way out of a battle is not a task's")
		assert_eq(after.dest_x_m == after.x_m, not withdraws)
