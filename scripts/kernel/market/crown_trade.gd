class_name CrownTrade
extends RefCounted
## What the crown pays for goods at the provinces' markets (state.market), what it gets for them there, and what its
## trade puts on their shelves and takes off them (docs/design/ECONOMY_SYSTEM.md §10). A `market` is a province's
## code, or REALM, the whole realm at the mean of its provinces' prices by their needs. Goods are counted in units,
## their worth at the base price. A price is asked and paid as a share of that worth: the market's price and the
## spread (goods_trade_spread) over it for a purchase, under it for a sale. What the crown pays is rounded up and what
## it gets down, once in an order.

const REALM := ""
## The code under which a market keeps what the crown moved (MarketCauses.CODES).
const CAUSE := "king"


## Whether the crown can trade at `market`: REALM, or a province of its realm that has a market.
static func has_market(repo: DataRepository, state: GameState, market: String) -> bool:
	return market == REALM or (state.market.provinces.has(market)
		and state.land.realm_of(market) == repo.resolve_realm("player_realm"))


## Where a trade at `market` is made, as a message: in its province, or on the realm's markets.
static func place(market: String) -> Dictionary:
	if market == REALM:
		return Msg.make("goods.market.realm")
	return Msg.make("goods.market.province", {"province": market})


## What goods of `pool` cost the crown at `market`, per mille of their worth.
static func buy_permille(repo: DataRepository, state: GameState, pool: String, market: String) -> int:
	var priced := __priced(repo, state, pool, market)
	return __up(priced[0] * (1000 + __spread(repo)), priced[1] * 1000)


## What goods of `pool` bring the crown at `market` while the factor's barns are empty, per mille of their worth.
static func sell_permille(repo: DataRepository, state: GameState, pool: String, market: String) -> int:
	@warning_ignore("integer_division")  # down to a whole per mille
	return _sell_millionths(repo, state, pool, market) / 1000


## What `units` of `pool` cost the treasury at `market`, whole gold.
static func cost(repo: DataRepository, state: GameState, pool: String, market: String, units: int) -> int:
	var priced := __priced(repo, state, pool, market)
	return __up(units * priced[0] * (1000 + __spread(repo)), priced[1] * 1_000_000)


## The units of `pool` that `gold` pays for at `market` (cost), whatever the market has for sale.
static func affords(repo: DataRepository, state: GameState, pool: String, market: String, gold: int) -> int:
	var priced := __priced(repo, state, pool, market)
	@warning_ignore("integer_division")  # down to whole units, since a cost is rounded up
	return maxi(gold, 0) * priced[1] * 1_000_000 / (priced[0] * (1000 + __spread(repo)))


## What `units` of `pool` sold at `market` bring the treasury today, whole gold: the market's price, down the
## factor's line (GoodsFactor.pays).
static func brings(repo: DataRepository, state: GameState, pool: String, market: String, units: int) -> int:
	return GoodsFactor.pays(repo, state, pool, units, _sell_millionths(repo, state, pool, market))


## What a cart of `pool` costs the crown at `market`, whole gold.
static func cart_cost(repo: DataRepository, state: GameState, pool: String, market: String) -> int:
	return cost(repo, state, pool, market, GoodsFigure.units_a_cart(pool, repo))


## What the factor gives for the next cart of `pool` sold at `market`, whole gold.
static func cart_brings(repo: DataRepository, state: GameState, pool: String, market: String) -> int:
	return GoodsFactor.price_of_cart(repo, state, pool, _sell_millionths(repo, state, pool, market))


## The units of `pool` that are for sale at `market`: what lies there over market_keeps per mille of a month's need,
## which a market keeps for its people.
static func for_sale(repo: DataRepository, state: GameState, pool: String, market: String) -> int:
	return __sum(__spare(repo, state, pool, market))


## Puts `units` of `pool` on `market` at once, over the realm's markets by their needs for REALM, and tells them to
## `cause`. The posted prices move at the month's end.
static func put(repo: DataRepository, state: GameState, pool: String, market: String, units: int,
		cause := CAUSE) -> void:
	var shares := TownStores.apportion(units, ProvinceMarkets._weights(repo, state, market, pool))
	for code: String in shares:
		__move(state, code, pool, int(shares[code]), cause)


## Takes `units` of `pool` off `market` at once, for REALM off each market by what it has for sale, and tells them
## to `cause`. No more goes than is for sale.
static func take(repo: DataRepository, state: GameState, pool: String, market: String, units: int,
		cause := CAUSE) -> void:
	var spare := __spare(repo, state, pool, market)
	var shares := TownStores.apportion(mini(units, __sum(spare)), spare)
	for code: String in shares:
		__move(state, code, pool, -int(shares[code]), cause)


## What the crown gets for goods of `pool` at `market` while the factor's barns are empty, millionths of their worth:
## the market's price less the spread, and never over what the cheapest purchase in the realm costs, so that nobody
## pays the crown more than it costs to fetch the goods. The realm's mean is never under its cheapest province.
static func _sell_millionths(repo: DataRepository, state: GameState, pool: String, market: String) -> int:
	var priced := __priced(repo, state, pool, market)
	var spread := __spread(repo)
	@warning_ignore("integer_division")  # down to a whole millionth
	var most := priced[0] * (1000 - spread) / priced[1]
	for code: String in ProvinceMarkets._codes(repo, state, REALM):
		most = mini(most, state.market.provinces[code].shelf(pool).price * (1000 + spread))
	return most


## The price of `market` as ProvinceMarkets._priced has it; where there is none, the base price.
static func __priced(repo: DataRepository, state: GameState, pool: String, market: String) -> PackedInt64Array:
	var priced := ProvinceMarkets._priced(repo, state, market, pool)
	if priced[1] == 0:
		return PackedInt64Array([ProvinceMarket.BASE_PRICE, 1])
	return priced


static func __spread(repo: DataRepository) -> int:
	return roundi(repo.bal("goods_trade_spread") * 1000.0)


## `part` / `whole` rounded up, of numbers from 0 on.
static func __up(part: int, whole: int) -> int:
	@warning_ignore("integer_division")  # rounded up
	return (part + whole - 1) / whole


## Province code -> the units of `pool` its market has for sale, over the markets that `market` is made of.
static func __spare(repo: DataRepository, state: GameState, pool: String, market: String) -> Dictionary[String, int]:
	var keeps := int(repo.bal("market_keeps"))
	var out: Dictionary[String, int] = {}
	for code: String in ProvinceMarkets._codes(repo, state, market):
		@warning_ignore("integer_division")  # whole units
		var kept := ProvinceMarkets.need_of(repo, state, code, pool) * keeps / 1000
		out[code] = maxi(state.market.provinces[code].shelf(pool).stock - kept, 0)
	return out


static func __sum(units: Dictionary[String, int]) -> int:
	var sum := 0
	for code: String in units:
		sum += units[code]
	return sum


static func __move(state: GameState, code: String, pool: String, units: int, cause: String) -> void:
	if units == 0:
		return
	var shelf := state.market.market_to_write(code).shelf(pool)
	shelf.stock += units
	MarketCauses.note(shelf, cause, units)
