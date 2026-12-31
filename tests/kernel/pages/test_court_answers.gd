extends GutTest
## `kernel.court` (CourtAnswers, docs/architecture/KERNEL_INTERFACE.md §6): what a view asks about the council
## is what the kernel's rules hold of it, in the same order.

const SuiteData := preload("res://tests/suite_data.gd")

var data: DataRepository
var k: Kernel


func before_each() -> void:
	data = SuiteData.repo()
	k = Kernel.new(data)
	__reign(42)


func __run(kind: StringName, args: Array = []) -> void:
	k.post(kind, args)
	k.step()


func __reign(seed_value: int) -> void:
	__run(&"adopt_state", [SuiteData.campaign(data, seed_value)])


## The months of a reign, with nothing left to decide; `check` after each.
func __months(count: int, check: Callable) -> void:
	for month in count:
		__run(&"next_tick")
		__run(&"fixture", [func(s: GameState) -> void: s.court.close_event()])
		check.call("month %d" % month)


func __lose(seats: Array[String]) -> void:
	__run(&"fixture", [func(s: GameState) -> void:
		for seat in seats:
			EventEffects.apply("leave_court:%s:gone" % s.people.council[seat], s, data)])


static func __asked(offers: Array[OrderOffer]) -> Array:
	return offers.map(func(offer: OrderOffer) -> Array:
		return [offer.request.action_code, offer.request.params, offer.label, offer.error])


## The concerns and the proposals come in the council's order, which is the order the king hears them in.
func test_the_councils_matters_month_by_month() -> void:
	var heard := {"concerns": 0, "proposals": 0, "remarks": 0}
	for seed_value: int in [42, 7]:
		__reign(seed_value)
		__months(3, func(when: String) -> void:
			var report := k.current_report
			var matters := k.court.matters(report)
			var concerns := ConcernScanner.today(k.state, data, report)
			var proposals := SuggestionGenerator.today(data, k.state, report, concerns)
			assert_eq(StateRecord.save_list(matters.concerns), StateRecord.save_list(concerns), when)
			assert_eq(matters.proposals.keys(), proposals.keys(), when)
			for key in proposals:
				assert_eq(matters.proposals[key].seat, proposals[key].seat, "%s, %s" % [when, key])
				assert_eq(matters.proposals[key].tradeoff, proposals[key].tradeoff, "%s, %s" % [when, key])
				assert_true(k.court.still_holds(proposals[key]), "%s, %s" % [when, key])
			for who: String in k.state.people.council.values():
				var remark: Variant = k.court.remark_of(report.tick, who)
				assert_true(remark == Remarks.of(data, k.state, report.tick, who), "%s, %s" % [when, who])
				heard["remarks"] += 0 if Msg.is_blank(remark) else 1
			heard["concerns"] += concerns.size()
			heard["proposals"] += proposals.size())
	assert_gt(int(heard["concerns"]), 0)
	assert_gt(int(heard["proposals"]), 0)


func test_an_order_the_crown_can_no_longer_give_does_not_hold() -> void:
	__run(&"next_tick")
	var proposals: Array = k.court.matters(k.current_report).proposals.values()
	__run(&"fixture", [func(s: GameState) -> void: s.realm.treasury = -100000.0])
	for proposal: Suggestion in proposals:
		assert_eq(k.court.still_holds(proposal), SuggestionGenerator.holds(data, k.state, proposal))


func test_whether_the_council_proposes() -> void:
	var said := []
	for tick in range(10, 16):
		__run(&"fixture", [func(s: GameState) -> void: s.tick = tick])
		assert_eq(k.court.proposes_orders(), CouncilPhase.of(data, k.state).proposes, "tick %d" % tick)
		assert_eq(k.court.begins_to_remind(), CouncilPhase.begins_to_remind(data, k.state), "tick %d" % tick)
		said.append([k.court.proposes_orders(), k.court.begins_to_remind()])
	assert_has(said, [true, false], "it proposes in its first year")
	assert_has(said, [false, true], "says when it stops")
	assert_eq(said.back(), [false, false], "and only reminds from then on")


## Chairs empty one after another: who can be asked, at what price and in what order.
func test_empty_chairs() -> void:
	__run(&"fixture", [func(s: GameState) -> void: s.tick = 14])
	var filled := 0
	for gone: Array[String] in [[] as Array[String], ["chancellor"] as Array[String], ["marshal", "steward"] as Array[String]]:
		__lose(gone)
		assert_eq(k.court.empty_chairs(), CouncilSeats.on_view(data, k.state))
		var asked: Array[String] = []
		for seat: String in data.seats:
			var rows := CouncilSeats.open_rows(data, k.state, seat).map(func(row: SeatCandidate) -> String: return row.candidate)
			assert_eq(k.court.candidates_for(seat), rows, seat)
			if not rows.is_empty():
				asked.append(seat)
			var by_rule := CouncilSeats.offers(data, k.state, seat)
			ActionSystem.check_offers(by_rule, data, k.state)
			assert_eq(__asked(k.court.seat_offers(seat)), __asked(by_rule), seat)
			filled += by_rule.size()
			assert_eq(k.court.spokesman_for(seat),
				String(k.state.people.council.get(EmptySeats.speaker(data, k.state, seat), "")), seat)
		assert_eq(asked, CouncilSeats.to_fill(data, k.state), "the seats the model is told of")
	assert_gt(filled, 0)


