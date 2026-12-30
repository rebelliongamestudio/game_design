extends GutTest
const CrownSiege := preload("res://tests/crown_siege.gd")
const SuiteData := preload("res://tests/suite_data.gd")
## What the king orders before a town he besieges (SiegeOrders): how the men are divided and that it is
## stormed. Each is paid, rides to the siege's commander, says why it is refused, and is asked again when it arrives.

var siege: CrownSiege
var repo: DataRepository
var town := ""


## The two regiments lie before a town of `works`.
func _set_out(works: String) -> void:
	siege = CrownSiege.new(works)
	__lie_before_it()


func __lie_before_it() -> void:
	repo = siege.repo
	town = siege.town
	siege.besiege([siege.near, siege.far])
	siege.until_open()
	for _i: int in 6:
		if SiegeGround.stationed(repo, siege.state, Siege.of_town(siege.state, town)).size() == 2:
			return
		siege.day()


func _plan(alloc: Dictionary) -> ActionRequest:
	return ActionRequest.make("SIEGE_PLAN", {"town": town, "alloc": alloc})


func _storm() -> ActionRequest:
	return ActionRequest.make("SIEGE_ASSAULT", {"town": town})


func _pool() -> int:
	return SiegeTactics.pool(repo, siege.state, Siege.of_town(siege.state, town))


func test_an_order_needs_a_siege_of_ours() -> void:
	siege = CrownSiege.new()
	town = siege.town
	for order: ActionRequest in [_plan({"blockade": 1}), _storm()]:
		assert_eq(siege.give(order), Msg.make("order.refused.siege_none", {"town": town}))
	siege.besiege([siege.near])
	siege.day()
	assert_eq(siege.give(_storm()), Msg.make("order.refused.siege_none", {"town": town}), "on the road they lie before no town")


func test_the_plan_is_refused_with_its_reason() -> void:
	_set_out("walls")
	assert_eq(siege.give(_plan({"blockade": _pool() + 1})), Msg.make("siege.refused.too_many", {"planned": _pool() + 1, "men": _pool()}))
	assert_eq(Msg.key_of(siege.give(_plan({"ladders": -1}))), "siege.refused.not_whole")
	assert_eq(siege.record().alloc, {}, "nothing changed")


func test_the_men_are_divided_and_make_the_ladders() -> void:
	_set_out("walls")
	var before := float(siege.state.metrics["treasury"])
	assert_eq(siege.give(_storm()), Msg.make("order.refused.siege_no_way_in", {"town": town}), "no ladders, no breach")
	assert_eq(siege.give(_plan({"ladders": 200})), Msg.ok())
	assert_almost_eq(float(siege.state.metrics["treasury"]), before - OrderCost.gold_of(repo, "SIEGE_PLAN") - CourierKind.fee_of(repo, CourierKind.ORDINARY), 0.01)
	siege.day()
	assert_eq(siege.record().ladders, 200, "a day's work a man")
	repo.siege_tactics["walls"].ladder_man_days = 400
	siege.day()
	assert_true(SiegeStorm.possible(repo, siege.state, siege.record()))
	assert_eq(siege.give(_storm()), Msg.ok())
	assert_eq(siege.give(_storm()), Msg.make("order.refused.siege_storm_ordered", {"town": town}), "once is enough")


func test_the_kings_storm_is_fought_and_takes_the_town() -> void:
	_set_out("town")
	SuiteData.only_tier(repo, "defender_routed")
	assert_eq(siege.give(_storm()), Msg.ok(), "an open town at any time")
	siege.day()
	assert_true(siege.state.battles.is_empty(), "it goes in on the morrow")
	siege.day()
	var fought := siege.engine.day_battles.filter(func(e: BattleNews) -> bool: return e.kind == BattleNews.START and e.field.town == town)
	assert_eq(fought.size(), 1, "one battle at the town")
	for _i: int in 6:
		if siege.state.occupations.has(town):
			break
		siege.day()
	assert_eq(MapOwnership.town_holder(repo, siege.state, town), repo.resolve_realm("player_realm"))


