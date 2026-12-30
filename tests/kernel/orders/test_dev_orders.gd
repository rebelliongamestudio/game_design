extends GutTest
## What DEV MODE may do to a reign (DevOrders, #1696): commands of the kernel, refused while it is
## off, and a reign run on by them is one that was played.

const SuiteData := preload("res://tests/suite_data.gd")

var k: Kernel


func before_each() -> void:
	DevMode.on = false
	k = Kernel.new(SuiteData.repo())
	k.campaign_maker = SuiteData.campaign
	__ask(&"start_campaign", [44])


## DEV MODE is a static: one test's switch must not outlive it.
func after_each() -> void:
	DevMode.on = false


func __ask(kind: StringName, args: Array = []) -> Variant:
	var id := k.post(kind, args)
	k.step()
	for out in k.drain_outbox():
		if out["id"] == id:
			return out["reply"]
	return null


func __begun() -> void:
	__ask(&"next_tick")
	DevMode.on = true


func test_none_is_taken_while_dev_mode_is_off_or_no_reign_runs() -> void:
	var orders := {&"dev_run_on": [9], &"dev_gold": [1000], &"dev_event": [k.data.events_by_id.keys()[0]],
		&"dev_set": ["metrics.treasury", 5.0]}
	DevMode.on = true
	for kind: StringName in orders:
		assert_eq((__ask(kind, orders[kind]) as Answer).error["key"], "dev.refused.no_reign", kind)
	__begun()
	DevMode.on = false
	var before := SaveLoad.state_hash(k.state)
	var revision := k.revision
	for kind: StringName in orders:
		assert_eq((__ask(kind, orders[kind]) as Answer).error["key"], "dev.refused.off", kind)
	assert_eq(SaveLoad.state_hash(k.state), before)
	assert_eq(k.revision, revision)


func test_gold_reaches_the_treasury_with_its_reason() -> void:
	__begun()
	var held := float(k.state.metrics["treasury"])
	assert_true((__ask(&"dev_gold", [5000]) as Answer).is_ok())
	assert_eq(float(k.state.metrics["treasury"]), held + 5000.0)
	assert_string_contains(str(k.state.to_dict()["purse_month"]), "dev.reason.gold")
	assert_false((__ask(&"dev_gold", [0]) as Answer).is_ok())
	assert_eq(float(k.state.metrics["treasury"]), held + 5000.0)


func test_an_event_opens_by_its_code_and_the_one_that_waited_comes_again() -> void:
	__begun()
	__ask(&"fixture", [func(s: GameState) -> void: s.court.close_event()])
	var opened: Array[String] = []
	for code: String in k.data.events_by_id:
		var waited := PendingEvent.id_of(k.state.court.pending_event)
		var answer: Answer = __ask(&"dev_event", [code])
		if not answer.is_ok():
			assert_eq(answer.error["key"], "dev.refused.no_answers", code)
			assert_eq(PendingEvent.id_of(k.state.court.pending_event), waited, "what waited stands")
			continue
		opened.append(code)
		assert_eq(PendingEvent.id_of(k.state.court.pending_event), code)
		if waited != "":
			assert_true(k.state.court.event_state.scheduled.any(func(beat: EventState.Beat) -> bool: return beat.event_id == waited), waited)
	assert_gt(opened.size(), k.data.events_by_id.size() / 2)
	assert_eq((__ask(&"dev_event", ["EV-none"]) as Answer).error["key"], "dev.refused.no_event")
	assert_not_null(__ask(&"apply_event_choice", [k.state.court.pending_event.choices[0].choice_id]), "it is answered like any other")


func test_a_month_that_has_come_is_not_run_to() -> void:
	__begun()
	assert_eq((__ask(&"dev_run_on", [k.state.tick]) as Answer).error["key"], "dev.refused.month_past")


## Three months by the order and by hand, day by day with the same answers, end in the same state.
func test_a_reign_run_on_is_one_that_was_played() -> void:
	__begun()
	var other := Kernel.new(k.data)
	other.campaign_maker = SuiteData.campaign
	var play := func(kind: StringName, args: Array) -> Variant:
		var id := other.post(kind, args)
		other.step()
		return other.drain_outbox().filter(func(out: Dictionary) -> bool: return out["id"] == id)[0]["reply"]
	play.call(&"start_campaign", [44])
	play.call(&"next_tick", [])
	var to := k.state.tick + 3
	for month in 3:
		assert_true((__ask(&"dev_run_on", [to]) as Answer).is_ok())
	assert_eq([k.state.tick, k.state.day], [to, 1])
	while other.state.tick < to:
		while other.state.day == 1 and other.state.day_resolution == null and other.state.court.pending_event != null:
			play.call(&"apply_event_choice", [other.state.court.pending_event.choices[0].choice_id])
		var day: DayReply = play.call(&"advance_day", [])
		if day.status == Progress.BLOCKED:
			play.call(&"resolve_battle_decision", [day.decision["token"], DevOrders.unattended_choice(k.data, other.state, day.decision)])
	assert_eq(SaveLoad.state_hash(k.state), SaveLoad.state_hash(other.state))


## The whole prologue, battles and sieges and all, without a decision that nobody answers.
func test_two_years_run_on_to_the_end() -> void:
	__begun()
	var from := Time.get_ticks_msec()
	while k.state.tick < 26:
		var answer: Answer = __ask(&"dev_run_on", [26])
		assert_true(answer.is_ok(), str(answer.error))
		if not answer.is_ok():
			return
	gut.p("25 months in %d ms" % (Time.get_ticks_msec() - from))
	assert_gt(k.state.battle.battle_records.size() + k.state.battle.battles.size(), 0, "the war came")
