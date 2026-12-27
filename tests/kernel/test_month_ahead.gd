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
	for code: String in s.regiments:
		Regiment.edit_of(s, code).house_service.owed = owed
	s.metrics["treasury"] = treasury
	return s


## Plays the month to its end; what MonthAhead said on each day of `asked`, against what the month did.
func __assert_foretold(s: GameState, asked: Array[int]) -> void:
	var engine := TickEngine.new(repo)
	var said: Dictionary[int, MonthAhead] = {}
	var report: TickReport = null
	while report == null:
		s.pending_event = null
		if s.day in asked:
			said[s.day] = MonthAhead.of(repo, s)
		var out := engine.resolve_day(s)
		assert_eq(out.status, Progress.COMPLETE)
		if out.status != Progress.COMPLETE:
			return
		report = out.report
	var owed := 0
	for code: String in s.regiments:
		owed += (s.regiments[code] as Regiment).house_service.owed
	assert_eq(said.size(), asked.size())
	for day in said:
		assert_eq(said[day].brings, roundi(report.purses["treasury"].gained()), "what it brings, asked on day %d" % day)
		assert_eq(said[day].unpaid, owed, "what stays unpaid, asked on day %d" % day)


func test_a_treasury_under_nothing_with_its_men_unpaid() -> void:
	var s := __reign(-51.0, 200)
	assert_true(MonthAhead.is_short(s))
	__assert_foretold(s, [1, 2, 15, 30])
	assert_eq(int(s.metrics["treasury"]), 0, "all that came in went to the men")
	assert_true(MonthAhead.is_short(s), "and they are still owed")


func test_a_treasury_under_nothing_that_the_month_fills() -> void:
	var s := __reign(-51.0, 0)
	__assert_foretold(s, [1, 30])
	assert_gt(s.metrics["treasury"], 0.0)
	assert_false(MonthAhead.is_short(s))


## The tribute, the last payment of the month, finds only what is left.
func test_with_a_loan_due_and_a_tribute() -> void:
	var s := __reign(-51.0, 0)
	ForeignCourts.set_tribute(repo, s, repo.resolve_realm("neighbor_realm"), 90000, 3)
	__assert_foretold(s, [1])
	assert_eq(int(s.metrics["treasury"]), 0)


func test_asking_changes_nothing() -> void:
	var s := __reign(-51.0, 200)
	var before := JSON.stringify(s.to_dict())
	MonthAhead.of(repo, s)
	assert_eq(JSON.stringify(s.to_dict()), before)


func test_a_treasury_with_gold_and_no_debts_is_not_short() -> void:
	assert_false(MonthAhead.is_short(__reign(800.0, 0)))
	assert_true(MonthAhead.is_short(__reign(800.0, 1)), "gold that is owed is not his to count on")
