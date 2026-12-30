extends GutTest
## What the council keeps (CourtData). The save, the copy and the write guards of any subject: test_subject_data.gd.

const SuiteData := preload("res://tests/suite_data.gd")

var court: CourtData


func before_each() -> void:
	court = CourtData.new()


static func __saved(of: CourtData) -> Dictionary:
	var out := {}
	of.save_into(out)
	return out


func test_whom_the_king_has_heard_until_the_month_turns() -> void:
	court.hear(["a", "b"])
	court.hear(["b", "c"])
	assert_eq(court.heard_ids, ["a", "b", "c"] as Array[String])
	assert_false(court.heard_all)
	court.hear([], true)
	court.hear(["d"])
	assert_true(court.heard_all, "the whole council stays heard")
	court.hear_anew()
	assert_eq([court.heard_ids.size(), court.heard_all], [0, false])


func test_a_promise_settled_in_a_copy_stays_open_here() -> void:
	court.promise(RoyalPromise.new("a", "LEVY_RAISE", 1, 5))
	court.promise(RoyalPromise.new("b", "LEVY_RAISE", 1, 5))
	var other := court.copy() as CourtData
	assert_eq(other.settle_promise(1, RoyalPromise.KEPT).to, "b")
	assert_eq(other.promises.map(func(p: RoyalPromise) -> String: return p.status), [RoyalPromise.OPEN, RoyalPromise.KEPT])
	assert_eq(court.promises[1].status, RoyalPromise.OPEN)


func test_a_story_has_one_record_from_the_first_write() -> void:
	court.story("crowd").tell(3)
	court.story("crowd").end("fed", 4, {})
	assert_eq([court.arcs.size(), court.arcs["crowd"].told, court.arcs["crowd"].outcome], [1, 3, "fed"])


## Nothing under way is `{}` in the file, and the logs have no key while they are empty.
func test_the_save_at_rest_and_filled() -> void:
	var rest := __saved(court)
	assert_eq([rest["debate"], rest["inquiry"], rest["arcs"]], [{}, {}, {}])
	assert_false(rest.has("deeds") or rest.has("remarks"))
	court.open_debate(CouncilDebate.new())
	court.begin_inquiry(Inquiry.of("a", 12))
	court.promise(RoyalPromise.new("a", "LEVY_RAISE", 1, 5))
	court.story("crowd").tell(3)
	court.keep_phase("guided")
	court.hear(["a"], true)
	court.note_deed(Change.Entry.of(1, "a", "exiled", ""))
	court.note_remark(Change.Entry.of(2, "a", "exiled", "said"))
	var full := __saved(court)
	assert_eq(typeof(full["arcs"]["crowd"]["told"]), TYPE_INT, "the stories stand plain in it")
	for saved: Dictionary in [rest, full]:
		var back := CourtData.new()
		back.load_from(JSON.parse_string(JSON.stringify(saved, "", false, true)))
		assert_eq(__saved(back), saved)
	court.close_debate()
	court.end_inquiry()
	court.take_back_remark()
	assert_eq([court.debate, court.inquiry, court.remarks.size()], [null, null, 0])
