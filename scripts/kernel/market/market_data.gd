class_name MarketData
extends SubjectData
## The markets of the provinces, and the barns of the factor who buys the crown's goods. `state.market`.

## A province's code -> its market.
var provinces: Dictionary[String, ProvinceMarket] = {}
## The roads that something went over in the last month, in the order MarketTrade walks them. A road's units are
## the net of the month, what went one way less what went the other.
var roads: Array[MarketRoad] = []
## What the factor has been sold of each pool and has not yet sold on, in the goods' worth (GoodsFactor, the way to
## them).
var factor_civil := 0
var factor_strategic := 0


## What lies in the factor's barns of `pool`.
func barns_of(pool: String) -> int:
	return factor_civil if pool == "civil" else factor_strategic


## Keeps `worth` as what lies in the factor's barns of `pool`.
func keep_barns(pool: String, worth: int) -> void:
	touch()
	if pool == "civil":
		factor_civil = worth
	else:
		factor_strategic = worth


## Keeps `market` as the market of province `code`.
func open(code: String, market: ProvinceMarket) -> void:
	_put(provinces, code, market)


## Province `code` has no market any more.
func close(code: String) -> void:
	_drop(provinces, code)


## Keeps `went` as the roads of the month, in place of the last month's.
func keep_roads(went: Array[MarketRoad]) -> void:
	touch()
	roads.clear()
	for road in went:
		_add(roads, road)


## The market of province `code`, to be written; null for none.
func market_to_write(code: String) -> ProvinceMarket:
	return _edit(provinces, code) as ProvinceMarket
