extends GutTest
## The first month's lessons (docs/design/PROLOGUE_ACTS.md §3.8), played day by day: the thin
## ledger on the second day, the reeve's letter, and the Steward's account as the month closes.

const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")

var data: DataRepository
var engine: TickEngine
var s: GameState
## The reign after its opening month, played once: each test has a copy.
var __opened: GameState = null


func before_each() -> void:
	data = SuiteData.repo()
	data.balance["event_base_chance"] = 0.0
	engine = TickEngine.new(data)
	if __opened == null:
		__opened = SuiteData.campaign(data, 44)
		engine.advance(__opened)
	s = SuiteData.own_records(__opened.copy())
	assert_eq(PendingEvent.id_of(s.court.pending_event), "c0_01")


func after_each() -> void:
	TranslationServer.set_locale("en")


func __answer(choice: String) -> void:
	var out := EventSystem.new(data).apply_choice(choice, s)
	assert_not_null(out, choice)
	AnswerOrders.carry_out(engine.actions, s, out)


func __days(n: int) -> void:
	for i in n:
		assert_eq(engine.resolve_day(s).status, Progress.COMPLETE)


func __letters(kind: String) -> Array[Missive]:
	return s.post.missives.filter(func(m: Missive) -> bool: return m.kind == kind)


## What a letter says, in the current language.
func __told(m: Missive) -> String:
	return "\n".join(m.facts.map(func(f: Missive.Fact) -> String: return Words.fact_line(NameAnswers.of(data, s), f)))


func test_the_thin_ledger_opens_on_the_second_day_after_every_answer() -> void:
	for c: EventChoice in data.chapter_event_choices.filter(func(row: EventChoice) -> bool: return row.event_id == "c0_01"):
		assert_string_contains(c.effects, "schedule_day:c0_01m:1", c.choice_id)
	__answer("hear")
	__days(1)
	assert_eq(PendingEvent.id_of(s.court.pending_event), "c0_01m")
	assert_eq(s.absolute_day(), 2)


## The tax opens on the twentieth day; a scene of the day before puts it off, never past the day by which a
## decree still reaches the farthest town within the month.
func test_the_months_tax_opens_about_the_twentieth_day() -> void:
	for c: EventChoice in data.chapter_event_choices.filter(func(row: EventChoice) -> bool: return row.event_id == "c0_01"):
		assert_string_contains(c.effects, "schedule_day:c0_01t:19", c.choice_id)
	__answer("hear")
	__days(1)
	__answer("later")
	__days(5)
	__answer("send_grain")
	__days(12)
	assert_null(s.court.pending_event)
	s.court.event_state_to_write().last_day_beat = 19
	__days(1)
	assert_null(s.court.pending_event, "another scene opened yesterday")
	__days(1)
	assert_eq(PendingEvent.id_of(s.court.pending_event), "c0_01t")
	assert_eq(s.absolute_day(), 21)
	var told := EventSystem.new(data).apply_choice("show_me", s)
	assert_true(told.effects.any(func(e: Effect) -> bool: return e is Effect.Deed and (e as Effect.Deed).kind == "show_law"))
	engine.actions.execute(ActionRequest.make("LAW_SET", {"law": "tax_rate", "value": 6}), s)
	for rider in s.post.couriers:
		assert_lte(s.absolute_day() + 1 + CourierSystem.days_left(data, s, rider), Calendar.DAYS_PER_TICK, "a day later it still counts this month")


func test_a_king_who_has_changed_the_tax_is_not_told_of_it() -> void:
	__answer("hear")
	engine.actions.execute(ActionRequest.make("LAW_SET", {"law": "tax_rate", "value": 4}), s)
	__days(1)
	__answer("later")
	__days(5)
	__answer("send_grain")
	__days(18)
	assert_null(s.court.pending_event)


func test_it_is_left_out_for_a_king_who_has_built() -> void:
	__answer("hear")
	ManorBuildings.start_work(data, s, ManorBuildings.grain_manors(data, s)[0], "mill", "test")
	__days(3)
	assert_null(s.court.pending_event)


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
	assert_true(ActionSystem.new(data).execute(orders[0].request, s).ok)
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
	assert_true(ActionSystem.new(data).execute(hurry.request, s).ok)
	__days(26)
	assert_eq(s.tick, 2)
	var letters := __letters(MissiveLog.FIRST_ACCOUNT)
	assert_eq(letters.size(), 1)
	assert_eq(letters[0].facts.map(func(f: Missive.Fact) -> String: return f.key), ["own", "crown", "orders", "works", "next"])
	var works: Dictionary = ((letters[0].facts[3] as Missive.Said).told() as Dictionary)["params"]
	gut.p(__told(letters[0]))
	assert_gt(int(String(Words.text(NameAnswers.of(data, s), works["goods"])).replace(",", "")), int(String(Words.text(NameAnswers.of(data, s), works["without"])).replace(",", "")))
	assert_true(StoryWorks.site(data, s).stands, "the what-if left the realm as it was")
	TranslationServer.set_locale("zh")
	gut.p(__told(letters[0]))
	assert_false(__told(letters[0]).contains("{"))


