extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
## MonthAhead: what the month is said to bring a treasury that cannot pay is what it brings.

var repo: DataRepository


func before_all() -> void:
	repo = SuiteData.repo()


## A month into a reign with the host called out: `owed` gold owed to each regiment, `treasury` in the chest.
func __reign(treasury: float, owed: int) -> GameState:
	var s := SuiteData.campaign(repo, 42)
	TickEngine.new(repo).advance(s)
	SuiteData.summoned(repo, s)
	for code: String in s.force.regiments:
		Regiment.edit_of(s, code).house_service.owed = owed
	s.realm.treasury = treasury
	return s


## Plays the month to its end; what MonthAhead said on each day of `asked`, against what the month did.
func __assert_foretold(s: GameState, asked: Array[int]) -> void:
	var engine := TickEngine.new(repo)
	var said: Dictionary[int, MonthAhead] = {}
	var report: TickReport = null
	while report == null:
		s.court.close_event()
		if s.day in asked:
			said[s.day] = MonthAhead.of(repo, s)
		var out := engine.resolve_day(s)
		assert_eq(out.status, Progress.COMPLETE)
		if out.status != Progress.COMPLETE:
			return
		report = out.report
	var owed := 0
	for code: String in s.force.regiments:
		owed += (s.force.regiments[code] as Regiment).house_service.owed
	assert_eq(said.size(), asked.size())
	for day in said:
		assert_eq(said[day].brings["treasury"], roundi(report.purses["treasury"].gained()), "what it brings, asked on day %d" % day)
		assert_eq(said[day].unpaid, owed, "what stays unpaid, asked on day %d" % day)


func test_a_treasury_under_nothing_with_its_men_unpaid() -> void:
	var s := __reign(-51.0, 200)
	assert_true(MonthAhead.is_short(s))
	__assert_foretold(s, [1, 2, 15, 30])
	assert_eq(int(s.realm.treasury), 0, "all that came in went to the men")
	assert_true(MonthAhead.is_short(s), "and they are still owed")


func test_a_treasury_under_nothing_that_the_month_fills() -> void:
	var s := __reign(-51.0, 0)
	__assert_foretold(s, [1, 30])
	assert_gt(s.realm.treasury, 0.0)
	assert_false(MonthAhead.is_short(s))


## The tribute, the last payment of the month, finds only what is left.
func test_with_a_tribute_to_pay() -> void:
	var s := __reign(-51.0, 0)
	ForeignCourts.set_tribute(repo, s, repo.resolve_realm("neighbor_realm"), 90000, 3)
	__assert_foretold(s, [1])
	assert_eq(int(s.realm.treasury), 0)


func test_asking_changes_nothing() -> void:
	var s := __reign(-51.0, 200)
	var before := JSON.stringify(s.to_dict())
	MonthAhead.of(repo, s)
	assert_eq(JSON.stringify(s.to_dict()), before)


func test_the_forecast_leaves_the_markets_alone() -> void:
	var s := __reign(800.0, 0)
	var work := s.copy()
	for piece: Callable in TickEngine.new(repo).purse_pieces(work):
		piece.call()
	assert_eq(work.market.fingerprints(), s.market.fingerprints())


func test_a_treasury_with_gold_and_no_debts_is_not_short() -> void:
	assert_false(MonthAhead.is_short(__reign(800.0, 0)))
	assert_true(MonthAhead.is_short(__reign(800.0, 1)), "gold that is owed is not his to count on")


## The purses whose month is settled at its end: what is foretold on any day is what comes.
const AT_THE_END: Array[String] = ["treasury", "grain", "lord_gold", "lord_civil"]


## A reign with no orders given: on the 15th of each of its first three months, the month foretold for
## each purse goes the way the month then goes. The stores the regiments draw on day by day are near
## it; the others all but exact.
func test_on_the_fifteenth_the_forecast_has_the_sign_of_the_month() -> void:
	var k := Kernel.new(repo)
	k.campaign_maker = SuiteData.campaign
	__run(k, &"start_campaign", [2])
	__run(k, &"next_tick")
	for month: int in [1, 2, 3]:
		var said: MonthAhead = null
		var report: TickReport = null
		while report == null:
			while k.state.court.pending_event != null:
				__run(k, &"apply_event_choice", [k.state.court.pending_event.choices[0].choice_id])
			if k.state.day == 15 and said == null:
				said = MonthAhead.of(repo, k.state)
			var out: DayReply = __run(k, &"advance_day")
			if out.status == Progress.BLOCKED:
				__run(k, &"resolve_battle_decision",
					[String(out.decision["token"]), DevOrders.unattended_choice(repo, k.state, out.decision)])
				continue
			assert_eq(out.status, Progress.COMPLETE)
			if out.status != Progress.COMPLETE:
				return
			if out.ticked:
				report = k.current_report
		for purse: String in Purses.ALL:
			var did := roundi(report.purses[purse].gained()) if report.purses.has(purse) else 0
			var told: int = said.brings[purse]
			var at := "%s in month %d: told %d, did %d" % [purse, month, told, did]
			assert_eq(signi(told), signi(did), at)
			assert_almost_eq(told, did, 20 if purse in AT_THE_END else 90, at)


func __run(k: Kernel, kind: StringName, args: Array = []) -> Variant:
	var id := k.post(kind, args)
	k.step()
	for m: Dictionary in k.drain_outbox():
		if int(m["id"]) == id:
			return m["reply"]
	return null


## `kernel.month` (MonthAnswers) says the same, and what it says of the month ahead writes nothing.
func test_the_kernel_answers_for_its_month() -> void:
	var k := Kernel.new(repo)
	k.post(&"adopt_state", [SuiteData.campaign(repo, 42)])
	k.step()
	assert_false(k.month.has_lived_one())
	assert_false(k.month.is_short())
	k.post(&"fixture", [func(s: GameState) -> void:
		s.tick = 3
		s.realm.treasury = 0.0])
	k.step()
	assert_true(k.month.has_lived_one())
	assert_true(k.month.is_short())
	var before := SaveLoad.state_hash(k.state)
	var ahead := k.month.ahead()
	while not ahead.step():
		pass
	assert_eq(ahead.brings, MonthAhead.of(repo, k.state).brings)
	assert_eq(SaveLoad.state_hash(k.state), before)
