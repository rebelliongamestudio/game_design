class_name GoodsFactor
extends RefCounted
## The factor who buys the crown's goods, at whichever market they are sold (CrownTrade). What the crown sells lies
## in his barns (MarketData, by pool) until he has sold it on, and the fuller they are, the less he gives: from the
## market's full price with empty barns down to `goods_factor_least_permille` of it with full ones, in a straight
## line, and full barns take nothing more. A sale is paid along that line, so it brings the same in one order as in
## many. Each month he sells on `goods_factor_sells_on`, and more for each building of the crown's that brings him
## trade (`market_per_tick` of manor_buildings.csv); his barns grow with his trade. Whole numbers; no RNG. His
## goods are counted in units, their worth at the base price; a full price is millionths of that worth.

## The gold's worth of a pool's goods he has not yet sold on.
static func _held(state: GameState, pool: String) -> int:
	return state.market.barns_of(pool)


## The gold's worth of a pool's goods he sells on in a month.
static func _a_month(repo: DataRepository, state: GameState) -> int:
	return int(repo.bal("goods_factor_sells_on")) + _brought(repo, state)


## The part of it that the buildings bring which work on the crown's own land.
static func _brought(repo: DataRepository, state: GameState) -> int:
	var sum := 0
	for cell in state.land.built():
		if MapManors.is_crowns(repo, state, cell):
			sum += ManorBuildings.yields_of(repo, state, cell).market
	return sum


## The gold's worth of a pool's goods his barns hold: `goods_factor_room`, wider as his trade is.
static func _barns(repo: DataRepository, state: GameState) -> int:
	return int(repo.bal("goods_factor_room") * _a_month(repo, state) / repo.bal("goods_factor_sells_on"))


## The gold's worth of the pool's goods he still takes today.
static func _room(repo: DataRepository, state: GameState, pool: String) -> int:
	return maxi(_barns(repo, state) - _held(state, pool), 0)


## The gold's worth of the pool's goods he takes today and can sell on within a month.
static func takes_for_a_month(repo: DataRepository, state: GameState, pool: String) -> int:
	return mini(_a_month(repo, state), _room(repo, state, pool))


## Why he does not take `units` more of the pool's goods; Msg.ok() when he does.
static func refusal(repo: DataRepository, state: GameState, pool: String, units: int) -> Dictionary:
	var left := _room(repo, state, pool)
	if units <= left:
		return Msg.ok()
	return Msg.make("order.refused.goods_factor_full", {"pool": pool, "room": GoodsFigure.stored(pool, left),
		"month": GoodsFigure.stored(pool, _a_month(repo, state))})


## What he pays for `units` of the pool's goods, whole gold, where the full price is `full` millionths of their
## worth: the price half way through the sale, for all of it.
static func _pays(repo: DataRepository, state: GameState, pool: String, units: int, full: int) -> int:
	return __paid(repo, state, units, full, 2 * _held(state, pool) + units)


## What he gives for the next cart of the pool's goods, whole gold, where the full price is `full` millionths.
static func _price_of_cart(repo: DataRepository, state: GameState, pool: String, full: int) -> int:
	return __paid(repo, state, GoodsFigure.units_a_cart(pool, repo), full, 2 * _held(state, pool))


## His price a cart at `market` as the player reads it before he sells, and why it is low.
static func said(repo: DataRepository, state: GameState, pool: String, market: String) -> Dictionary:
	var full := CrownTrade._sell_millionths(repo, state, pool, market)
	var words := {"price": CrownTrade._cart_brings(repo, state, pool, market), "pool": pool, "where": CrownTrade.place(market),
		"month": GoodsFigure.stored(pool, _a_month(repo, state))}
	var lying := _held(state, pool)
	if lying == 0:
		return Msg.make("goods.factor.barns_empty", words)
	@warning_ignore("integer_division")  # whole gold
	words.merge({"full": GoodsFigure.units_a_cart(pool, repo) * full / 1_000_000,
		"held": GoodsFigure.stored(pool, lying)})
	return Msg.make("goods.factor.barns_fill" if _room(repo, state, pool) > 0 else "goods.factor.barns_full", words)


## How far the crown's buildings widen his trade in a pool's goods, or what would.
static func said_of_buildings(repo: DataRepository, state: GameState, pool: String) -> Dictionary:
	var more := _brought(repo, state)
	if more == 0:
		return Msg.make("goods.factor.no_buildings")
	return Msg.make("goods.factor.buildings", {"more": GoodsFigure.stored(pool, more)})


## He has `units` more of the pool's goods in his barns.
static func take_in(state: GameState, pool: String, units: int) -> void:
	state.market.keep_barns(pool, _held(state, pool) + units)


## The month's trade: he sells on, and his price rises again.
static func settle_month(repo: DataRepository, state: GameState) -> void:
	var sold_on := _a_month(repo, state)
	for pool: String in GoodWorth.POOLS:
		if _held(state, pool) > 0:
			state.market.keep_barns(pool, maxi(_held(state, pool) - sold_on, 0))


## `units` at `full` millionths of their worth, with `lying` halves of a unit in his barns, down to whole gold: the
## share of the full price falls in a straight line to goods_factor_least_permille with full barns.
static func __paid(repo: DataRepository, state: GameState, units: int, full: int, lying: int) -> int:
	var room_of_barns := _barns(repo, state)
	var whole := 2000 * room_of_barns
	var share := whole - (1000 - int(repo.bal("goods_factor_least_permille"))) * mini(lying, 2 * room_of_barns)
	var worth := units * full
	@warning_ignore("integer_division")  # units x full x share / whole, in two parts to stay in 64 bits
	return (worth / whole * share + worth % whole * share / whole) / 1_000_000