func test_a_king_who_ordered_nothing_reads_a_shorter_account() -> void:
	__answer("hear")
	__days(1)
	__answer("later")
	__days(5)
	__answer("send_grain")
	__until("c0_01t", 13)
	__answer("leave_be")
	__days(11)
	var facts := __letters(MissiveLog.FIRST_ACCOUNT)[0].facts.map(func(f: Missive.Fact) -> String: return f.key)
	assert_false("works" in facts)
	assert_true("next" in facts)
	assert_eq(PendingEvent.id_of(s.court.pending_event), "c0_02", "the story goes on in its month")


func test_the_council_leaves_the_short_stores_to_the_ledger_for_a_month() -> void:
	assert_false(ConcernScanner._scan(s, data, null, 1000).any(func(c: Dictionary) -> bool: return c["metric"] == "grain"))
	s.tick = 2
	assert_true(ConcernScanner._scan(s, data, null, 1000).any(func(c: Dictionary) -> bool: return c["metric"] == "grain"))


# --- the men -------------------------------------------------------------------

## The reign on its seventh day, with a granary begun on the second or not.
func __at_the_road(build: bool) -> void:
	__answer("hear")
	__days(1)
	__answer("see_to_it" if build else "later")
	__days(5)
	assert_eq(PendingEvent.id_of(s.court.pending_event), "c0_01r" if build else "c0_01re")
	assert_eq(s.absolute_day(), 7)


## Plays on until `event_id` waits, at the most `most` days.
func __until(event_id: String, most: int) -> void:
	for i in most:
		if PendingEvent.id_of(s.court.pending_event) == event_id:
			return
		__days(1)
	assert_eq(PendingEvent.id_of(s.court.pending_event), event_id)


## As `__until`, each other scene on the way answered with the first answer it offers.
func __until_answering(event_id: String, most: int) -> void:
	for i in most:
		if PendingEvent.id_of(s.court.pending_event) == event_id:
			return
		__answer_first()
		__days(1)
	assert_eq(PendingEvent.id_of(s.court.pending_event), event_id)


## Answers each scene that waits, one behind another, with the first answer it offers.
func __answer_first() -> void:
	for i in 5:
		if s.court.pending_event != null:
			__answer(s.court.pending_event.choices[0].choice_id)


func test_the_foot_the_marshal_sends_arrive_fed_and_camp() -> void:
	__at_the_road(true)
	var code := StoryWorks.nearest(data, s, "infantry")
	var costs := EventSystem.new(data).costs(s, func(after: GameState, answer: OrderOutcome.OfEvent) -> void:
		AnswerOrders.carry_out(engine.actions, after, answer))
	assert_gt(int((costs["send_foot"] as EventSystem.Cost).paid.get("treasury", 0)), 0, "the price of the march is shown")
	__answer("send_foot")
	assert_true(StoryWorks._men_bound(data, s))
	__until("c0_01n", 12)
	assert_eq(StoryWorks._men_there(data, s), [code])
	assert_eq(SupplyLines.town_of(s, code), CapitalGuard.capital(data))
	assert_true(s.court.pending_event.offers("camp"))
	assert_false(s.court.pending_event.offers("stay"), "the works still go up")
	__answer("camp")
	__days(2)
	assert_true(CampSystem.lives_in(s.regiments[code]))


func test_men_called_back_march_to_the_capital() -> void:
	__at_the_road(false)
	__answer("send_foot")
	__until("c0_01n", 12)
	assert_true(s.court.pending_event.offers("stay"))
	assert_false(s.court.pending_event.offers("camp"), "nothing goes up there")
	var code := StoryWorks._first_there(data, s)
	__answer("call_back")
	__days(2)
	assert_eq(s.regiments[code].order, ArmySystem.ORDER_MARCH)
	assert_eq(StoryWorks._men_there(data, s), [] as Array[String])


## The reign with the foot sent by the Marshal, and `choice` said once they stand there.
func __with_the_foot_there(build: bool, choice: String) -> String:
	__at_the_road(build)
	__answer("send_foot")
	__until("c0_01n", 12)
	var code := StoryWorks._first_there(data, s)
	__answer(choice)
	return code


