extends GutTest
## The crown's trade at the provinces' markets (CrownTrade, ECONOMY_SYSTEM.md §10): what it pays for goods and gets
## for them, what a market keeps for its people, what an order moves on the shelves, and that no round trip between
## markets is a sure profit.

const SuiteData := preload("res://tests/suite_data.gd")
const Play := preload("res://tests/invasion_play.gd")
const ME := CrownTrade.REALM
const SIZES: Array[int] = [200, 500, 1000]
const QUIET_MONTHS := 36
## A sale is never paid over the cheapest purchase in the realm, but a purchase that empties the cheapest market
## raises that market's price at the month's end, and with it what a sale may be paid elsewhere. The most a
## round trip gains by it, in gold, before the two orders' fees.
const LIFTED_CAP_GOLD := 5

var repo: DataRepository
var state: GameState
var sys: ActionSystem


func before_each() -> void:
	repo = SuiteData.repo()
	state = SuiteData.campaign(repo, 44)
	sys = ActionSystem.new(repo)
	state.realm.treasury = 100000.0
	state.realm.grain = 100000.0
	state.realm.strategic = 100000.0
	for code: String in __provinces():
		for pool: String in GoodWorth.POOLS:
			__shelf(code, pool).price = ProvinceMarket.BASE_PRICE
			__shelf(code, pool).causes.clear()


func __provinces(of: GameState = null) -> Array[String]:
	var out := (state if of == null else of).land.provinces_of(repo.resolve_realm("player_realm"))
	out.sort()
	return out


func __shelf(code: String, pool: String, of: GameState = null) -> MarketShelf:
	return (state if of == null else of).market.market_to_write(code).shelf(pool)


func __need(code: String, pool: String) -> int:
	return ProvinceMarkets.need_of(repo, state, code, pool)


## The province whose civil need is nearest to `units`.
func __province_needing(units: int) -> String:
	var best := ""
	for code: String in __provinces():
		if best == "" or absi(__need(code, "civil") - units) < absi(__need(best, "civil") - units):
			best = code
	return best


func __order(code: String, params: Dictionary) -> OrderOutcome:
	return sys.execute(ActionRequest.make(code, params), state)


func __refusal(code: String, params: Dictionary) -> String:
	return Msg.key_of(sys.validate(ActionRequest.make(code, params), state))


## A month of the markets and of the factor, and no day of the realm.
func __month(of: GameState) -> void:
	ProvinceMarkets.settle_month(repo, of, [])
	GoodsFactor.settle_month(repo, of)
	of.tick += 1


## The reign with its lean year over.
func __quiet() -> GameState:
	var out := SuiteData.campaign(repo, 44)
	for id: String in out.country.hazards.keys():
		if out.country.hazards[id].kind == "Dearth":
			Hazards.end_now(out, id)
	return out


func test_at_the_base_price_it_is_todays() -> void:
	for pool: String in GoodWorth.POOLS:
		assert_eq(CrownTrade.buy_permille(repo, state, pool, ME), 1250, pool)
		assert_eq(CrownTrade.cost(repo, state, pool, ME, 1000), 1250, pool)
	for pool: String in GoodWorth.POOLS:
		assert_eq(CrownTrade.brings(repo, state, pool, ME, 1000), 690, pool + ": the factor's line, from 750 with empty barns")
	assert_eq([CrownTrade.cart_cost(repo, state, "civil", ME), CrownTrade.cart_brings(repo, state, "civil", ME)], [25, 15])
	assert_eq([CrownTrade.cart_cost(repo, state, "strategic", ME), CrownTrade.cart_brings(repo, state, "strategic", ME)], [100, 60])


func test_what_the_crown_pays_is_rounded_up_and_what_it_gets_down() -> void:
	var code := __provinces()[0]
	for other: String in __provinces():
		__shelf(other, "civil").price = 1001
	assert_eq(CrownTrade.buy_permille(repo, state, "civil", code), 1252, "1251.25")
	assert_eq(CrownTrade.cost(repo, state, "civil", code, 100), 126, "125.125, once")
	assert_eq(CrownTrade.cost(repo, state, "civil", code, 4000), 5005, "not 4000 x 1252")
	assert_eq(CrownTrade.brings(repo, state, "civil", code, 1000), 690, "from 750.75, rounded down once")
	assert_eq(CrownTrade.brings(repo, state, "civil", code, 1), 0, "under a gold")


