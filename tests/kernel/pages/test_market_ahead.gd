extends GutTest
## The levers on a price and the look two months ahead (`kernel.market`: levers, ahead; MarketLever, MarketAhead):
## what it says is what the two months bring, what it offers can be given, and asking changes nothing.

const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")

const SEED := 44
## A month from which the look ahead's second month lies past the lean year (data/army/hazard_kinds.csv, Dearth).
const LAST_LEAN_TICK := 7

var k: Kernel


func before_each() -> void:
	k = __kernel()


func __kernel() -> Kernel:
	var out := Kernel.new(SuiteData.repo())
	out.campaign_maker = SuiteData.campaign
	__ask(out, &"start_campaign", [SEED])
	return out


func __ask(on: Kernel, kind: StringName, args: Array = []) -> Variant:
	var id := on.post(kind, args)
	on.step()
	for out in on.drain_outbox():
		if out["id"] == id:
			return out["reply"]
	return null


func __provinces() -> Array[String]:
	return k.market.provinces()


func __ahead(on: Kernel, code: String, pool: String, levers: Array[MarketLever] = []) -> MarketAhead:
	var out := on.market.ahead(code, pool, levers)
	var steps := 0
	while not out.step():
		steps += 1
		assert(steps < 10000)
	return out


## "" and every province, by pool -> the gold a cart two months on as things stand.
func __said(on: Kernel) -> Dictionary:
	var out := {}
	for code: String in [""] + Array(__provinces()):
		for pool: String in GoodWorth.POOLS:
			out["%s %s" % [code, pool]] = __ahead(on, code, pool).gold()
	return out


func __assert_came_to_pass(on: Kernel, said: Dictionary, what: String) -> void:
	for asked: String in said:
		var code := asked.get_slice(" ", 0)
		var pool := asked.get_slice(" ", 1)
		assert_almost_eq(on.market.gold_a_cart(code, pool), int(said[asked]), 1, "%s: %s" % [what, asked])


func __play_days(on: Kernel, months: int) -> void:
	var to := on.state.tick + months
	while on.state.tick < to:
		var reply: DayReply = __ask(on, &"advance_day")
		assert_eq(reply.status, Progress.COMPLETE)
		if reply.status != Progress.COMPLETE:
			return


func __at(levers: Array[MarketLever], kind: String, law := "", value := "") -> int:
	for i in levers.size():
		if levers[i].kind == kind and levers[i].law == law and (value == "" or levers[i].value == value):
			return i
	return -1


func __kinds(levers: Array[MarketLever]) -> Array:
	return levers.map(func(l: MarketLever) -> String:
		return l.kind if l.law == "" else "%s %s %s" % [l.kind, l.law, l.value])


func __set_stores(grain: int, strategic: int) -> void:
	__ask(k, &"fixture", [func(s: GameState) -> void:
		s.realm.set_figure("grain", grain)
		s.realm.set_figure("strategic", strategic)])


func test_two_months_on_is_what_two_months_bring() -> void:
	var said := __said(k)
	assert_gt(said.size(), 4)
	__ask(k, &"next_tick")
	__ask(k, &"next_tick")
	__assert_came_to_pass(k, said, "month by month")


func test_two_months_on_from_the_middle_of_a_month_is_what_the_days_bring() -> void:
	for day in 16:
		__ask(k, &"advance_day")
	assert_eq(k.state.day, 17)
	var said := __said(k)
	__play_days(k, 2)
	__assert_came_to_pass(k, said, "day by day")


func test_the_lean_years_end_is_known() -> void:
	while k.state.tick < LAST_LEAN_TICK:
		__ask(k, &"next_tick")
	assert_eq(k.state.country.hazards["dearth"].end, LAST_LEAN_TICK + 1)
	var said := __said(k)
	var lasting := __kernel()
	while lasting.state.tick < LAST_LEAN_TICK:
		__ask(lasting, &"next_tick")
	__ask(lasting, &"fixture", [func(s: GameState) -> void: s.country.hazard_to_write("dearth").end = -1])
	assert_gt(__ahead(lasting, "", "civil").gold(), int(said[" civil"]), "were it to go on, bread would be dearer")
	__ask(k, &"next_tick")
	__ask(k, &"next_tick")
	__assert_came_to_pass(k, said, "the harvest in between")


func test_a_look_ahead_leaves_the_state_as_it_was() -> void:
	var code := __provinces()[0]
	var before := SaveLoad.state_hash(k.state)
	var key := k.market.key()
	for where: String in ["", code]:
		var levers := k.market.levers(where, "civil")
		var ahead := __ahead(k, where, "civil", levers)
		assert_true(ahead.is_done())
	assert_eq(SaveLoad.state_hash(k.state), before)
	assert_eq(k.market.key(), key)


