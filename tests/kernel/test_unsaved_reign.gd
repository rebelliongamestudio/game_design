extends GutTest
## `Kernel.unsaved` (docs/architecture/KERNEL_INTERFACE.md §2.1): whether the reign holds
## anything its last save or load does not, which is what quitting would lose.

const SuiteData := preload("res://tests/suite_data.gd")
const RunDir := preload("res://tests/run_dir.gd")

var k: Kernel


func before_each() -> void:
	k = Kernel.new(SuiteData.repo())
	k.campaign_maker = SuiteData.campaign
	__run(&"start_campaign", [44])
	__run(&"next_tick")


func __run(kind: StringName, args: Array = []) -> Variant:
	var id := k.post(kind, args)
	k.step()
	for m: Dictionary in k.drain_outbox():
		if int(m["id"]) == id:
			return m["reply"]
	return null


func __path() -> String:
	return RunDir.dir("unsaved").path_join("reign.json")


func test_a_new_reign_is_unsaved_and_a_save_or_a_load_settles_it() -> void:
	assert_true(k.unsaved, "a reign never saved")
	assert_true(__run(&"save_campaign", [__path()]))
	assert_false(k.unsaved, "just saved")
	__run(&"advance_day")
	assert_true(k.unsaved, "a day has passed")
	assert_eq(__run(&"load_campaign", [__path()]), Kernel.Result.OK)
	assert_false(k.unsaved, "the reign is the save again")
	__run(&"restart")
	assert_false(k.unsaved, "there is no reign to lose")


func test_a_save_that_fails_and_a_load_that_is_refused_settle_nothing() -> void:
	assert_false(__run(&"save_campaign", ["user://no/such/folder/reign.json"]))
	assert_true(k.unsaved)
	assert_true(__run(&"save_campaign", [__path()]))
	__run(&"advance_day")
	assert_ne(__run(&"load_campaign", ["user://no/such/save.json"]), Kernel.Result.OK)
	assert_true(k.unsaved, "the day is still only in the running reign")


func test_marking_what_has_been_seen_is_nothing_to_lose() -> void:
	__run(&"save_campaign", [__path()])
	__run(&"mark_missives_seen")
	__run(&"mark_card_seen", ["title"])
	__run(&"mark_matters_heard", [[], true])
	assert_false(k.unsaved)


func test_a_line_drawn_in_the_war_room_is_something_to_lose() -> void:
	__run(&"save_campaign", [__path()])
	var at := Vector2(1222, 541)
	assert_ne(__run(&"place_plan_piece", ["infantry", 100, WarPlans.UNKNOWN, at, 0]), "", "the piece lands")
	assert_true(k.unsaved, "the war room's plans are saved with the reign, though they move no revision")
