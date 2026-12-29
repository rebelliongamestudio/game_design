extends GutTest
## The first month's lessons in the land (docs/design/PROLOGUE_ACTS.md §3.8), played day by day: the thin
## ledger on the second day, the reeve's letter, and the Steward's account as the month closes.

const SuiteData := preload("res://tests/suite_data.gd")

var data: DataRepository
var engine: TickEngine
var s: GameState


func before_each() -> void:
	data = SuiteData.repo()
	data.balance["event_base_chance"] = 0.0
	engine = TickEngine.new(data)
	s = SuiteData.campaign(data, 44)
	engine.advance(s)
	assert_eq(PendingEvent.id_of(s.pending_event), "c0_01")


func after_each() -> void:
	TranslationServer.set_locale("en")


func __answer(choice: String) -> void:
	assert_not_null(EventSystem.new(data).apply_choice(choice, s), choice)


func __days(n: int) -> void:
	for i in n:
		assert_eq(engine.resolve_day(s).status, Progress.COMPLETE)


func __letters(kind: String) -> Array[Missive]:
	return s.missives.filter(func(m: Missive) -> bool: return m.kind == kind)


## What a letter says, in the current language.
func __told(m: Missive) -> String:
	return "\n".join(m.facts.map(func(f: Missive.Fact) -> String: return Words.fact_line(data, s, f)))


func test_the_thin_ledger_opens_on_the_second_day_after_every_answer() -> void:
	for c: EventChoice in data.chapter_event_choices.filter(func(row: EventChoice) -> bool: return row.event_id == "c0_01"):
		assert_string_contains(c.effects, "schedule_day:c0_01m:1", c.choice_id)
	__answer("hear")
	__days(1)
	assert_eq(PendingEvent.id_of(s.pending_event), "c0_01m")
	assert_eq(s.absolute_day(), 2)


func test_it_is_left_out_for_a_king_who_has_built() -> void:
	__answer("hear")
	ManorBuildings.start_work(data, s, ManorBuildings.grain_manors(data, s)[0], "mill", "test")
	__days(3)
	assert_null(s.pending_event)


func test_the_steward_builds_a_granary_where_the_most_people_are() -> void:
	__answer("hear")
	__days(1)
	var site: int = ManorBuildings.grain_manors(data, s)[0]
	var stores := float(s.metrics["lord_civil"])
	__answer("see_to_it")
	assert_true(ManorBuildings.is_building(s, site, "granary"))
	assert_eq(float(s.metrics["lord_civil"]), stores - float(data.manor_buildings["granary"].civil_cost))


## The reeve writes once, with an order the king can give, and names the days that are left.
func test_the_reeve_writes_of_the_first_works() -> void:
	__answer("hear")
	__days(1)
	__answer("see_to_it")
	__days(2)
	assert_eq(__letters(MissiveLog.FIRST_WORKS).size(), 0)
	__days(1)
	var letters := __letters(MissiveLog.FIRST_WORKS)
	assert_eq(letters.size(), 1)
	assert_eq(s.absolute_day(), 5)
	var site := StoryWorks.site(data, s)
	assert_eq(letters[0].subject.cell, site.cell)
	var days := ManorBuildings.work_days_left(data, s, site.cell, site.building)
	assert_string_contains(__told(letters[0]), "%d days" % days)
	var orders := MissiveBoard.orders_of(data, s, letters[0])
	assert_eq(orders.size(), 1)
	assert_true(ActionSystem.new(data).try_execute(orders[0].request, s).ok)
	assert_eq(ManorBuildings.work_days_left(data, s, site.cell, site.building), days - int(data.bal("manor_rush_days_per_click")))
	__days(2)
	assert_eq(__letters(MissiveLog.FIRST_WORKS).size(), 1, "once")


## The account says what the building made against what the manor would have given without it.
func test_the_steward_accounts_for_the_month() -> void:
	__answer("hear")
	__days(1)
	__answer("see_to_it")
	__days(3)
	var hurry := MissiveBoard.orders_of(data, s, __letters(MissiveLog.FIRST_WORKS)[0])[0]
	assert_true(ActionSystem.new(data).try_execute(hurry.request, s).ok)
	__days(26)
	assert_eq(s.tick, 2)
	var letters := __letters(MissiveLog.FIRST_ACCOUNT)
	assert_eq(letters.size(), 1)
	assert_eq(letters[0].facts.map(func(f: Missive.Fact) -> String: return f.key), ["own", "crown", "orders", "works", "next"])
	var works: Dictionary = ((letters[0].facts[3] as Missive.Said).told() as Dictionary)["params"]
	gut.p(__told(letters[0]))
	assert_gt(int(String(Words.text(data, s, works["goods"])).replace(",", "")), int(String(Words.text(data, s, works["without"])).replace(",", "")))
	assert_true(StoryWorks.site(data, s).stands, "the what-if left the realm as it was")
	TranslationServer.set_locale("zh")
	gut.p(__told(letters[0]))
	assert_false(__told(letters[0]).contains("{"))


func test_a_king_who_ordered_nothing_reads_a_shorter_account() -> void:
	__answer("hear")
	__days(1)
	__answer("later")
	__days(29)
	var facts := __letters(MissiveLog.FIRST_ACCOUNT)[0].facts.map(func(f: Missive.Fact) -> String: return f.key)
	assert_false("works" in facts)
	assert_true("next" in facts)
	assert_eq(PendingEvent.id_of(s.pending_event), "c0_02", "the story goes on in its month")


func test_the_council_leaves_the_short_stores_to_the_ledger_for_a_month() -> void:
	assert_false(ConcernScanner.scan(s, data, null, 1000).any(func(c: Dictionary) -> bool: return c["metric"] == "grain"))
	s.tick = 2
	assert_true(ConcernScanner.scan(s, data, null, 1000).any(func(c: Dictionary) -> bool: return c["metric"] == "grain"))
