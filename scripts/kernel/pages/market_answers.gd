class_name MarketAnswers
extends KernelAnswers
## What the kernel answers about the markets of the provinces (docs/architecture/KERNEL_INTERFACE.md §6):
## `kernel.market`, by a province's code and a pool (GoodWorth.POOLS). A province without a market answers 0.
## Worked out when asked.


## The provinces that have a market, by code.
func provinces() -> Array[String]:
	var out: Array[String] = []
	out.assign(_state().market.provinces.keys())
	out.sort()
	return out


## How long what lies there lasts against the month's need of the province's people, per mille of a month
## (MarketPrice.cover).
func cover(code: String, pool: String) -> int:
	var market: ProvinceMarket = _state().market.provinces.get(code)
	if market == null:
		return 0
	var people := RealmEconomy.people_of(_repo, _state(), code)
	return MarketPrice.cover(_repo, market.stock(pool), MarketPrice.need(_repo, people, pool))


## The gold a cart of the pool fetches there, to the nearest whole, a half up.
func gold_a_cart(code: String, pool: String) -> int:
	var market: ProvinceMarket = _state().market.provinces.get(code)
	if market == null:
		return 0
	var base_gold := GoodsFigure.units_a_cart(pool, _repo)   # at the base price a unit is one gold's worth
	@warning_ignore("integer_division")  # whole gold
	return (base_gold * market.price(pool) + ProvinceMarket.BASE_PRICE / 2) / ProvinceMarket.BASE_PRICE
