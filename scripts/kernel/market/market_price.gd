class_name MarketPrice
extends RefCounted
## The arithmetic of a province's market, by data/economy/balance.csv: what its people need of a pool in a month, how
## long a stock lasts, what price that asks, how much of the need is eaten at a price, how much a filling market
## takes, and how fast a price moves.
## Whole numbers, the remainder of a division dropped. A price is per mille of the base price (ProvinceMarket),
## a cover per mille of a month.


## The units of `pool` that `people` need in a month, before the laws of where they live (ProvinceMarkets.need_of
## is a province's need).
static func _need(repo: DataRepository, people: int, pool: String) -> int:
	@warning_ignore("integer_division")  # whole units
	return people * int(repo.bal("market_need_%s_per_million" % pool)) / 1_000_000


## How long `stock` lasts against a month's need of `needed`; with no need, the normal cover.
static func _cover(repo: DataRepository, stock: int, needed: int) -> int:
	if needed == 0:
		return int(repo.bal("market_cover_normal"))
	@warning_ignore("integer_division")  # whole per mille
	return stock * 1000 / needed


## The price that a cover of `lasts` asks: two straight lines through the base price at the normal cover, up to the
## ceiling with nothing in store and down to the floor at twice the normal, where it stays.
static func _asked(repo: DataRepository, lasts: int) -> int:
	return _asked_on(lasts, int(repo.bal("market_cover_normal")), int(repo.bal("market_price_ceiling")),
		int(repo.bal("market_price_floor")))


## The same by balance values already read, for who asks many times over.
static func _asked_on(lasts: int, normal: int, ceiling: int, least: int) -> int:
	var base := ProvinceMarket.BASE_PRICE
	if lasts <= normal:
		@warning_ignore("integer_division")  # whole per mille
		return base + (ceiling - base) * (normal - lasts) / normal
	@warning_ignore("integer_division")
	return base - (base - least) * (mini(lasts, 2 * normal) - normal) / normal


## The units eaten of a month's need of `needed` at `price`: at twice the base price market_demand_answer per mille
## less, and by the same straight line more below the base price.
static func _eaten(repo: DataRepository, needed: int, price: int) -> int:
	var lost := int(repo.bal("market_demand_answer")) * (price - ProvinceMarket.BASE_PRICE)   # millionths of the need
	@warning_ignore("integer_division")  # whole units
	return needed * (1_000_000 - lost) / 1_000_000


## What a market takes of the `made` units that its province's own rent brings in a month, where its stock lasts
## `lasts` as the month begins and a month's need is `needed`. All up to the need comes; of what is over it, all up
## to the cover market_full_cover, a share that falls by a straight line from there, and nothing from
## market_full_end on.
static func _taken(repo: DataRepository, made: int, needed: int, lasts: int) -> int:
	if made <= needed:
		return made
	var full := int(repo.bal("market_full_cover"))
	var end := int(repo.bal("market_full_end"))
	@warning_ignore("integer_division")  # whole units, the products first
	return needed + (made - needed) * clampi(end - lasts, 0, end - full) / (end - full)


## A month after standing at `now`, the price that is asked to be `wanted`: one step nearer, or there.
static func _next(repo: DataRepository, now: int, wanted: int) -> int:
	var step := int(repo.bal("market_price_step"))
	return now + clampi(wanted - now, -step, step)