## The notice of the king's storm says how his men go in and what the commander gives them.
func test_the_notice_of_a_storm_names_it() -> void:
	_set_out("town")
	var way := SiegeStorm.way_in(repo, siege.state, siege.record())
	assert_eq(way, Msg.make("siege.way_in.open"))
	assert_eq(siege.give(_storm()), Msg.ok())
	siege.day()
	assert_true(siege.record().assault, "it goes in on the morrow")
	SiegeStorm.day(repo, siege.state, [])   # the morning of it, before a blow is struck
	var battle := BattleContacts.battle_at(siege.state, town)
	assert_not_null(battle)
	var told := BattlePresentation.decision(repo, siege.state, {"kind": "encounter", "battle_id": battle.id, "token": "t"}) as DecisionView.Encounter
	assert_eq(told.storm, Msg.make("battle.storm.ours", {"town": town, "way": way}))
	var odds := SiegeStorm.fought_odds(repo, siege.state, battle)
	assert_eq(told.odds, SiegeLetters.odds_words("battle.storm.odds", odds))
	battle.town = ""
	told = BattlePresentation.decision(repo, siege.state, {"kind": "encounter", "battle_id": battle.id, "token": "t"}) as DecisionView.Encounter
	assert_eq([told.storm, told.odds], ["", ""], "a battle in the field is no storm")
	siege.record().breach = true
	assert_eq(SiegeStorm.way_in(repo, siege.state, siege.record()), Msg.make("siege.way_in.breach"))


func test_a_storm_thrown_back_waits_for_another_order() -> void:
	_set_out("town")
	SuiteData.only_tier(repo, "attacker_routed")
	assert_eq(siege.give(_storm()), Msg.ok())
	var told := 0
	for _i: int in 5:
		siege.day()
		told += siege.engine.day_siege.filter(func(e: WarNews) -> bool: return e.get("kind") == "siege_ours_repulsed").size()
	assert_eq(told, 1, "both were driven from the town, and that is told once")
	assert_not_null(siege.record(), "the siege goes on")
	assert_eq([siege.record().assault_due, siege.record().assault], [false, false], "nobody storms again by himself")


func test_a_courier_carries_it_to_the_commander_there() -> void:
	_set_out("town")
	siege.rides = true
	siege.state.couriers.clear()   # the letter that the siege is laid
	var lead := SiegeOrders.commander(repo, siege.state, town)
	var before := float(siege.state.metrics["treasury"])
	assert_eq(siege.give(_plan({"blockade": 100})), Msg.ok())
	assert_eq(siege.state.couriers.size(), 1)
	assert_eq(siege.state.couriers[0].target, lead)
	assert_almost_eq(float(siege.state.metrics["treasury"]),
		before - OrderCost.gold_of(repo, "SIEGE_PLAN") - CourierKind.fee_of(repo, CourierKind.ORDINARY), 0.01)
	assert_eq(siege.record().alloc, {}, "not before he arrives")
	var saved := GameState.from_dict(JSON.parse_string(JSON.stringify(siege.state.to_dict())))
	assert_eq(saved.to_dict(), siege.state.to_dict(), "a save keeps what he carries")
	for _i: int in 6:
		if siege.state.couriers.is_empty():
			break
		siege.day()
	assert_eq(siege.record().alloc.get("blockade"), 100)


