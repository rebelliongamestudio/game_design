extends GutTest
## `kernel.supply` (SupplyAnswers, docs/architecture/KERNEL_INTERFACE.md §6): the supply lines asked by a unit's
## code, checked against the rules the answers come from.

const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")

var k: Kernel
var codes: Array[String] = []
var towns: Array = []


func before_each() -> void:
	k = Kernel.new(SuiteData.repo())
	k.campaign_maker = SuiteData.campaign
	k.post(&"start_campaign", [11])
	k.step()
	codes.assign(Play.land_regiments(k.data).slice(0, 3))
	towns = TownStores.realm_towns(k.data, k.state)


func __edit(edit: Callable) -> void:
	k.post(&"fixture", [edit])
	k.step()


func __line(code: String, line_state: String, rate := 1200) -> void:
	__edit(func(s: GameState) -> void:
		s.march.set_line(code, SupplyLines._new_record(towns[0], rate, 1))
		s.march.line_to_write(code).state = line_state)


func test_a_unit_with_no_line() -> void:
	assert_eq(k.supply.town_of(codes[0]), "")
	assert_eq(k.supply.rate_of(codes[0]), int(k.data.bal("supply_rate_default")), "what a new line begins with")
	assert_true(k.supply.route_of(codes[0]).is_empty())


func test_a_line_as_it_stands() -> void:
	__line(codes[1], SupplyLines.FLOWING)
	__line(codes[0], SupplyLines.FLOWING)
	assert_eq([k.supply.town_of(codes[0]), k.supply.rate_of(codes[0])], [towns[0], 1200])
	assert_eq(k.supply.route_of(codes[0]), SupplyRoad.route_px(k.data, k.state, codes[0]))
	var sorted := [codes[0], codes[1]]
	sorted.sort()
	assert_eq(k.supply.lines_in(SupplyLines.FLOWING).keys(), sorted, "in code order")
	assert_true(k.supply.lines_in(SupplyLines.FLOWING).is_read_only())
	assert_eq(k.supply.lines_in(SupplyLines.CUT).size() + k.supply.lines_in(SupplyLines.FRONT).size(), 0)


## The map searches a road again when the key of its line is another.
func test_the_change_key_moves_with_the_line() -> void:
	__line(codes[0], SupplyLines.FLOWING)
	var was := k.supply.lines_in(SupplyLines.FLOWING)[codes[0]]
	__edit(func(s: GameState) -> void: s.day += 0)
	assert_eq(k.supply.lines_in(SupplyLines.FLOWING)[codes[0]], was, "a step that left the line alone")
	__edit(func(s: GameState) -> void: s.march.line_to_write(codes[0]).rate = 800)
	assert_ne(k.supply.lines_in(SupplyLines.FLOWING)[codes[0]], was)
	__edit(func(s: GameState) -> void: s.march.line_to_write(codes[0]).state = SupplyLines.CUT)
	assert_eq(k.supply.lines_in(SupplyLines.FLOWING).size(), 0)
	assert_eq(k.supply.lines_in(SupplyLines.CUT).keys(), [codes[0]])
	assert_eq(k.supply.cut_roads(), RoadCut.roads(k.data, k.state))
	__edit(func(s: GameState) -> void: s.march.line_to_write(codes[0]).state = SupplyLines.FRONT)
	assert_eq(k.supply.lines_in(SupplyLines.FRONT).keys(), [codes[0]], "drawn broken: its town lies ahead")
	assert_eq(k.supply.lines_in(SupplyLines.CUT).size(), 0, "a cut line is drawn by where it is cut")


func test_the_towns_that_may_supply() -> void:
	var rule := SupplyLines.mark_ahead(k.data, k.state, codes[0], SupplyLines.eligibility(k.data, k.state, codes[0]))
	var why := k.supply.towns_for(codes[0])
	assert_eq(why.size(), towns.size())
	for town: String in rule:
		assert_eq(why[town], rule[town], town)
		assert_eq(k.supply.towns_for(codes[0])[town], SupplyLines.may_supply(k.data, k.state, codes[0], town), town)
	assert_eq(Array(k.supply.nearest_first(codes[0], why)), SupplyLines.rear_order(k.data, k.state, codes[0], rule))


func test_a_town_must_serve_all_who_march_together() -> void:
	var dest := k.units.position_of(codes[1]) + Vector2(6, 0)
	var each: Array = codes.map(func(code: String) -> Dictionary:
		return SupplyLines.march_eligibility(k.data, k.state, code, dest))
	var together := k.supply.towns_for_march(codes, dest)
	for town: String in towns:
		var refused := each.filter(func(why: Dictionary) -> bool: return not Msg.is_ok(why[town]))
		assert_eq(together[town], refused[0][town] if not refused.is_empty() else Msg.ok(), town)
		var ahead := codes.filter(func(code: String) -> bool:
			return not Msg.is_ok(SupplyLines.mark_ahead(k.data, k.state, code, {town: Msg.ok()})[town]))
		assert_eq(Msg.is_ok(k.supply.may_keep(codes, town)), ahead.is_empty(), town)


func test_a_quote_is_what_the_rules_reckon() -> void:
	var here := SupplyLines.road_px(k.data, k.state, codes[0], towns[0])
	var dest := k.units.position_of(codes[0]) + Vector2(6, 0)
	var there := SupplyLines.road_between_px(k.data, towns[0], dest)
	for case: Array in [[k.supply.quote(codes[0], towns[0]), here], [k.supply.quote_to(codes[0], towns[0], dest), there]]:
		var way: SupplyAnswers.Quote = case[0]
		var km := SupplyLines.road_km(k.data, case[1])
		var loss := RoadLoss.of(k.data, k.state, codes[0], case[1]).whole(k.data, km)
		assert_eq([way.town, way.route, way.km, way.loss_permille, way.wagon_days],
			[towns[0], case[1], km, loss, SupplyLines.wagon_days(k.data, km)])
		assert_eq(k.supply.day_fee_milli(codes[0], 1000, way), SupplyLines.day_fee_milli(k.data, k.state, codes[0], 1000, km, loss))
		assert_eq(k.supply.stock_days(codes[0], 1000, way), TownStores.days_of_stock(k.state, towns[0],
			SupplyLines.month_sent(k.data, k.state, codes[0], 1000, loss)))
	var nobody := k.supply.quote_to("", towns[0], dest)
	assert_eq(nobody.loss_permille, RoadLoss._of_length(k.data, nobody.km), "the road's length alone")


func test_without_a_reign_there_is_no_line() -> void:
	var supply := SupplyAnswers.new(k.data, func() -> GameState: return null)
	assert_eq(supply.lines_in(SupplyLines.FLOWING).size(), 0)
	assert_eq(supply.town_of(codes[0]), "")