func test_the_realm_is_at_the_mean_of_its_prices_by_need() -> void:
	var priced := 0
	var weight := 0
	var at := 800
	for code: String in __provinces():
		__shelf(code, "civil").price = at
		priced += __need(code, "civil") * at
		weight += __need(code, "civil")
		at += 150
	assert_eq(CrownTrade.cost(repo, state, "civil", ME, 1000),
		(1000 * priced * 1250 + weight * 1_000_000 - 1) / (weight * 1_000_000))
	assert_eq(CrownTrade.brings(repo, state, "civil", ME, 1000),
		GoodsFactor.pays(repo, state, "civil", 1000, mini(priced * 750 / weight, 800 * 1250)))


func test_a_sale_goes_on_that_market_and_its_price_follows() -> void:
	for i in 4:
		__month(state)
	var code := __province_needing(1927)
	var twin := state.copy()
	state.realm.lord_civil = 4000.0
	var stock := __shelf(code, "civil").stock
	var price := __shelf(code, "civil").price
	var out := __order("GOODS_SELL", {"pool": "civil", "gold": 4000, "from": "lord", "market": code})
	assert_true(out.ok, str(out.error))
	var shelf := state.market.provinces[code].civil
	assert_eq(shelf.stock, stock + 4000, "on the market at once")
	assert_eq(shelf.price, price, "the price moves at the month's end")
	assert_eq(MarketCauses.units(shelf, "king"), 4000)
	__month(state)
	__month(twin)
	assert_lte(state.market.provinces[code].civil.price, twin.market.provinces[code].civil.price - 80)


func test_a_market_keeps_a_month_for_its_people() -> void:
	var code := __province_needing(1927)
	var need := __need(code, "civil")
	__shelf(code, "civil").stock = need * 900 / 1000
	assert_eq(CrownTrade.for_sale(repo, state, "civil", code), 0)
	var why := sys.validate(ActionRequest.make("GOODS_BUY", {"pool": "civil", "gold": 1, "market": code}), state)
	assert_eq(Msg.key_of(why), "order.refused.market_keeps")
	assert_string_contains(Words.text(NameAnswers.of(repo, state), why), "0 carts")
	__shelf(code, "civil").stock = need * 1500 / 1000
	var spare := CrownTrade.for_sale(repo, state, "civil", code)
	assert_between(spare, 1, need / 2 + 1, "what is over a month")
	assert_eq(__refusal("GOODS_BUY", {"pool": "civil", "gold": spare + 1, "market": code}), "order.refused.market_keeps")
	assert_true(__order("GOODS_BUY", {"pool": "civil", "gold": spare, "market": code}).ok)
	assert_eq(state.market.provinces[code].civil.stock, need, "a month is left, taken at once")
	assert_eq(MarketCauses.units(state.market.provinces[code].civil, "king"), -spare)


func test_an_order_pays_and_tells_the_market_it_names() -> void:
	var code := __province_needing(1927)
	__shelf(code, "civil").price = 1150
	var out := __order("GOODS_BUY", {"pool": "civil", "gold": 100, "market": code})
	assert_true(out.ok, str(out.error))
	assert_eq(int(state.realm.treasury), 100000 - 144 - 1, "143.75, and the fee")
	assert_eq(int(state.realm.grain), 100100)
	var names := NameAnswers.of(repo, state)
	var told := Words.text(names, out.effects[0].reason)
	assert_string_contains(told, repo.province_label(code))
	assert_string_contains(told, "29 gold a cart")


