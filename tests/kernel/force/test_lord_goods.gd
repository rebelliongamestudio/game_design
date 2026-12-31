extends GutTest
## The lord's own goods for the realm (LordGoods, ECONOMY_SYSTEM.md §10, #1566): into the treasury, to the
## people, to a town's army stores, all at the factor's price of the day. And his own gold for the treasury
## (TREASURY_GIFT, #1637).

const SuiteData := preload("res://tests/suite_data.gd")
const GIFT := 1000

var data: DataRepository
var s: GameState
var sys: ActionSystem


func before_each() -> void:
	data = SuiteData.repo()
	s = SuiteData.campaign(data, 12345)
	sys = ActionSystem.new(data)
	s.realm.lord_civil = 20000.0
	s.realm.treasury = 1000.0
	for code: String in s.market.provinces.keys():   # the base price, at which the factor gives 750 per mille
		s.market.market_to_write(code).civil.price = ProvinceMarket.BASE_PRICE
		s.market.market_to_write(code).strategic.price = ProvinceMarket.BASE_PRICE


func __give(more: Dictionary) -> OrderOutcome:
	return sys.execute(ActionRequest.make("GOODS_GIVE", {"gold": GIFT}.merged(more)), s)


func __refused(code: String, params: Dictionary) -> String:
	return Msg.key_of(sys.validate(ActionRequest.make(code, params), s))


func test_his_own_goods_sell_into_the_treasury() -> void:
	var grain: float = s.realm.grain
	var paid := LordGoods.worth(data, s, GIFT)
	assert_true(sys.execute(ActionRequest.make("GOODS_SELL", {"pool": "civil", "gold": GIFT, "from": "lord"}), s).ok)
	assert_eq(int(s.realm.lord_civil), 20000 - GIFT)
	assert_eq(s.realm.grain, grain, "the crown's grain is not touched")
	assert_eq(int(s.realm.treasury), 1000 + paid - 1)


func test_the_people_thank_him_for_what_it_would_fetch() -> void:
	var before: float = s.realm.peasant_contentment
	var first := LordGoods.thanks(data, s, GIFT)
	assert_gt(first, 0.0)
	assert_true(__give({"to": "people"}).ok)
	assert_almost_eq(s.realm.peasant_contentment, before + first, 0.001)
	assert_eq(int(s.realm.lord_civil), 20000 - GIFT)
	assert_lt(LordGoods.thanks(data, s, GIFT), first, "the next gift is worth less")


func test_a_towns_stores_take_what_it_would_fetch() -> void:
	TownStores.reconcile(data, s)
	var town := TownStores.depot(data, s)
	var units := TownStores.stock_of(s, town).crown
	var stores := int(s.realm.strategic)
	var worth := LordGoods.worth(data, s, GIFT)
	assert_true(__give({"to": "town", "town": town}).ok)
	assert_eq(TownStores.stock_of(s, town).crown, units + worth * TownStores.units_per_gold(data))
	assert_eq(int(s.realm.strategic), stores + worth)
	TownStores.reconcile(data, s)
	assert_eq(int(s.realm.strategic), stores + worth, "the towns and the purse agree")


## What it would fetch buys arms at the day's price of them where the town lies, not a gold's worth for a gold.
func test_a_gift_to_a_town_buys_arms_at_the_days_price() -> void:
	TownStores.reconcile(data, s)
	var town := TownStores.depot(data, s)
	var province := s.land.province_of_town(town)
	s.market.market_to_write(province).strategic.price = 1600
	__assert_arms(town, LordGoods.worth(data, s, GIFT) * 1000 / 1600)


func test_a_town_with_no_market_takes_arms_at_the_realms_price() -> void:
	TownStores.reconcile(data, s)
	var town := TownStores.depot(data, s)
	s.market.close(s.land.province_of_town(town))
	for code: String in s.market.provinces.keys():
		s.market.market_to_write(code).strategic.price = 800
	__assert_arms(town, LordGoods.worth(data, s, GIFT) * 1000 / 800)