## The king sees that his order to storm is on its way and when it arrives, and cannot pay for it twice.
func test_one_order_to_storm_rides_at_a_time() -> void:
	_set_out("town")
	siege.rides = true
	siege.state.couriers.clear()   # the letter that the siege is laid
	repo.balance["courier_base_km_per_day"] = 80.0
	assert_eq(siege.give(_storm()), Msg.ok())
	var days := CourierSystem.days_left(repo, siege.state, siege.state.couriers[0])
	var rides := Msg.make("order.refused.siege_storm_rides", {"town": town, "days": days})
	var paid := float(siege.state.metrics["treasury"])
	assert_eq(siege.give(_storm()), rides)
	assert_eq([siege.state.couriers.size(), float(siege.state.metrics["treasury"])], [1, paid], "nobody else sent, nothing paid")
	assert_eq(siege.give(_plan({"blockade": 100})), Msg.ok(), "another order rides all the same")
	var letter := Missive.new(SiegeLetters.KIND, "credible", siege.state.absolute_day(), MapTargets.on_map(repo, MapTarget.burg(town)), "", [])
	var offer := MissiveBoard.orders_of(repo, siege.state, letter)[0]
	assert_eq([offer.label, offer.error], [rides, rides], "every letter that offers the storm says so in its place")
	for _i: int in 10:   # the days he was told are a fair day's
		if siege.record().assault_due:
			break
		siege.day()
	assert_eq(siege.give(_storm()), Msg.make("order.refused.siege_storm_ordered", {"town": town}), "it is there")


## The news of an order that came too late says which and why.
func test_a_lapsed_order_says_why() -> void:
	_set_out("walls")
	var rider := Courier.new(900, "", SiegeOrders.commander(repo, siege.state, town))
	rider.orders.append(CourierOrder.Assault.new(town))
	var told := CourierArrivals.deliver(repo, siege.state, rider)
	assert_eq(CourierNews.headline(repo, told), Msg.make("news.courier.lapsed", {"regiment": rider.target,
		"why": Msg.make("order.refused.siege_no_way_in", {"town": town})}))


func test_an_order_is_asked_again_when_it_arrives() -> void:
	_set_out("walls")
	var lead := SiegeOrders.commander(repo, siege.state, town)
	var rider := Courier.new(900, "", lead)
	assert_eq(CourierArrivals.deliver_one(repo, siege.state, rider, CourierOrder.Assault.new(town)).type, Delivery.LAPSED,
		"the ladders are lost by now")
	var men := _pool()
	assert_eq(CourierArrivals.deliver_one(repo, siege.state, rider, CourierOrder.SiegePlan.new(town, {"ladders": 50, "blockade": men})).type,
		Delivery.DELIVERED)
	assert_eq([siege.record().alloc["blockade"], siege.record().alloc["ladders"]], [men, 0], "cut to the men there are, the blockade last")
	var late := Courier.new(899, "", lead)
	assert_eq(CourierArrivals.deliver_one(repo, siege.state, late, CourierOrder.SiegePlan.new(town, {"ladders": 1})).type, Delivery.STALE)


func test_the_commander_reckons_the_odds_by_the_men_he_sees() -> void:
	_set_out("walls")
	var id := Siege.of_town(siege.state, town)
	var odds := SiegeStorm.odds(repo, siege.state, id)
	assert_between(SiegeStorm.known_odds(repo, siege.state, id), 1, 999)
	SpySystem.fact_of(repo, "foe_troops").round_to = 20000
	assert_lt(SiegeStorm.known_odds(repo, siege.state, id), odds, "he takes the few there for many")
	assert_eq(SiegeStorm.odds(repo, siege.state, id), odds)
	siege.state.foes.clear()
	assert_eq(SiegeStorm.known_odds(repo, siege.state, id), -1, "nobody defends it")


func test_the_ways_to_the_siege_are_its_towns_card_and_its_besiegers() -> void:
	_set_out("walls")
	assert_eq(SiegeOrders.town_on_card(repo, siege.state, "burg", town), town)
	assert_eq(SiegeOrders.town_on_card(repo, siege.state, "army", siege.near), town)
	var other: String = siege.state.regiments.keys().filter(func(code: String) -> bool: return not code in [siege.near, siege.far])[0]
	assert_eq(SiegeOrders.town_on_card(repo, siege.state, "army", other), "")
	assert_eq(SiegeOrders.town_on_card(repo, siege.state, "province", town), "")


# --- A storm wants food -------------------------------------------------------------

func _feed(supplies: int, codes: Array = [siege.near, siege.far]) -> void:
	for code: String in codes:
		Regiment.edit_of(siege.state, code).supplies = supplies


