extends GutTest
const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")
## What the king orders once he is told once (OrderLetters.file, CourierNews.news): an order of one day to
## several regiments brings one receipt, which names those that have it and has a line for each that has
## not, and one line of news as the couriers leave and as they arrive.

var repo: DataRepository
var s: GameState
var actions: ActionSystem
var army: Array[String] = []


func before_each() -> void:
	repo = SuiteData.repo()
	s = SuiteData.summoned(repo, SuiteData.campaign(repo, 42))
	s.post.couriers.clear()
	s.post.missives.clear()
	s.realm.treasury = 1000.0
	s.day = 5
	actions = ActionSystem.new(repo)
	army.assign(Play.land_regiments(repo, 200).filter(func(c: String) -> bool: return HouseMen.is_kings(repo, s, c)).slice(0, 8))
	assert_eq(army.size(), 8)


func __order(code: String, action := "ARMY_GARRISON", extra := {}) -> void:
	var request := ActionRequest.make(action, extra.merged({"regiment": code}))
	assert_eq(actions.validate(request, s), Msg.ok())
	assert_true(actions.execute(request, s).ok)


## The courier of regiment `code` arrives today, whatever his road.
func __arrives(code: String) -> CourierRide:
	var i := s.post.couriers.find_custom(func(c: Courier) -> bool: return c.target == code)
	var rider := s.post.couriers[i]
	s.post.couriers.remove_at(i)
	return CourierArrivals._deliver(repo, s, rider)


func __receipts() -> Array[Missive]:
	return s.post.missives.filter(func(m: Missive) -> bool: return m.kind == "receipt")


func __told(m: Missive) -> Array:
	return MissiveBoard._facts_of(repo, s, m).map(func(f: Missive.Fact) -> String: return Words.fact_line(NameAnswers._of(repo, s), f))


func __name(code: String) -> String:
	return Units.label_of(repo, code, s, code)


func test_one_order_to_eight_brings_one_receipt() -> void:
	for code in army:
		__order(code)
	for code in army.slice(0, 6):
		__arrives(code)
	assert_eq(__receipts().size(), 1)
	var letter := __receipts()[0]
	assert_eq(Words.text(NameAnswers._of(repo, s), letter.title), "Receipt — %s, %s and 4 more" % [__name(army[0]), __name(army[1])])
	var told := __told(letter)
	assert_eq(told[0], "Orders: Stand")
	assert_eq(told[1], "Ordered on: " + Words.text(NameAnswers._of(repo, s), Calendar.date_of_day(s.absolute_day())))
	assert_string_starts_with(told[2], "Reached: " + __name(army[0]))
	assert_eq(told.size(), 5, "the two who wait, a line each: %s" % [told])
	for i in 2:
		assert_string_starts_with(told[3 + i], __name(army[6 + i]) + ": a courier is on the way")
	__arrives(army[6])
	__arrives(army[7])
	assert_eq(__receipts().size(), 1)
	assert_eq(__told(__receipts()[0]).size(), 3, "all have it")


## A receipt of one regiment tells how it does, as ever.
func test_a_lone_order_tells_of_its_regiment() -> void:
	__order(army[0])
	__arrives(army[0])
	assert_eq(__receipts()[0].facts.map(func(f: Missive.Fact) -> String: return f.key),
		["orders", "given", "morale", "supplies", "wounded", "ground", "weather"])


func test_another_order_and_another_day_have_receipts_of_their_own() -> void:
	__order(army[0])
	__order(army[1], "ARMY_STANCE", {"stance": "hold"})
	__order(army[2])
	s.post.courier_to_write(s.post.couriers[2].id).issued -= 1
	for code in army.slice(0, 3):
		__arrives(code)
	assert_eq(__receipts().size(), 3)


## Regiments whose supply or load changed too have the march in common with the rest.
func test_what_some_are_also_told_stands_in_the_same_receipt() -> void:
	__order(army[0])
	__order(army[1], "SUPPLY_CARRY_SET", {"days": 10})
	__order(army[1])
	__arrives(army[0])
	__arrives(army[1])
	assert_eq(__receipts().size(), 1)
	assert_eq(__told(__receipts()[0]).slice(0, 2), ["Orders: Stand", "Orders: Carry 10 days"])