## Gives GIFT to `town`: the quote and the order both name `arms`, and they are in its stores.
func __assert_arms(town: String, arms: int) -> void:
	var units := TownStores.stock_of(s, town).crown
	var stores := int(s.realm.strategic)
	var quote := LordGoods.said(data, s, ActionRequest.make("GOODS_GIVE", {"gold": GIFT, "to": "town", "town": town}))
	assert_eq(int(quote["params"]["goods_as_strategic_carts"]), arms, "the quote")
	var out := __give({"to": "town", "town": town})
	assert_true(out.ok, str(out.error))
	var told: Array = out.effects.filter(func(line: Change) -> bool: return Msg.key_of(line.reason) == "outcome.goods.town_stocked")
	assert_eq(told.map(func(line: Change) -> int: return int(line.delta)), [arms], "the line")
	assert_eq(TownStores.stock_of(s, town).crown, units + arms * TownStores.units_per_gold(data))
	assert_eq(int(s.realm.strategic), stores + arms)


## One market for the crown's grain, his own goods and his gifts.
func test_gifts_and_sales_share_the_factors_barns() -> void:
	s.realm.grain = 50000.0
	assert_true(__give({"to": "people"}).ok)
	assert_eq(GoodsFactor.held(s, "civil"), GIFT)
	var room := GoodsFactor.room(data, s, "civil")
	assert_eq(__refused("GOODS_SELL", {"pool": "civil", "gold": room + 1}), "order.refused.goods_factor_full")
	assert_true(sys.execute(ActionRequest.make("GOODS_SELL", {"pool": "civil", "gold": room}), s).ok)
	assert_eq(__refused("GOODS_GIVE", {"gold": 1, "to": "people"}), "order.refused.goods_factor_full")


func test_what_is_refused() -> void:
	assert_eq(__refused("GOODS_GIVE", {"gold": 0, "to": "people"}), "order.refused.bad_gold_amount")
	assert_eq(__refused("GOODS_GIVE", {"gold": 10}), "order.refused.give_to_whom")
	assert_eq(__refused("GOODS_GIVE", {"gold": 10, "to": "town", "town": "nowhere"}), "order.refused.not_realm_town")
	s.realm.lord_civil = 5.0
	assert_eq(__refused("GOODS_GIVE", {"gold": 10, "to": "people"}), "order.refused.lord_goods_low")
	assert_eq(__refused("GOODS_SELL", {"pool": "civil", "gold": 10, "from": "lord"}), "order.refused.lord_goods_low")


## Every line the LEDGER offers says what it comes to, and is an order the kernel takes.
func test_the_ledger_offers_all_three() -> void:
	s.realm.lord_civil = 20000.0
	var town := "town:" + TownStores.depot(data, s)
	for node: String in ["type:civil_goods", town]:
		var rows := Ledger.actions_for(data, node, s).filter(func(row: LedgerOrder) -> bool:
			return row.action_code == "GOODS_GIVE" or row.params.contains("from=lord"))
		assert_gt(rows.size(), 0, node)
		for row: LedgerOrder in rows:
			assert_eq(sys.validate(ActionRequest.make(row.action_code, row.params_on(node)), s), Msg.ok())
			assert_string_contains(Words.text(NameAnswers.of(data, s), Ledger.hint_of(data, s, row, node)), "15 gold a cart")
			assert_true(sys.execute(ActionRequest.make(row.action_code, row.params_on(node)), s.copy()).ok)


## The king is the crown and a lord: a line says whose goods it moves, and to which town.
func test_a_line_names_whose_goods_they_are() -> void:
	var house := "House %s's" % MapManors.crown(s)
	var depot := TownStores.depot(data, s)
	for node: String in ["type:civil_goods", "type:strategic_goods", "town:" + depot]:
		for row: LedgerOrder in Ledger.actions_for(data, node, s):
			if not row.action_code.begins_with("GOODS_"):
				continue
			var text := Words.text(NameAnswers.of(data, s), Ledger.line_of(data, s, row, node))
			var his := row.action_code == "GOODS_GIVE" or row.params.contains("from=lord")
			assert_string_contains(text, house if his else "the crown")
			assert_false(text.contains("{"), text)
			if row.params.contains("to=town"):
				assert_string_contains(text, data.burg_label(depot))


