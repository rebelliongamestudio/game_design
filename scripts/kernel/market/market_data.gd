class_name MarketData
extends SubjectData
## The markets of the provinces. `state.market`.

## A province's code -> its market.
var provinces: Dictionary[String, ProvinceMarket] = {}


## Keeps `market` as the market of province `code`.
func open(code: String, market: ProvinceMarket) -> void:
	_put(provinces, code, market)


## Province `code` has no market any more.
func close(code: String) -> void:
	_drop(provinces, code)


## The market of province `code`, to be written; null for none.
func market_to_write(code: String) -> ProvinceMarket:
	return _edit(provinces, code) as ProvinceMarket
