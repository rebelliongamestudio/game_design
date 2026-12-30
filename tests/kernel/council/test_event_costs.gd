extends GutTest
## What the sheet says an event's choice costs is what the choice takes
## (EventSystem.costs), for every choice of every table.

const SuiteData := preload("res://tests/suite_data.gd")

var data: DataRepository
var events: EventSystem


func before_each() -> void:
	data = SuiteData.loaded()
	events = EventSystem.new(data)


## A campaign with the choices `rows` of one event waiting.
func __waiting(base: GameState, rows: Array[EventChoice]) -> GameState:
	var s := base.copy()
	s.court.open_event(PendingEvent._of(rows[0].event_id))
	for row in rows:
		s.court.pending_event.offer(row.choice_id)
	return s


func __purses(s: GameState) -> Dictionary:
	var out := {}
	for pool: String in EventSystem.POOLS:
		out[pool] = float(s.metrics.get(pool, 0.0))
	return out


func test_every_choice_costs_what_it_says() -> void:
	var base := SuiteData.campaign(data, 42)
	for pool: String in EventSystem.POOLS:
		base.metrics[pool] = 50000.0
	var rows := data.event_choices_all()
	var priced := 0
	var of_event: Dictionary[String, Array] = {}
	for row: EventChoice in rows:
		(of_event.get_or_add(row.event_id, [] as Array[EventChoice]) as Array[EventChoice]).append(row)
	var told: Dictionary[String, Dictionary] = {}   # event -> what each of its choices is said to cost, asked as the sheet asks
	for event_id in of_event:
		var asked := __waiting(base, of_event[event_id])
		var before := asked.fingerprints()
		told[event_id] = events.costs(asked)
		if asked.fingerprints() != before:
			fail_test(event_id + ": asking the cost changed the state")
	for row: EventChoice in rows:
		var at := "%s/%s" % [row.event_id, row.choice_id]
		var s := __waiting(base, of_event[row.event_id])
		var cost: EventSystem.Cost = told[row.event_id].get(row.choice_id)
		var had := __purses(s)
		events.apply_choice(row.choice_id, s)
		var has := __purses(s)
		var lost: Dictionary[String, int] = {}
		for pool: String in had:
			if roundi(had[pool] - has[pool]) > 0:
				lost[pool] = roundi(had[pool] - has[pool])
		if cost.paid != lost or cost.treasury != roundi(has["treasury"]):
			fail_test("%s: said %s and %d left, took %s and left %s" % [at, cost.paid, cost.treasury, lost, has["treasury"]])
		# read from the table too, so the two do not only agree with each other
		var gold := 0
		for op: String in row.effects.split(";", false):
			var p := op.strip_edges().split(":")
			if p[0] == "gold":
				gold += int(p[1])
			elif p[0] in ["decree", "loan"]:
				gold = 0
				break
		if gold < 0:
			priced += 1
			if int(cost.paid.get("treasury", 0)) != -gold:
				fail_test("%s: the table takes %d gold, the cost says %s" % [at, -gold, cost.paid])
	assert_gt(rows.size(), 300, "the tables are read")
	assert_gt(priced, 50, "and many choices take gold")


func test_a_choice_beyond_the_treasury_says_how_far_it_falls() -> void:
	var s := SuiteData.campaign(data, 42)
	s.metrics["treasury"] = 100.0
	s.court.open_event(PendingEvent._of("c0_06"))
	s.court.pending_event.offer("revoke")
	s.court.pending_event.offer("accept")
	var costs := events.costs(s)
	var revoke: EventSystem.Cost = costs["revoke"]
	var accept: EventSystem.Cost = costs["accept"]
	assert_eq(revoke.paid, {"treasury": 4500})
	assert_eq(revoke.treasury, -4400)
	assert_eq(revoke.short(), 4400)
	assert_has(revoke.minders, "char_duke_tomas", "the Duke loses his keys")
	assert_false(accept.paid.has("treasury"))
	assert_eq(accept.minders, [] as Array[String], "nobody is wronged by it")
	assert_eq(accept.short(), 0, "its goods leave the gold as it was")
	assert_eq(s.metrics["treasury"], 100.0)


func test_no_event_costs_nothing() -> void:
	var s := SuiteData.campaign(data, 42)
	s.court.close_event()
	assert_true(events.costs(s).is_empty())
