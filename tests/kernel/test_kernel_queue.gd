extends GutTest
## The kernel's queues (docs/architecture/KERNEL_INTERFACE.md §2): a write is
## a command that runs only when the kernel is stepped, in the order posted,
## and comes back under its own id; events go out before the reply of the
## command that raised them; a write from outside between two steps breaks
## the seal.

const SuiteData := preload("res://tests/suite_data.gd")

var k: Kernel


func before_each() -> void:
	k = Kernel.new(SuiteData.repo())
	k.campaign_maker = SuiteData.campaign


func _start() -> void:
	k.post(&"start_campaign", [44])
	k.step()
	k.drain_outbox()


func test_nothing_runs_until_the_step_and_ids_count_up() -> void:
	var a := k.post(&"start_campaign", [44])
	var b := k.post(&"move_to", ["nowhere"])
	assert_eq([a, b], [1, 2])
	assert_null(k.state, "posted, not run")
	assert_true(k.has_pending())
	k.step()
	assert_false(k.has_pending())
	var replies := k.drain_outbox().filter(func(m: Dictionary) -> bool: return int(m["id"]) != 0)
	assert_eq(replies.map(func(m: Dictionary) -> int: return int(m["id"])), [1, 2], "in the order posted")
	assert_eq(replies[0]["reply"], Kernel.Result.OK)
	assert_false(replies[1]["reply"], "an unknown place is refused")
	assert_eq(k.drain_outbox(), [], "drained means empty")


func test_events_go_out_before_their_commands_reply() -> void:
	k.post(&"start_campaign", [44])
	k.step()
	var out := k.drain_outbox()
	assert_eq(String(out[0]["kind"]), "reign_began")
	assert_eq(int(out[0]["id"]), 0)
	assert_eq(String(out[0]["payload"]), "new")
	assert_eq(String(out[-1]["kind"]), "start_campaign")


func test_revision_moves_with_a_change_and_not_with_a_refusal_or_a_plan() -> void:
	_start()
	var r := k.revision
	k.post(&"move_to", ["nowhere"])
	k.step()
	assert_eq(k.revision, r, "a refused write changes nothing")
	k.post(&"fixture", [func(s: GameState) -> void: s.realm.treasury = 5.0])
	k.step()
	assert_eq(k.revision, r + 1)
	assert_eq(k.state.realm.treasury, 5.0, "a fixture writes inside the step")


func test_queries_change_nothing() -> void:
	_start()
	var before := k.state.to_dict().hash()
	var asked := {&"order_cost": [ActionRequest.make("GOODS_BUY", {"pool": "civil", "gold": 500})]}
	for kind: StringName in k.query_kinds():
		k.query(kind, asked.get(kind, []))
	assert_eq(k.state.to_dict().hash(), before)


func test_a_write_from_outside_between_steps_breaks_the_seal() -> void:
	_start()
	k.state.realm.treasury = 1.0   # the forbidden write, on purpose
	assert_true(Kernel.check_writes, "the seal is on in the test suite")
	assert_true(k.seal_broken(), "the seal sees the write")


## Each written in place past every rule: a record, a part inside one, and a line of a person's log.
func test_a_write_deep_in_the_state_from_outside_breaks_the_seal() -> void:
	_start()
	k.post(&"advance_day")   # sealed after a day, when the seal has read only what the day wrote
	k.step()
	assert_false(k.seal_broken())
	var regiment: Regiment = k.state.force.regiments.values()[-1]
	var cohort: MilitaryCohort = k.state.force.military_cohorts.values()[-1]
	var unit: Unit = k.state.force.army_roster.values().filter(func(u: Unit) -> bool: return not u.source_parts.is_empty())[-1]
	for write: Array in [[cohort, "dead"], [unit.source_parts[-1], "equipment_count"], [regiment.march, "waited"]]:
		var was: Variant = write[0].get(write[1])
		write[0].set(write[1], was + 1)
		assert_true(k.seal_broken(), write[1])
		write[0].set(write[1], was)
		assert_false(k.seal_broken(), "as it was")


## A day whose rules set a field and call no touch().
class Careless extends TickEngine:
	func resolve_day(state: GameState, close_month := false, parts := 0) -> Day:
		var day := super(state, close_month, parts)
		(state.force.military_cohorts.values()[-1] as MilitaryCohort).dead += 1
		return day


## The reign's last cohort, its own to write: the suite's campaigns share theirs.
func _own_cohort() -> void:
	k.post(&"fixture", [func(s: GameState) -> void: s.force.cohort_to_write(s.force.military_cohorts.keys()[-1])])
	k.step()


func test_a_kernel_write_without_a_touch_breaks_the_seal() -> void:
	_start()
	_own_cohort()
	k.post(&"advance_day")
	k.step()
	assert_false(k.seal_broken())
	k.engine = Careless.new(k.data)
	k.post(&"advance_day")
	k.step()
	assert_true(k.seal_broken())


func test_a_fixture_may_set_a_field_without_a_touch() -> void:
	_start()
	_own_cohort()
	k.post(&"fixture", [func(s: GameState) -> void: (s.force.military_cohorts.values()[-1] as MilitaryCohort).dead += 1])
	k.step()
	assert_false(k.seal_broken())


## What the seal keeps after a day is what a full reading gives, field by field.
func test_the_seal_reads_what_a_step_wrote() -> void:
	_start()
	for day in 12:
		k.state.fingerprints()
		k.post(&"advance_day")
		k.step()
		var kept := k.state.fingerprints(true)   # first: the full reading is remembered
		assert_eq(kept, k.state.fingerprints(), "day %d" % day)


func test_a_start_takes_the_campaign_already_shown() -> void:
	var made := [0]
	k.campaign_maker = func(data: DataRepository, seed_value: int) -> GameState:
		made[0] += 1
		return SuiteData.campaign(data, seed_value)
	var shown := k.preview_campaign(44)
	assert_same(k.preview_campaign(44), shown, "made once, however often it is looked at")
	_start()
	assert_same(k.state, shown._state())
	assert_eq(made[0], 1)
	assert_eq(SaveLoad.state_hash(k.state), SaveLoad.state_hash(SuiteData.campaign(k.data, 44)))
	_start()
	assert_not_same(k.state, shown._state(), "a second start does not begin on a reign already played")
	k.preview_campaign(7)
	_start()
	assert_eq(SaveLoad.state_hash(k.state), SaveLoad.state_hash(SuiteData.campaign(k.data, 44)), "one of another seed is not taken")


func test_a_preview_outlasts_a_restart_and_no_other_reign() -> void:
	_start()
	var shown := k.preview_campaign(44)
	k.post(&"restart")
	k.step()
	assert_same(k.preview_campaign(44), shown, "the title makes it before the restart runs")
	k.post(&"adopt_state", [SuiteData.campaign(k.data, 7)])
	k.step()
	assert_not_same(k.preview_campaign(44), shown)