## Plays the story on to `day`, each scene answered with the first answer it offers and each battle left to itself;
## the fewest days of food that `code` had in hand.
func __play_to(day: int, code: String) -> int:
	var fewest := ArmyStores.NO_ONE_EATS
	for i in day - s.absolute_day():
		__answer_first()
		Play.day(engine, s, true)
		fewest = mini(fewest, __food(code))
	assert_eq(s.absolute_day(), day)
	return fewest


func __food(code: String) -> int:
	return ArmyStores.days_in_hand(s.regiments[code].supplies, ArmyStores.supply_use(data, Units.row(data, code, s), s))


## The camp was to last until the works were done: then the Marshal asks, and the men who come home are fed.
func test_the_camp_ends_with_the_works_and_the_men_eat() -> void:
	var code := __with_the_foot_there(true, "camp")
	__until_answering("c0_01h", 40)
	assert_true(StoryWorks.site(data, s).stands)
	assert_gt(__food(code), int(data.bal("supply_warn_town_days")), "asked long before their food is gone")
	__answer("home")
	assert_gte(__play_to(120, code), int(data.bal("army_supply_low_days")), "never hungry")
	assert_ne(SupplyLines.home_town(data, s, code), "", "in quarters")


## With nothing built he asks on the thirtieth day all the same.
func test_a_camp_with_nothing_to_watch_is_asked_about_too() -> void:
	var code := __with_the_foot_there(false, "stay")
	var since := s.absolute_day()
	__until_answering("c0_01hs", 40)
	assert_lte(s.absolute_day() - since, 30 + int(data.bal("beat_gap_days")))
	assert_gt(__food(code), int(data.bal("supply_warn_town_days")))
	__answer("home")
	__days(2)
	assert_eq(s.regiments[code].order, ArmySystem.ORDER_MARCH)


func test_nobody_asks_about_men_who_have_left() -> void:
	__with_the_foot_there(true, "camp")
	for request in StoryWorks._orders_home(data, s):
		engine.actions.execute(request, s)
	__play_to(60, StoryWorks.nearest(data, s, "infantry"))
	assert_false("c0_01h" in s.court.event_state.once or "c0_01hs" in s.court.event_state.once)


func test_horse_find_the_doors_shut() -> void:
	__at_the_road(true)
	__answer("show_me")
	for request in StoryWorks._orders_to_go(data, s, "cavalry"):
		engine.actions.execute(request, s)
	__until("c0_01nh", 12)


## Said and not ordered: the Marshal asks once, and the works are the later for it.
func test_the_marshal_asks_after_the_order_that_never_came() -> void:
	__at_the_road(true)
	__answer("show_me")
	__days(5)
	assert_eq(PendingEvent.id_of(s.court.pending_event), "c0_01a")
	var works := StoryWorks.site(data, s)
	var left := ManorBuildings.work_days_left(data, s, works.cell, works.building)
	__answer("let_be")
	assert_gte(ManorBuildings.work_days_left(data, s, works.cell, works.building), left + 4)
	__days(19)
	assert_false("c0_01n" in s.court.event_state.once, "nobody went, and nobody writes")


func test_he_does_not_ask_while_the_men_are_on_their_way() -> void:
	__at_the_road(true)
	__answer("show_me")
	__days(4)
	for request in StoryWorks._orders_to_go(data, s, "infantry"):
		engine.actions.execute(request, s)
	__days(1)
	assert_null(s.court.pending_event)
	__until("c0_01n", 10)


func test_the_key_is_asked_for_once_the_granary_stands() -> void:
	__at_the_road(true)
	__answer("send_grain")
	__until("c0_01t", 13)
	__answer("leave_be")
	var works := StoryWorks.site(data, s)
	__days(ManorBuildings.work_days_left(data, s, works.cell, works.building) - 1)
	assert_null(s.court.pending_event)
	__until("c0_01k", 3)
	assert_gte(s.absolute_day(), 20 + int(data.bal("beat_gap_days")), "not on the heels of the month's tax")
	assert_true(StoryWorks.site(data, s).stands)


func test_the_key_is_not_offered_once_the_valleys_are_settled() -> void:
	__at_the_road(false)
	__answer("send_grain")
	s.court.event_state_to_write().flags.append("c0_warden_crown")
	ManorBuildings.build(data, s, ManorBuildings.grain_manors(data, s)[0], "granary", "test")
	__days(4)
	assert_null(s.court.pending_event)


func test_the_marshal_writes_of_the_horse_fairs() -> void:
	__at_the_road(false)
	__answer("send_grain")
	__days(19)
	var letters := __letters(MissiveLog.HORSE_FAIR)
	assert_eq(letters.size(), 1)
	assert_eq(letters[0].facts.size(), 2)
	for locale: String in ["en", "zh"]:
		TranslationServer.set_locale(locale)
		gut.p(__told(letters[0]))
		assert_false(__told(letters[0]).contains("{"))
