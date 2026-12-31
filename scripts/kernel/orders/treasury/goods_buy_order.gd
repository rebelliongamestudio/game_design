class_name GoodsBuyOrder
extends GoodsTrade
## GOODS_BUY: goods of a pool for the crown's stores, out of the treasury, at a market's price and the spread over it
## (docs/design/ECONOMY_SYSTEM.md §10). No more than the market has for sale; the goods leave it at once.


## The provinces' markets that GOODS_BUY and GOODS_SELL may name now, and what a price is there.
func choices() -> Array[OrderChoice]:
	var out: Array[OrderChoice] = []
	var codes: Array = state.market.provinces.keys()
	codes.sort()
	for code: String in codes:
		if not Msg.is_ok(market_refusal(code)):
			continue
		if out.is_empty():
			out.append(OrderChoice.new(
				"Markets for %s and GOODS_SELL (market: name, price of civil goods, of strategic goods, per mille of the base):"
				% request.action_code))
		out.append(OrderChoice.new("  %s: %s, %d, %d" % [code, data.provinces[code].label,
			ProvinceMarkets.posted_price(state, code, "civil"), ProvinceMarkets.posted_price(state, code, "strategic")]))
	return out


func refusal(fee: float) -> Dictionary:
	var bad := trade_refusal()
	if not Msg.is_ok(bad):
		return bad
	var pool := String(params["pool"])
	var units := int(params["gold"])
	var market := market_of(params)
	var left := CrownTrade.for_sale(data, state, pool, market)
	if units > left:
		return Msg.make("order.refused.market_keeps",
			{"where": CrownTrade.place(market), "pool": pool, "left": GoodsFigure.stored(pool, left)})
	var price := CrownTrade.cost(data, state, pool, market, units)
	if Purses.available_gold(state) >= price + fee:
		return Msg.ok()
	return Purses.too_dear(state, price + fee, Msg.make("order.refused.goods_no_gold", {
		"goods": GoodsFigure.stored(pool, units), "pool": pool, "where": CrownTrade.place(market), "price": price,
		"cart": CrownTrade.cart_cost(data, state, pool, market)}))


func carry_out() -> void:
	var pool := String(params["pool"])
	var units := int(params["gold"])
	var market := market_of(params)
	pay("treasury", float(-CrownTrade.cost(data, state, pool, market, units)), Msg.make("outcome.goods.bought", {
		"goods": GoodsFigure.stored(pool, units), "pool": pool, "where": CrownTrade.place(market),
		"price": CrownTrade.cart_cost(data, state, pool, market)}))
	pay(crowns_metric(pool), float(units), Msg.make("outcome.goods.in", {"pool": pool}))
	CrownTrade.take(data, state, pool, market, units)
