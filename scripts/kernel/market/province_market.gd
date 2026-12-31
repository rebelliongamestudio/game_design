class_name ProvinceMarket
extends StateRecord
## A province's market: a shelf for each pool of goods (GoodWorth.POOLS). A row of MarketData.provinces. A
## StateRecord (docs/architecture/KERNEL_INTERNALS.md §4).

## The base price of a pool, per mille.
const BASE_PRICE := 1000

var civil := MarketShelf.new()
var strategic := MarketShelf.new()


## The shelf of `pool`.
func shelf(pool: String) -> MarketShelf:
	return civil if pool == "civil" else strategic
