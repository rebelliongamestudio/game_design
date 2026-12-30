extends SessionTest
const SuiteData := preload("res://tests/suite_data.gd")
## The council's and the province's granary (RealmOrders.granary) is the manor building of that name, begun on the
## crown's best manor for it at the building's own price and days.

const GRANARY := RealmOrders._GRANARY

var data: DataRepository
var state: GameState
var actions: ActionSystem


func before_each() -> void:
	data = SuiteData.repo()
	state = SuiteData.campaign(data, 42)
	actions = ActionSystem.new(data)


func __advice() -> Array:
	return SuggestionGenerator.new(data, actions)._candidates_for({"metric": "grain", "seat": "steward", "told": "grain",
		"value": 3497.0, "line": 12000.0}, state).filter(func(sug: Dictionary) -> bool: return sug["pitch_key"] == "build_granary")


func test_the_order_begins_the_building_at_its_own_price() -> void:
	var site := ManorBuildings.first_site(data, state, GRANARY)
	var before := state.metrics.duplicate()
	assert_true(actions.execute(RealmOrders.granary(data, state).request, state).ok)
	assert_true(ManorBuildings.is_building(state, site, GRANARY))
	assert_eq(state.land.works_under_way()[-1].days, data.manor_buildings[GRANARY].build_days)
	assert_eq(state.metrics["lord_civil"], before["lord_civil"] - data.manor_buildings[GRANARY].civil_cost)
	assert_eq(state.metrics["grain"], before["grain"], "no goods at once")


func test_it_stands_when_its_days_are_up() -> void:
	var site := ManorBuildings.first_site(data, state, GRANARY)
	assert_true(actions.execute(RealmOrders.granary(data, state).request, state).ok)
	for day in data.manor_buildings[GRANARY].build_days + 1:
		state.day += 1
		ManorBuildings.advance_works(data, state)
	assert_true(ManorBuildings.has_building(state, site, GRANARY))
	assert_eq(ManorBuildings.crown_building_effects(data, state)["grain"], data.manor_buildings[GRANARY].yields.grain)


## A typed order may leave the manor to the kernel, and may name the province.
func test_an_order_that_names_no_manor_takes_the_best() -> void:
	var site := ManorBuildings.first_site(data, state, GRANARY)
	var province := state.land.province_of(site)
	for params: Dictionary in [{"building": GRANARY}, {"building": GRANARY, "province": data.provinces[province].label}]:
		var live := state.copy()
		var request := ActionRequest.make("MANOR_BUILD", params)
		assert_eq(actions.validate(request, live), Msg.ok())
		assert_true(actions.execute(request, live).ok)
		assert_true(ManorBuildings.is_building(live, site, GRANARY))


func test_it_is_refused_where_no_manor_can_take_one() -> void:
	assert_eq(Msg.key_of(actions.validate(ActionRequest.make("MANOR_BUILD", {"building": GRANARY, "province": "Nowhere"}), state)),
		"order.refused.no_site", "a province nobody knows is not another one")
	for cell: int in ManorBuildings.grain_manors(data, state):
		ManorBuildings.build(data, state, cell, GRANARY, "test")
	var offer := RealmOrders.granary(data, state)
	assert_eq(Msg.key_of(actions.validate(offer.request, state)), "order.refused.no_site")
	assert_eq(__advice(), [], "and the council proposes none")
	assert_eq(Msg.key_of(actions.validate(ActionRequest.make("MANOR_BUILD", {"building": "palace of glass"}), state)), "order.refused.no_building")
	assert_eq(Msg.key_of(actions.validate(ActionRequest.make("BUILD_ECONOMIC", {"project": GRANARY}), state)), "order.refused.bad_project")


## What the Steward promises of the first harvest is what the harvest then counts.
func test_the_harvest_brings_what_the_steward_said() -> void:
	var offer: Dictionary = __advice()[0]
	assert_eq(Msg.key_of(offer["tradeoff"]), "order.tradeoff.granary_harvest")
	var share := int(str(offer["tradeoff"]["params"]["harvest"]).replace(",", ""))
	ManorBuildings.build(data, state, ManorBuildings.first_site(data, state, GRANARY), GRANARY, "test")
	var before := float(state.metrics["grain"])
	EventEffects.apply("harvest_works:the works", state, data)
	assert_eq(float(state.metrics["grain"]) - before, float(share))
	state.court.event_state_to_write()._raise_flag("c0_harvest_counted")
	assert_eq(Msg.key_of(__advice()[0]["tradeoff"]), "order.tradeoff.granary_works", "once it is counted nothing is said of it")


func test_no_more_is_promised_than_the_harvest_can_count() -> void:
	var fields := ManorBuildings.grain_manors(data, state)
	for cell: int in fields:
		ManorBuildings.build(data, state, cell, "mill", "test")
	assert_eq(ManorBuildings.harvest_share(data, state), 0)
	assert_eq(Msg.key_of(__advice()[0]["tradeoff"]), "order.tradeoff.granary_works")


## An advice is one kind of order, whichever manor it falls on.
func test_the_advice_rests_as_one_order() -> void:
	var key := SuggestionGenerator.order_key(__advice()[0]["request"])
	assert_true(actions.execute(__advice()[0]["request"], state).ok)
	assert_eq(SuggestionGenerator.order_key(__advice()[0]["request"]), key)
