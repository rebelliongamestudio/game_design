class_name MarketData
extends SubjectData
## The markets of the provinces. `state.market`.

## A province's code -> its market.
var provinces: Dictionary[String, ProvinceMarket] = {}
## The roads that something went over in the last month, in the order MarketTrade walks them. A road's units are
## the net of the month, what went one way less what went the other.
var roads: Array[MarketRoad] = []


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
