extends GutTest
## ChangeLog: what the logs share.


static func _line(about: String, kind: String, tick := 1) -> Change.Entry:
	return Change.Entry.of(tick, about, kind, "test")


func test_a_log_keeps_its_newest_lines() -> void:
	var log: Array[Change.Entry] = []
	for tick in 5:
		ChangeLog.add(log, _line("a", "", tick), 3)
	assert_eq(log.map(func(e: Change.Entry) -> int: return e.tick), [2, 3, 4])
	ChangeLog.add(log, _line("a", "", 5))
	assert_eq(log.size(), 4, "with no number named, all of them")


func test_the_last_line_about_a_thing() -> void:
	var log: Array[Change.Entry] = [_line("a", "owner", 1), _line("a", "built", 2), _line("b", "owner", 3)]
	assert_eq(ChangeLog.last(log, "a").tick, 2)
	assert_eq(ChangeLog.last(log, "a", "owner").tick, 1)
	assert_null(ChangeLog.last(log, "c"))
	assert_null(ChangeLog.last(log, "b", "built"))


## A copy has its own list; the line in both is the same one, never written again.
func test_a_copy_of_the_state_has_its_own_logs() -> void:
	var state := GameState.new()
	ChangeLog.add(state.realm.world_log, _line("a", ""))
	var copy := state.copy()
	ChangeLog.add(copy.realm.world_log, _line("b", ""))
	assert_eq(state.realm.world_log.size(), 1)
	assert_same(copy.realm.world_log[0], state.realm.world_log[0])
	var one := Character.new()
	one.change_opinion(5, "test", 1)
	var other := one.clone()
	other.change_opinion(5, "test", 2)
	assert_eq([one.opinion_log.size(), other.opinion_log.size()], [1, 2])