func test_what_is_bought_of_the_realm_is_taken_from_what_each_has_for_sale() -> void:
	var spare: Dictionary[String, int] = {}
	for code: String in __provinces():
		spare[code] = CrownTrade.for_sale(repo, state, "civil", code)
	var all := CrownTrade.for_sale(repo, state, "civil", ME)
	assert_eq(all, spare.values().reduce(func(sum: int, n: int) -> int: return sum + n, 0))
	var before := __stocks("civil")
	var units := all / 3 + 1
	CrownTrade.take(repo, state, "civil", ME, units)
	var taken := 0
	for code: String in __provinces():
		var from := before[code] - __stocks("civil")[code]
		assert_between(from, 0, spare[code], code)
		assert_almost_eq(float(from), float(units) * spare[code] / all, 1.0, code)
		assert_eq(MarketCauses.units(state.market.provinces[code].civil, "king"), -from, code)
		taken += from
	assert_eq(taken, units, "to the unit")


func __stocks(pool: String) -> Dictionary[String, int]:
	var out: Dictionary[String, int] = {}
	for code: String in __provinces():
		out[code] = state.market.provinces[code].shelf(pool).stock
	return out


func test_a_sale_and_a_gift_without_a_name_go_on_the_markets_by_need() -> void:
	var all := 0
	for code: String in __provinces():
		all += __need(code, "civil")
	for order: Array in [["GOODS_SELL", {"pool": "civil", "gold": 1001}], ["GOODS_GIVE", {"gold": 1001, "to": "people"}]]:
		state.realm.lord_civil = 2000.0
		var before := __stocks("civil")
		assert_true(__order(order[0], order[1]).ok, order[0])
		var put := 0
		for code: String in __provinces():
			var here := __stocks("civil")[code] - before[code]
			assert_almost_eq(float(here), 1001.0 * __need(code, "civil") / all, 1.0, code)
			put += here
		assert_eq(put, 1001, order[0] + ": to the unit")


func test_a_gift_to_a_towns_stores_is_not_on_the_markets() -> void:
	state.realm.lord_civil = 2000.0
	TownStores.reconcile(repo, state)
	var before := __stocks("civil")
	assert_true(__order("GOODS_GIVE", {"gold": 1000, "to": "town", "town": TownStores.depot(repo, state)}).ok)
	assert_eq(__stocks("civil"), before)


func test_a_preview_moves_nothing() -> void:
	var before := state.fingerprints()
	assert_not_null(sys.cost_of(ActionRequest.make("GOODS_BUY", {"pool": "civil", "gold": 100}), state))
	assert_eq(state.changed_since(before), [] as Array[String])


func test_no_sale_brings_more_than_the_cheapest_purchase() -> void:
	var played := 1
	for month: int in [1, 8, 20]:
		while played < month:
			__month(state)
			played += 1
		var markets: Array[String] = __provinces()
		markets.append(ME)
		for pool: String in GoodWorth.POOLS:
			var cheapest := 1 << 30
			for code: String in markets:
				cheapest = mini(cheapest, CrownTrade.buy_permille(repo, state, pool, code))
			for code: String in markets:
				# the full price a sale is paid from, in millionths, before the factor's line takes its part
				assert_lte(CrownTrade._sell_millionths(repo, state, pool, code), cheapest * 1000,
					"month %d, %s %s" % [month, code, pool])


## What a market asks of a purchase of `units`, and of what it brings, month by month of a quiet reign with no
## order given: [cost, brings] each.
func __course(pool: String, market: String, units: int, months: Array[GameState]) -> Array:
	return months.map(func(at: GameState) -> Array:
		return [CrownTrade.cost(repo, at, pool, market, units), CrownTrade.brings(repo, at, pool, market, units)])


## Buys `units` in the month `bought` and sells them in the month `sold`, what the factor takes in a month at most,
## the rest in the months after: what the crown is then out or up.
func __round_trip(pool: String, from: String, to: String, units: int, months: Array[GameState], bought: int, sold: int) -> int:
	var at := months[bought].copy()
	var gold := 0
	var held := 0
	for month in range(bought, QUIET_MONTHS * 2):
		if month == bought:
			held = mini(units, CrownTrade.for_sale(repo, at, pool, from))
			gold -= CrownTrade.cost(repo, at, pool, from, held)
			CrownTrade.take(repo, at, pool, from, held)
		if month >= sold and held > 0:
			var sells := mini(held, GoodsFactor.room(repo, at, pool))
			gold += CrownTrade.brings(repo, at, pool, to, sells)
			GoodsFactor.take_in(at, pool, sells)
			CrownTrade.put(repo, at, pool, to, sells)
			held -= sells
		if month >= sold and held == 0:
			return gold
		__month(at)
	fail_test("not sold out")
	return gold