## A quarrel over a levy, and over a decree that can still be taken back.
func test_a_debate_and_the_kings_answers() -> void:
	assert_null(k.court.debate())
	assert_eq(k.court.debate_answers(0).size(), 0)
	__run(&"fixture", [func(s: GameState) -> void:
		s.realm.treasury = 10000.0
		s.realm.strategic = 10000.0])
	__run(&"try_execute", [ActionRequest.make("LEVY_RAISE")])
	__same_debate(false)
	var rate := int(LawSystem.decreed(data, k.state, "tax_rate"))
	__run(&"fixture", [func(s: GameState) -> void: s.court.close_debate()])
	__run(&"try_execute", [ActionRequest.make("LAW_SET", {"law": "tax_rate", "value": str(rate + 1)})])
	__run(&"fixture", [func(s: GameState) -> void:
		var over := CouncilDebate.new()
		over.favours = String(s.people.council["steward"])
		over.opposes = String(s.people.council["marshal"])
		over.order = "LAW_SET"
		over.law = "tax_rate"
		over.was = rate
		over.axis = AuthoredPerson.AXES[0]
		over.since_day = s.country.law_decree["tax_rate"].day
		over.label = LawRule.phrase("tax_rate", s.country.law_decree["tax_rate"].value)
		s.court.open_debate(over)])
	__same_debate(true)


func __same_debate(withdraws: bool) -> void:
	var debate := k.court.debate()
	assert_not_null(debate)
	assert_eq(debate.to_dict(), k.state.court.debate.to_dict())
	var answers := k.court.debate_answers(debate.since_day)
	assert_eq(__asked(answers), __asked(CouncilDebates.offers(k.state, debate.since_day)))
	assert_eq(CouncilDebates.can_withdraw(answers), withdraws)
	assert_eq(k.court.debate_answers(debate.since_day + 1).size(), 0, "that one is over")
	debate.favours = "nobody"
	assert_ne(k.court.debate().favours, "nobody", "who asks holds a copy")


## What the scenes, the cards and the realm's page read of the story and the realm.
func test_the_story_before_the_crown() -> void:
	__months(3, func(when: String) -> void:
		assert_eq(k.court.scene_words(), CouncilSeats.spoken_of(k.state).merged(StoryWorks.words(data, k.state)), when)
		assert_true(k.court.scene_words().has("the_steward"), when)
		assert_true(k.court.title_card_due() == ChapterCards.due(data, k.state), when)
		assert_eq(k.court.worries("unrest"),
			ConcernScanner.worries(k.state, data, "unrest", RealmFigures.now(data, k.state, "unrest")), when)
		assert_null(k.court.war_preparation(), when)
		assert_false(k.court.is_crown_lost(), when))
	__run(&"fixture", [func(s: GameState) -> void: s.realm.unrest = 100.0])
	assert_true(k.court.worries("unrest"))


func test_who_holds_the_seats() -> void:
	__lose(["steward"])
	var seats := k.court.seats()
	assert_eq(Dictionary(seats), Dictionary(k.state.people.council), "the empty ones too")
	assert_eq(seats.keys(), k.state.people.council.keys(), "in the council's order")
	assert_eq(k.court.holder_of("marshal"), k.state.people.council["marshal"])
	assert_eq(k.court.holder_of("steward"), "")
	assert_eq(k.court.holder_of("no such seat"), "")
	seats["marshal"] = "you"
	assert_ne(k.court.holder_of("marshal"), "you", "a copy")


func test_the_event_before_the_crown() -> void:
	__run(&"fixture", [func(s: GameState) -> void: s.court.close_event()])
	assert_eq(k.court.event_waiting(), "")
	assert_null(k.court.event())
	__run(&"fixture", [func(s: GameState) -> void:
		s.court.open_event(PendingEvent._of("ev_test", "a title"))
		s.court.pending_event.offer("yes", "Yes")])
	assert_eq(k.court.event_waiting(), "ev_test")
	var event := k.court.event()
	assert_eq(event.to_dict(), k.state.court.pending_event.to_dict())
	event.offer("no", "No")
	assert_false(k.state.court.pending_event.offers("no"), "a copy")


func test_whom_the_king_has_heard() -> void:
	var marshal := k.court.holder_of("marshal")
	assert_false(k.court.was_heard(marshal))
	__run(&"fixture", [func(s: GameState) -> void: s.court.hear([marshal])])
	assert_true(k.court.was_heard(marshal))
	assert_false(k.court.was_heard(k.court.holder_of("steward")))
	assert_false(k.court.is_heard_out())
	__run(&"fixture", [func(s: GameState) -> void: s.court.hear([], true)])
	assert_true(k.court.is_heard_out())
	assert_true(k.court.was_heard(k.court.holder_of("steward")), "with the whole council")


func test_the_phase_the_king_keeps_the_council_to() -> void:
	assert_false(k.court.keeps_to_a_phase())
	__run(&"keep_council_phase", [CouncilPhase.GUIDED])
	assert_true(k.court.keeps_to_a_phase())
