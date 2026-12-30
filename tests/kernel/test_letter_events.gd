extends GutTest
## The `letter_came` events (docs/architecture/KERNEL_INTERFACE.md §2.4): every letter of the reign under
## way is told once, in order, and none of a reign that is over.

const SuiteData := preload("res://tests/suite_data.gd")
const RunDir := preload("res://tests/run_dir.gd")

var k: Kernel


func before_each() -> void:
	k = Kernel.new(SuiteData.repo())
	k.campaign_maker = SuiteData.campaign
	__out(&"start_campaign", [44])
	assert_eq(__told(__out(&"next_tick")), [], "the reign opens with its letters on the board")


## What comes out as `kind` is run.
func __out(kind: StringName, args: Array = []) -> Array[Dictionary]:
	k.post(kind, args)
	k.step()
	return k.drain_outbox()


func __told(out: Array[Dictionary]) -> Array:
	return out.filter(func(m: Dictionary) -> bool: return m["kind"] == &"letter_came").map(
		func(m: Dictionary) -> int: return (m["payload"] as KernelEvent.LetterCame).id)


## An order that writes a letter as it is given.
func __decree() -> Array:
	var law := k.data.laws.keys().filter(func(one: String) -> bool:
		return not LawRule.def(k.data, one).is_range())[0] as String
	for value: String in LawRule.def(k.data, law).values():
		var asked := ActionRequest.make("LAW_SET", {"law": law, "value": value})
		if Msg.is_ok(k.engine.actions.validate(asked, k.state)):
			return [asked]
	return []


func __since(id: int) -> Array:
	return range(id + 1, k.state.post.next_missive_id + 1)


func test_a_letter_an_order_brings_is_told_before_its_reply() -> void:
	var before := k.state.post.next_missive_id
	var out := __out(&"try_execute", __decree())
	assert_true((out.back()["reply"] as OrderOutcome).ok)
	assert_gt(k.state.post.next_missive_id, before, "a decree is told by letter")
	assert_eq(__told(out), __since(before))
	assert_eq(int(out.back()["id"]) != 0, true, "the reply comes last")


func test_a_day_in_parts_tells_its_letters_once_it_is_over() -> void:
	var told: Array = []
	var before := k.state.post.next_missive_id
	for day in 12:
		while true:
			var from := k.state.post.next_missive_id
			var out := __out(&"advance_day", [1])
			var reply: DayReply = out.back()["reply"]
			told.append_array(__told(out))
			if reply.status == Progress.RUNNING:
				assert_eq(__told(out), [], "a day under way tells nothing")
				continue
			assert_eq(reply.status, Progress.COMPLETE)
			assert_gte(k.state.post.next_missive_id, from)
			break
	assert_gt(k.state.post.next_missive_id, before, "twelve days bring letters")
	assert_eq(told, __since(before), "each once, in order")


func test_a_day_another_command_ended_is_told_with_its_own_reply() -> void:
	var before := k.state.post.next_missive_id
	__out(&"advance_day", [1])
	assert_eq(__told(__out(&"try_execute", __decree())), [], "the day's news has not been told yet")
	var out := __out(&"advance_day", [1])
	assert_eq((out.back()["reply"] as DayReply).status, Progress.COMPLETE)
	assert_eq(__told(out), __since(before))


func test_nothing_of_a_reign_that_is_over_is_told() -> void:
	var path := RunDir.dir("letter_events").path_join("reign.json")
	__out(&"save_campaign", [path])
	for begins: Array in [[&"load_campaign", [path]], [&"start_campaign", [45]], [&"restart", []]]:
		if k.state == null:
			break
		k.post(&"try_execute", __decree())
		k.post(begins[0], begins[1])
		k.step()
		var out := k.drain_outbox()
		assert_eq(__told(out), [], String(begins[0]))
		assert_eq(out.filter(func(m: Dictionary) -> bool: return m["id"] == 0)[0]["kind"], &"reign_began", String(begins[0]))
		assert_eq(out.filter(func(m: Dictionary) -> bool: return m["id"] != 0).size(), 2, "the replies are kept")


func test_what_a_test_arranges_is_not_told() -> void:
	assert_eq(__told(__out(&"fixture", [func(s: GameState) -> int:
		return MissiveLog.add(k.data, s, Missive.new("receipt", "truth", 1, MapTarget.point(Vector2.ZERO), "A letter", []))])), [])
	assert_eq(__told(__out(&"mark_missives_seen")), [])