## The best a king could pick who knew every price his trade leaves alone: the cheapest month of a market to buy in, and the
## dearest month after it of any market to sell in.
func test_no_round_trip_pays_in_quiet_years() -> void:
	var months: Array[GameState] = []
	var walked := __quiet()
	for month in QUIET_MONTHS:
		months.append(walked.copy())
		__month(walked)
	var markets: Array[String] = __provinces(walked)
	markets.append(ME)
	for pool: String in GoodWorth.POOLS:
		for units: int in SIZES:
			var courses: Dictionary[String, Array] = {}
			for market: String in markets:
				courses[market] = __course(pool, market, units, months)
			var best := [0, "", "", 0, 0]   # margin on paper, from, to, bought, sold
			for from: String in markets:
				var buys: Array = courses[from]
				for to: String in markets:
					var sells: Array = courses[to]
					var low := 0
					for month in range(1, QUIET_MONTHS):
						var margin: int = sells[month][1] - buys[low][0]
						if best[1] == "" and best[2] == "" or margin > best[0]:
							best = [margin, from, to, low, month]
						if buys[month][0] < buys[low][0]:
							low = month
			assert_lte(__round_trip(pool, best[1], best[2], units, months, best[3], best[4]), LIFTED_CAP_GOLD,
				"%s, %d units: bought at %s in month %d, sold at %s in month %d" % [pool, units, best[1], best[3], best[2], best[4]])
	__random_reigns(markets, months[0])


## Forty reigns of purchases and sales at whichever market, all that was bought sold out again.
func __random_reigns(markets: Array[String], start: GameState) -> void:
	var rng := RandomNumberGenerator.new()
	for reign in 40:
		rng.seed = 1000 + reign
		var at := start.copy()
		var gold := 0
		var held: Dictionary[String, int] = {"civil": 0, "strategic": 0}
		var bought := 0
		var month := 0
		while month < QUIET_MONTHS or held["civil"] > 0 or held["strategic"] > 0:
			assert_lt(month, QUIET_MONTHS * 3, "reign %d: sold out" % reign)
			if month >= QUIET_MONTHS * 3:
				return
			for pool: String in GoodWorth.POOLS:
				var market := markets[rng.randi_range(0, markets.size() - 1)]
				if month < QUIET_MONTHS and (bought == 0 or rng.randf() < 0.4):
					var units := mini(rng.randi_range(20, 1500), CrownTrade.for_sale(repo, at, pool, market))
					gold -= CrownTrade.cost(repo, at, pool, market, units)
					CrownTrade.take(repo, at, pool, market, units)
					held[pool] += units
					bought += units
				elif month >= QUIET_MONTHS or rng.randf() < 0.5:
					var units := mini(held[pool], GoodsFactor.room(repo, at, pool))
					if month < QUIET_MONTHS:
						units = mini(units, rng.randi_range(20, 2000))
					gold += CrownTrade.brings(repo, at, pool, market, units)
					GoodsFactor.take_in(at, pool, units)
					CrownTrade.put(repo, at, pool, market, units)
					held[pool] -= units
			__month(at)
			month += 1
		assert_gt(bought, 0, "reign %d" % reign)
		assert_lt(gold, 0, "reign %d" % reign)


func test_a_market_the_realm_lost_is_refused() -> void:
	var code := __provinces()[0]
	var other := ""
	for kingdom: String in repo.kingdoms:
		if kingdom != repo.resolve_realm("player_realm"):
			other = kingdom
			break
	assert_true(MapOwnership.set_owner(repo, state, code, other, "a test conquest"))
	assert_true(state.market.provinces.has(code), "premise: its market stands until the month's end")
	for named: String in [code, "nowhere"]:
		assert_eq(__refusal("GOODS_BUY", {"pool": "civil", "gold": 10, "market": named}), "order.refused.no_province_market")
		assert_eq(__refusal("GOODS_SELL", {"pool": "civil", "gold": 10, "market": named}), "order.refused.no_province_market")
	assert_eq(__refusal("GOODS_BUY", {"pool": "civil", "gold": 10, "market": ""}), "")
	assert_false(CrownTrade.for_sale(repo, state, "civil", ME) == 0, "the rest of the realm still sells")