func _told_off() -> Array:
	return siege.engine.day_siege.filter(func(e: WarNews) -> bool: return e.get("kind") == "siege_ours_storm_off")


func test_an_army_without_food_is_refused_the_storm() -> void:
	_set_out("town")
	var full := siege.state.regiments[siege.far].supplies
	var hungry := Msg.make("order.refused.siege_storm_no_food", {"town": town})
	_feed(0)
	var paid := float(siege.state.metrics["treasury"])
	assert_eq(siege.give(_storm()), hungry)
	assert_eq(float(siege.state.metrics["treasury"]), paid, "and nothing is paid")
	assert_eq(SiegePage.storm_quote(repo, siege.state, town).reason, hungry, "the page says it before the order is given")
	var letter := Missive.new(SiegeLetters.KIND, "credible", siege.state.absolute_day(), MapTargets.on_map(repo, MapTarget.burg(town)), "", [])
	assert_eq(MissiveBoard.orders_of(repo, siege.state, letter)[0].error, hungry, "and so does the letter")
	var said := SiegeLetters.camp_lines(repo, siege.state, siege.record()).map(func(line: Dictionary) -> String: return Msg.key_of(line))
	assert_has(said, "letter.siege.awaits_food")
	assert_does_not_have(said, "letter.siege.awaits_order")
	var rider := Courier.new(900, "", SiegeOrders.commander(repo, siege.state, town))
	assert_eq(CourierArrivals.deliver_one(repo, siege.state, rider, CourierOrder.Assault.new(town)).type, Delivery.LAPSED, "nor on arrival")
	_feed(full, [siege.far])
	assert_eq(siege.give(_storm()), Msg.ok(), "one regiment with food can storm")


func test_only_those_with_food_go_in() -> void:
	_set_out("town")
	assert_eq(siege.give(_storm()), Msg.ok())
	siege.day()
	_feed(0, [siege.near])
	SiegeStorm.day(repo, siege.state, [])
	assert_eq(BattleContacts.battle_at(siege.state, town).att.codes(), [siege.far])


func test_a_storm_that_is_ordered_is_off_when_the_food_runs_out() -> void:
	_set_out("town")
	assert_eq(siege.give(_storm()), Msg.ok())
	siege.day()
	assert_true(siege.record().assault, "it goes in on the morrow")
	_feed(0)
	siege.day()
	assert_true(siege.state.battles.is_empty(), "nobody goes to the wall")
	assert_eq([siege.record().assault_due, siege.record().assault], [false, false], "it is off, and wants a new order")
	assert_eq(_told_off().map(func(e: SiegeNews.StormOff) -> bool: return e.fought), [false])
	siege.day()
	assert_eq(_told_off(), [], "told once")


func test_a_storm_under_way_is_broken_off_when_nobody_in_it_has_food() -> void:
	siege = CrownSiege.new()
	siege.at_a_garrisoned_town()
	__lie_before_it()
	Siege.edit_of(siege.state, Siege.of_town(siege.state, town)).breach = true
	for guard: String in ArmyGround.defenders_of(repo, siege.state, town):
		Regiment.edit_of(siege.state, guard).stance = "hold"
	SuiteData.only_tier(repo, "attacker_checked")
	assert_eq(siege.give(_storm()), Msg.ok())
	siege.day()
	siege.day()
	assert_eq(siege.state.battles.size(), 1, "they fight")
	_feed(0)
	siege.day()
	assert_true(siege.state.battles.is_empty(), "nobody stands at the wall for days")
	var ends := siege.engine.day_battles.filter(func(e: BattleNews) -> bool: return e.kind == BattleNews.END)
	assert_eq(ends.map(func(e: BattleNews.Over) -> Array: return [e.why, e.winner]), [[BattleSystem.NO_FOOD, ""]])
	assert_eq(_told_off().map(func(e: SiegeNews.StormOff) -> bool: return e.fought), [true])
	assert_not_null(siege.record(), "the siege goes on")
	assert_eq([siege.record().assault_due, siege.record().assault], [false, false])