## Whoever has not had the order is named with the reason, and the letter is unread again.
func test_who_has_not_had_it_is_named_with_the_reason() -> void:
	for code in army.slice(0, 4):
		__order(code)
	__arrives(army[0])
	__arrives(army[1])
	MissiveLog.mark_read(s, __receipts()[0].id)
	__arrives(army[2])
	assert_true(__receipts()[0].opened, "one more has it: nothing the king must read again")
	Regiment.edit_of(s, army[3]).order_id = 999999
	__arrives(army[3])
	assert_eq(__receipts().size(), 1)
	assert_eq(__told(__receipts()[0]).back(), "%s: Newer orders stand: this one is set aside" % __name(army[3]))
	assert_false(__receipts()[0].opened)


func test_the_first_answer_may_be_a_refusal() -> void:
	__order(army[0])
	__order(army[1])
	Regiment.edit_of(s, army[0]).order_id = 999999
	__arrives(army[0])
	__arrives(army[1])
	assert_eq(__receipts().size(), 1)
	var told := __told(__receipts()[0])
	assert_eq(told.size(), 4, str(told))
	assert_eq(told[2], "Reached: " + __name(army[1]))
	assert_string_starts_with(told[3], __name(army[0]) + ": Newer orders")


func test_a_courier_lost_is_told_in_the_receipt() -> void:
	__order(army[0])
	__order(army[1])
	__arrives(army[0])
	s.post.courier_to_write(s.post.couriers[0].id).days = int(repo.bal("courier_max_days"))
	CourierArrivals.ride_day(repo, s)
	assert_eq(__told(__receipts()[0]).back(), "%s: not delivered: the courier never found it" % __name(army[1]))


## What no regiment answers by receipt, a decree, a summons, the wasting of a province, stands in none: neither while
## its courier rides nor when he is lost.
func test_a_receipt_tells_of_no_decree_summons_or_wasting() -> void:
	__order(army[0])
	__arrives(army[0])
	var before := __told(__receipts()[0])
	assert_eq(before[0], "Orders: Stand")
	for other: CourierOrder in [CourierOrder.Decree.new("none", "none", 1, "none"), CourierOrder.Summons.new("Harrow"),
			CourierOrder.new(CourierOrder.WASTE)]:
		var rider := CourierSystem.dispatch(repo, s, CourierKind.ORDINARY, army[1], other)
		assert_eq(__told(__receipts()[0]), before, other.action_code + " on its way")
		s.post.courier_to_write(rider.id).days = int(repo.bal("courier_max_days"))
		assert_eq(CourierArrivals.ride_day(repo, s).map(func(ride: CourierRide) -> String: return ride.what), [CourierRide.FUSE])
		assert_eq(__told(__receipts()[0]), before, other.action_code + " lost")


## A saved receipt still grows: it is found again by what it says.
func test_a_receipt_grows_after_a_save() -> void:
	__order(army[0])
	__order(army[1])
	__arrives(army[0])
	s = SuiteData.reloaded(s)
	__arrives(army[1])
	assert_eq(__receipts().size(), 1)


func test_the_news_says_it_once() -> void:
	for code in army:
		__order(code)
	var leaving := CourierNews.news(repo, CourierSystem.setting_out(repo, s, 0))
	assert_eq(leaving.size(), 1)
	assert_eq(Words.text(NameAnswers._of(repo, s), leaving[0]), "Couriers leave the capital for %s, %s and 6 more." % [__name(army[0]), __name(army[1])])
	var arrived: Array[CourierRide] = []
	for code in army:
		arrived.append(__arrives(code))
	assert_eq(CourierNews.news(repo, arrived).map(Msg.key_of), ["news.courier.many_delivered"])
	assert_eq(CourierNews.news(repo, [arrived[0]]).map(Msg.key_of), ["news.courier.delivered"])


## Given to regiments in a battle, who take it at once, it is one order too.
func test_an_order_taken_in_a_battle_is_one_too() -> void:
	Play.in_battle(s, army)
	for code in army:
		__order(code)
	assert_eq(__receipts().size(), 1)
	assert_true(s.post.couriers.is_empty())