func test_the_ledger_buys_at_the_province_of_a_market_town() -> void:
	var market := String(MarketSystem.realm_markets(repo, state)[0])
	var node := "market:" + market
	var town := repo.market_towns[market]
	var province := state.land.province_of_town(town)
	var rows := Ledger.actions_for(repo, node, state)
	assert_eq(rows.size(), 2)
	for row: LedgerOrder in rows:
		assert_eq(row.params_on(node)["market"], province)
		var names := NameAnswers.of(repo, state)
		assert_string_contains(Words.text(names, Ledger.line_of(repo, state, row, node)), "cart")
		var hint := Words.text(names, Ledger.hint_of(repo, state, row, node))
		assert_string_contains(hint, repo.province_label(province))
		assert_string_contains(hint, "gold a cart")


func test_a_sale_line_names_what_a_cart_really_fetched() -> void:
	var code := __province_needing(1927)
	state.realm.lord_civil = 4000.0
	var first := CrownTrade.cart_brings(repo, state, "civil", code)
	var params := {"pool": "civil", "gold": 4000, "from": "lord", "market": code}
	var paid := GoodsSellOrder.brings(repo, state, params)
	var average := roundi(float(paid) * GoodsFigure.units_a_cart("civil", repo) / 4000.0)
	assert_lt(average, first, "premise: his price falls as his barns fill")
	var out := __order("GOODS_SELL", params)
	assert_true(out.ok, str(out.error))
	var told: Array = out.effects.filter(func(line: Change) -> bool: return Msg.key_of(line.reason) == "outcome.goods.sold")
	assert_eq(told.size(), 1)
	assert_eq(int(told[0].delta), paid)
	assert_eq(int(told[0].reason["params"]["price"]), average)
	assert_string_contains(Words.text(NameAnswers.of(repo, state), told[0].reason), "at %d gold a cart" % average)


func test_the_model_is_told_the_markets_it_may_name() -> void:
	var cut := __provinces()[0]
	__shelf(cut, "civil").price = 900
	var open := __provinces()[1]
	__shelf(open, "civil").price = 1100
	__shelf(open, "strategic").price = 1300
	__besiege(state, cut)
	var told: Array = CrownOrders.of(repo, state, ActionRequest.make("GOODS_BUY")).choices() \
		.map(func(line: OrderChoice) -> String: return line.text)
	assert_string_contains(told[0], "GOODS_BUY")
	assert_string_contains(told[0], "GOODS_SELL")
	assert_has(told, "  %s: %s, 1100, 1300" % [open, repo.provinces[open].label])
	assert_eq(told.size(), __provinces().size(), "a line for each but the one cut off, under its head")
	for line: String in told:
		assert_false(line.begins_with("  %s:" % cut), "a market cut off is not offered")


## The province's seat, with the raiders' main host in siege before it.
func __besiege(of: GameState, code: String) -> void:
	var town := of.land.seat_of(code)
	var at := Play.town_m(repo, town)
	var host := Play.host(repo, "main")
	for regiment: String in EnemyHost.regiments_of(of, host):
		Play.place(repo, of, regiment, at, ArmySystem.ORDER_GARRISON)
	HostIntent.turn(repo, of, host, EnemyHost.MODE_SIEGE, "test")
	of.force.host_to_write(host).aim(EnemyHost.KIND_TOWN, town)
	EnemyHostMarch._ensure_deployments(repo, of)
	assert_true(SiegeGround.besieged(repo, of, town), "premise: besieged")


func __take_by_arms(of: GameState, code: String) -> void:
	of.land.occupy(Occupation.make(of.land.seat_of(code), repo.resolve_realm("raider_realm"),
		repo.resolve_realm("player_realm"), "", "", "", of.absolute_day(), {}))