func test_the_look_ahead_is_taken_a_piece_at_a_time() -> void:
	var levers := k.market.levers("", "civil")
	var ahead := k.market.ahead("", "civil", levers)
	assert_false(ahead.is_done())
	assert_true(ahead.tells(), "there will be a figure")
	assert_eq(ahead.gold(), 0, "not yet")
	var steps := 0
	while not ahead.step():
		steps += 1
	assert_gt(steps, __provinces().size())
	assert_true(ahead.is_done())
	assert_true(ahead.step(), "nothing is left")
	assert_gt(ahead.gold(), 0)


## The page drops one when the markets move under it: it takes its copies of the state with it.
func test_a_look_ahead_left_half_way_is_let_go() -> void:
	var ahead := k.market.ahead("", "civil", k.market.levers("", "civil"))
	var held: WeakRef = weakref(ahead)
	for i in 3:
		ahead.step()
	assert_false(ahead.is_done())
	ahead = null
	assert_null(held.get_ref())


func test_a_province_without_a_market_has_no_levers_and_nothing_ahead() -> void:
	var abroad := k.state.land.provinces_of(k.data.resolve_realm("neighbor_realm"))[0]
	assert_eq(k.market.levers(abroad, "civil").size(), 0)
	var ahead := __ahead(k, abroad, "civil")
	assert_false(ahead.tells())
	assert_eq(ahead.gold(), 0)


func test_the_levers_of_a_province_and_of_the_realm() -> void:
	var code := __provinces()[0]
	var tariff := int(k.laws.decreed("tariff_rate"))
	var up := "appetite tariff_rate %d" % (tariff + 1)
	var down := "appetite tariff_rate %d" % (tariff - 1)
	assert_eq(__kinds(k.market.levers(code, "civil")),
		["goods", "road", "appetite grain_ration ration", up, down, "hands"])
	assert_eq(__kinds(k.market.levers(code, "strategic")), ["goods", "road", up, down])
	assert_eq(__kinds(k.market.levers("", "civil")), ["goods", "appetite grain_ration ration", up, down])
	assert_eq(__kinds(k.market.levers("", "strategic")), ["goods", up, down])


func test_a_lever_is_an_order_or_the_page_it_is_given_on() -> void:
	var code := __provinces()[0]
	for lever: MarketLever in k.market.levers(code, "civil"):
		match lever.kind:
			MarketLever.GOODS, MarketLever.ROAD:
				assert_eq(lever.opens, "")
				assert_not_null(lever.request)
			MarketLever.APPETITE:
				assert_eq(lever.opens, MarketLever.LAWS)
				assert_null(lever.request)
			MarketLever.HANDS:
				assert_eq(lever.opens, MarketLever.MANORS)
				assert_null(lever.request)
	var road := k.market.levers(code, "civil")[1]
	assert_eq(road.request.action_code, "BUILD_ECONOMIC")
	assert_eq(road.request.params, {"project": ProvinceRoads.PROJECT, "province": code})


func test_a_road_that_stands_and_a_law_that_is_decreed_are_no_levers() -> void:
	var code := __provinces()[0]
	__ask(k, &"fixture", [func(s: GameState) -> void:
		s.land.build_road(code, s.tick)
		var ration := LawDecree.new()
		ration.value = "ration"
		s.country.decree("grain_ration", ration)
		var highest := LawDecree.new()
		highest.value = "10"
		s.country.decree("tariff_rate", highest)])
	assert_eq(__kinds(k.market.levers(code, "civil")), ["goods", "appetite tariff_rate 9", "hands"])


func test_a_sale_is_of_whole_carts_that_the_crown_has_and_the_factor_takes() -> void:
	var code := __provinces()[0]
	var most := int(k.data.bal("market_lever_carts"))
	for pool: String in GoodWorth.POOLS:
		var cart := GoodsFigure.units_a_cart(pool, k.data)
		__set_stores(10 * most * 80, 10 * most * 80)
		var room := GoodsFactor.room(k.data, k.state, pool)
		var sale := k.market.levers(code, pool)[0]
		assert_eq(sale.request.action_code, "GOODS_SELL")
		assert_eq(sale.request.params, {"pool": pool, "gold": mini(most, room / cart) * cart, "market": code}, pool)
		__set_stores(cart * 3 + 7, cart * 3 + 7)
		assert_eq(k.market.levers(code, pool)[0].request.params["gold"], cart * 3, pool)
		__set_stores(cart - 1, cart - 1)
		sale = k.market.levers(code, pool)[0]
		assert_eq(sale.request.params["gold"], cart, "one cart, so that the order says why not")
		assert_eq(Msg.key_of(sale.refused), "order.refused.goods_stock_low", pool)