func test_the_council_proposes_them() -> void:
	s.realm.grain = 0.0
	var gen := SuggestionGenerator.new(data, sys)
	var codes := func(metric: String) -> Array:
		return gen._candidates_for({"metric": metric, "value": 0.0, "line": 1.0}, s).map(
			func(sug: Dictionary) -> String: return SuggestionGenerator.order_key(sug["request"]))
	assert_has(codes.call("treasury"), "GOODS_SELL:civil:lord")
	assert_has(codes.call("peasant_contentment"), "GOODS_GIVE:people")


func test_his_own_gold_goes_to_the_treasury() -> void:
	s.realm.lord_gold = 1500.0
	var out := sys.execute(ActionRequest.make("TREASURY_GIFT", {"gold": 1200}), s)
	assert_true(out.ok, str(out.error))
	assert_eq(int(s.realm.lord_gold), 300)
	assert_eq(int(s.realm.treasury), 2200, "all of it, and nothing for a fee")
	assert_eq(int(s.realm.purse_month["treasury"].moved()), 1200, "the month's lines say so")
	assert_eq(int(s.realm.purse_month["treasury"].gained()), 0, "by his order, and not by the month")
	assert_eq(__refused("TREASURY_GIFT", {"gold": 301}), "order.refused.own_gold_low")
	assert_eq(__refused("TREASURY_GIFT", {"gold": -5}), "order.refused.bad_gold_amount", "no order takes it back")
	assert_eq(__refused("TREASURY_GIFT", {}), "order.refused.bad_gold_amount")


## The realm's page offers a step and all he has; an empty purse shows the step and why it is refused.
func test_the_realms_page_offers_his_gold() -> void:
	var step := int(data.bal("own_gold_gift_step"))
	var offered := func(gold: float) -> Array:
		s.realm.lord_gold = gold
		return RealmCards.card(data, s, data.resolve_realm("player_realm")).actions.filter(
			func(offer: OrderOffer) -> bool: return offer.request.action_code == "TREASURY_GIFT")
	var sums := func(offers: Array) -> Array:
		return offers.map(func(offer: OrderOffer) -> int: return offer.request.params["gold"])
	assert_eq(sums.call(offered.call(step * 3.0)), [step, step * 3])
	assert_eq(sums.call(offered.call(float(step))), [step])
	assert_eq(sums.call(offered.call(40.0)), [40])
	var none: Array = offered.call(0.0)
	assert_eq(sums.call(none), [step])
	assert_eq(Msg.key_of(none[0].error), "order.refused.own_gold_low")


## With her warning that the pay runs out the Steward names his purse, for what keeps the pay as long as
## she looks ahead, and no more than he has.
func test_the_steward_names_his_purse_when_the_pay_runs_out() -> void:
	var gen := SuggestionGenerator.new(data, sys)
	var drain := 400
	var income := ArmyPay.month_bill(data, s) - drain
	var ahead := drain * int(data.bal("steward_treasury_warn_months"))
	var named := func(metric: String) -> Array:
		return gen._candidates_for({"metric": metric, "value": 1.0, "line": 1.0}, s, income).filter(
			func(sug: Dictionary) -> bool: return (sug["request"] as ActionRequest).action_code == "TREASURY_GIFT").map(
			func(sug: Dictionary) -> int: return (sug["request"] as ActionRequest).params["gold"])
	s.realm.treasury = 100.0
	s.realm.lord_gold = 50000.0
	var sum: int = named.call("treasury_months")[0]
	assert_between(sum, ahead - 100, ahead - 100 + int(data.bal("advice_trade_step")))
	s.realm.lord_gold = 700.0
	assert_lte(int(named.call("treasury_months")[0]), 700)
	assert_eq(named.call("treasury"), [], "not while the treasury is only low")
	s.realm.lord_gold = 0.0
	assert_eq(named.call("treasury_months"), [])