func test_a_province_cut_off_does_not_trade_with_the_crown() -> void:
	var code := __province_needing(1927)
	var start := state.copy()
	for cut: Callable in [__besiege, __take_by_arms]:
		state = start.copy()
		cut.call(state, code)
		var for_all := CrownTrade.for_sale(repo, state, "civil", ME)
		for order: String in ["GOODS_BUY", "GOODS_SELL"]:
			var why := sys.validate(ActionRequest.make(order, {"pool": "civil", "gold": 20, "market": code}), state)
			assert_eq(Msg.key_of(why), "order.refused.market_cut_off", order)
			assert_string_contains(Words.text(NameAnswers.of(repo, state), why), repo.province_label(code))
			assert_eq(__refusal(order, {"pool": "civil", "gold": 20}), "", order + ": the realm's markets as a whole")
		assert_eq(CrownTrade.for_sale(repo, state, "civil", ME), for_all)


func test_advice_to_buy_no_more_than_is_for_sale_is_still_given() -> void:
	var step := int(repo.bal("advice_trade_step"))
	for code: String in __provinces():
		__shelf(code, "civil").stock = __need(code, "civil")
	__shelf(__provinces()[0], "civil").stock += step * 2 + 1
	assert_eq(CrownTrade.for_sale(repo, state, "civil", ME), step * 2 + 1)
	var concern := {"metric": "grain", "seat": "steward", "told": "grain", "value": 0.0, "line": 100000.0}
	state.realm.grain = 0.0
	var offers := SuggestionGenerator.new(repo, sys)._candidates_for(concern, state).filter(
		func(offer: Dictionary) -> bool: return offer["pitch_key"] == "buy_grain")
	assert_eq(offers.size(), 1)
	if offers.size() == 1:
		assert_eq(int(offers[0]["request"].params["gold"]), step * 2, "in whole steps")
		assert_eq(Msg.key_of(sys.validate(offers[0]["request"], state)), "")


func test_the_ledgers_quote_is_what_the_treasury_then_pays() -> void:
	var market := String(MarketSystem.realm_markets(repo, state)[0])
	var node := "market:" + market
	var province := state.land.province_of_town(repo.market_towns[market])
	for pool: String in GoodWorth.POOLS:
		__shelf(province, pool).price = 1730
		__shelf(province, pool).stock += 4000
	for row: LedgerOrder in Ledger.actions_for(repo, node, state):
		var total := int(Ledger.hint_of(repo, state, row, node)["params"]["total"])
		var before := int(state.realm.treasury)
		assert_true(sys.execute(ActionRequest.make(row.action_code, row.params_on(node)), state).ok)
		assert_eq(before - int(state.realm.treasury), total, str(row.params_on(node)))


## A house's stock is bought at its worth and supply_buy_markup_permille on top, both at the posted price of strategic
## goods in the town's province; where the province has no market, at the base price.
func test_the_army_pays_the_provinces_price() -> void:
	HouseContract.ensure(repo, state)
	var town := TownStores.depot(repo, state)
	var province := state.land.province_of_town(town)
	var at_base := int(repo.bal("army_supply_gold_permille")) * (1000 + int(repo.bal("supply_buy_markup_permille"))) / 1000
	for case: Array in [[1000, at_base], [2000, at_base * 2], [650, at_base * 650 / 1000], [0, at_base]]:
		var at := state.copy()
		if case[0] == 0:
			at.market.close(province)
		else:
			__shelf(province, "strategic", at).price = case[0]
		at.land.stock_to_fill(town).put("crown", 0)
		at.land.stock_to_fill(town).put("lord", 0)
		at.land.stock_to_fill(town).put("house", 1000)
		var markets := at.market.fingerprints()
		var line := SupplyLine.new()
		var treasury := int(at.realm.treasury)
		var drawn := SupplyLines._draw_from_town(repo, at, town, 1000, line)
		assert_eq(int(drawn["house"]), 1000, "price %d" % case[0])
		assert_eq(treasury - int(at.realm.treasury), 1000 * case[1] / 1000, "price %d" % case[0])
		assert_eq(at.market.fingerprints(), markets, "the goods lie in the house's own store")