func test_every_lever_offered_can_be_given() -> void:
	var given := 0
	var refused := 0
	for poor: bool in [false, true]:
		if poor:
			__set_stores(0, 0)
			__ask(k, &"fixture", [func(s: GameState) -> void:
				s.realm.set_figure("lord_gold", 0)
				s.realm.set_figure("treasury", 0)])
		else:
			__set_stores(10000, 10000)
		for code: String in [""] + Array(__provinces().slice(0, 3)):
			for pool: String in GoodWorth.POOLS:
				for lever: MarketLever in k.market.levers(code, pool):
					if lever.kind == MarketLever.HANDS:
						assert_true(Msg.is_ok(lever.refused))
						continue
					var request := lever.request if lever.request != null \
						else ActionRequest.make("LAW_SET", {"law": lever.law, "value": lever.value})
					var what := "%s %s %s %s" % [code, pool, lever.kind, request.params]
					if not Msg.is_ok(lever.refused):
						refused += 1
						assert_eq(lever.refused, ActionSystem.new(k.data).validate(request, k.state), what)
						continue
					given += 1
					var trial := StateTx.trial(k.state)
					assert_true(ActionSystem.new(k.data).execute(request, trial).ok, what)
	assert_gt(given, 0)
	assert_gt(refused, 0)


func test_a_province_cut_off_refuses_trade_by_name() -> void:
	var code: String = __provinces().filter(func(c: String) -> bool: return k.state.land.seat_of(c) != "")[0]
	var seat := k.state.land.seat_of(code)
	var unit: String = Play.land_regiments(k.data, 200)[0]
	__set_stores(10000, 10000)
	__ask(k, &"fixture", [func(s: GameState) -> void:
		Play.place(k.data, s, unit, Play.town_m(k.data, seat), ArmySystem.ORDER_GARRISON)
		var siege := Siege.new()
		siege.town = seat
		siege.attacker = k.data.resolve_realm("player_realm")
		siege.units.assign([unit])
		s.siege.put("s", siege)])
	var levers := k.market.levers(code, "civil")
	assert_eq(Msg.key_of(levers[0].refused), "order.refused.market_cut_off")
	var ahead := __ahead(k, code, "civil", levers)
	assert_false(ahead.tells(0), "a refused lever has no figure")
	assert_eq(ahead.gold(0), 0)


func test_a_mill_has_no_figure() -> void:
	__ask(k, &"fixture", [func(s: GameState) -> void: s.realm.set_figure("lord_gold", 100000)])
	# a province where the crown has manors, so that the road may be built
	var code: String = __provinces().filter(func(c: String) -> bool:
		return Msg.is_ok(k.market.levers(c, "civil")[1].refused))[0]
	var levers := k.market.levers(code, "civil")
	var mill := __at(levers, MarketLever.HANDS)
	var ahead := __ahead(k, code, "civil", levers)
	assert_false(ahead.tells(mill))
	assert_eq(ahead.gold(mill), 0)
	assert_true(ahead.tells(__at(levers, MarketLever.ROAD)))
	assert_gt(ahead.gold(__at(levers, MarketLever.ROAD)), 0)


func test_a_sale_looks_cheaper_than_none_and_is_as_cheap_as_said() -> void:
	__set_stores(10000, 10000)
	var code := __provinces()[0]
	__ask(k, &"fixture", [func(s: GameState) -> void:
		var shelf := s.market.market_to_write(code).shelf("civil")
		shelf.stock = 0
		shelf.price = 1500])
	var levers := k.market.levers(code, "civil")
	var ahead := __ahead(k, code, "civil", levers)
	var sale := __at(levers, MarketLever.GOODS)
	assert_true(ahead.tells(sale))
	assert_lt(ahead.gold(sale), ahead.gold())
	__ask(k, &"fixture", [func(s: GameState) -> void:
		assert_true(ActionSystem.new(k.data).execute(levers[sale].request, s).ok)])
	__ask(k, &"next_tick")
	__ask(k, &"next_tick")
	assert_almost_eq(k.market.gold_a_cart(code, "civil"), ahead.gold(sale), 1)


func test_a_law_looks_as_it_is_once_every_courier_has_arrived() -> void:
	var levers := k.market.levers("", "civil")
	var ahead := __ahead(k, "", "civil", levers)
	var ration := __at(levers, MarketLever.APPETITE, "grain_ration")
	assert_lt(ahead.gold(ration), ahead.gold(), "rationed, the realm needs less")
	__ask(k, &"fixture", [func(s: GameState) -> void:
		LawDecrees.arrive_everywhere(k.data, s, "grain_ration", "ration")])
	__ask(k, &"next_tick")
	__ask(k, &"next_tick")
	assert_almost_eq(k.market.gold_a_cart("", "civil"), ahead.gold(ration), 1)
