class_name MarketAnswers
extends KernelAnswers
## What the kernel answers about the markets of the provinces (docs/architecture/KERNEL_INTERFACE.md §6):
## `kernel.market`, by a province's code and a pool (GoodWorth.POOLS). A province without a market answers 0.
## Worked out when asked.


## The provinces that have a market, by code.
func provinces() -> Array[String]:
	return ProvinceMarkets.codes(_state())


## How long what lies there lasts against the month's need of the province under its laws,
## per mille of a month (ProvinceMarkets.cover_of).
func cover(code: String, pool: String) -> int:
	return ProvinceMarkets.cover_of(_repo, _state(), code, pool)


## The gold a cart of the pool fetches there, "" for the realm at the mean of its provinces' prices by their needs
## (MarketCauses.gold_a_cart).
func gold_a_cart(code: String, pool: String) -> int:
	return MarketCauses.gold_a_cart(_repo, _state(), code, pool)
