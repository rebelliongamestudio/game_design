extends GutTest
## `kernel.orders` (OrderAnswers, docs/architecture/KERNEL_INTERFACE.md §6): what a view asks before an order
## is given, and about the WAR ROOM's drafts, is what the kernel's rules hold of it.

const SuiteData := preload("res://tests/suite_data.gd")

var k: Kernel
var codes: Array[String] = []


func before_each() -> void:
	k = Kernel.new(SuiteData.repo())
	__run(&"adopt_state", [SuiteData.campaign(k.data, 42)])
	codes = []
	for unit in k.units.of_realm(k.data.resolve_realm("player_realm")):
		if not unit.is_naval and k.units.day_march_m(unit.regiment_code) > 0:
			codes.append(unit.regiment_code)


func __run(kind: StringName, args: Array = []) -> void:
	k.post(kind, args)
	k.step()


## With money and without: the same reason under each offer, and the drill's price of today.
func test_offers_say_why_they_are_refused() -> void:
	for gold: float in [0.0, 10000.0]:
		__run(&"fixture", [func(s: GameState) -> void:
			s.metrics["treasury"] = gold
			s.metrics["strategic"] = gold])
		var asked := Companies.offers(k.data)
		var by_rule := Companies.offers(k.data)
		k.orders.fill_refusals(asked)
		ActionSystem.check_offers(by_rule, k.data, k.state)
		var why := func(offer: OrderOffer) -> Dictionary: return offer.error
		assert_eq(asked.map(why), by_rule.map(why))
		var drill := RealmOrders.drill(k.data, k.state)
		ActionSystem.check_offers([drill], k.data, k.state)
		assert_eq([k.orders.drill().label, k.orders.drill().error], [drill.label, drill.error])
		assert_eq(k.orders.drill().allowed(), gold > 0.0)


func test_the_terms_of_waste_land() -> void:
	var province: String = MapOwnership.provinces_of(k.data, k.state, k.data.resolve_realm("player_realm"))[0]
	var by_rule := ScorchedLand.terms(k.data, k.state, province)
	var card := k.orders.waste_terms(province)
	var row := func(fact: FactCard.Fact) -> Array: return [fact.code, fact.label, fact.text, fact.warns]
	assert_eq(card.facts.map(row), by_rule.facts.map(row))
	assert_gt(card.facts.size(), 0)


func test_units_that_march_together_stand_side_by_side() -> void:
	var from := {}
	for code in codes.slice(0, 3):
		from[code] = k.units.position_of(code)
	var dest := k.units.position_of(codes[0]) + Vector2(30.0, 10.0)
	var places := k.orders.places_abreast(from, [], dest)
	assert_eq(places, ArmyAbreast.places(k.data, k.state, from, [], dest))
	assert_eq(places.size(), 3)
	assert_eq(k.orders.places_abreast({codes[0]: from[codes[0]]}, [], dest).size(), 0, "one unit takes the point")


func test_the_war_rooms_drafts() -> void:
	assert_false(k.orders.has_drafts())
	assert_null(k.orders.draft_of(codes[0]))
	__run(&"plant_draft", [codes[0], WarDraft.halt()])
	assert_true(k.orders.has_drafts())
	var draft := k.orders.draft_of(codes[0])
	assert_true(WarDraft.same(draft, WarDraft.of(k.state, codes[0])))
	draft.order = WarDraft.MARCH
	assert_false(k.orders.draft_of(codes[0]).is_march(), "who asks holds a copy")


func test_without_a_reign_there_are_no_drafts() -> void:
	var orders := OrderAnswers.new(k.data, func() -> GameState: return null)
	assert_false(orders.has_drafts())
	assert_null(orders.draft_of("nobody"))


## An order as it stands: taken, refused for its price, for its place; a draft is held to its place alone.
func test_why_an_order_is_refused() -> void:
	var system := ActionSystem.new(k.data)
	var here := k.units.position_of(codes[0])
	var requests: Array[ActionRequest] = [ActionRequest.make("LEVY_RAISE"), ActionRequest.make("NO_SUCH_ORDER")]
	for step: Vector2 in [Vector2(20.0, 0.0), Vector2(-100000.0, 0.0)]:
		for code in codes.slice(0, 6):
			requests.append(ActionRequest.make("ARMY_MARCH", {"regiment": code, "x": here.x + step.x, "y": here.y + step.y}))
	var said := {}
	for gold: float in [10000.0, 0.0]:
		__run(&"fixture", [func(s: GameState) -> void: s.metrics["treasury"] = gold])
		for request in requests:
			var why := k.orders.refusal_of(request)
			assert_eq(why, system.validate(request, k.state), str(request.params))
			said[Msg.key_of(why)] = true
			if request.action_code == "ARMY_MARCH":
				assert_eq(k.orders.place_refusal_of(request), system.validate_place(request, k.state), str(request.params))
	assert_gt(said.size(), 2, "taken, and refused for more than one reason: %s" % [said.keys()])


func test_what_came_of_this_months_orders() -> void:
	assert_eq(k.orders.outcomes_this_month(), [] as Array[OrderOutcome])
	__run(&"fixture", [func(s: GameState) -> void:
		s.recent_outcomes.append(OrderOutcome.new("LAW_SET", Msg.make("order.law"), "", {"law": "tax_rate", "value": 4}))
		s.recent_outcomes.append(OrderOutcome.new("ARMY_DRILL"))])
	var told := k.orders.outcomes_this_month()
	assert_eq(told.map(func(o: OrderOutcome) -> String: return o.action_code), ["LAW_SET", "ARMY_DRILL"], "the oldest first")
	assert_eq(told[0].to_dict(), k.state.recent_outcomes[0].to_dict())
	told[0].params["value"] = 9
	assert_eq(int(k.state.recent_outcomes[0].params["value"]), 4, "a copy")
