class_name MarketShelf
extends StateRecord
## What one pool of goods (GoodWorth.POOLS) has on a province's market: the units that lie there for sale, what they
## fetch and what they fetched a month ago, prices per mille of the base price, and what has moved the stock of late
## (MarketCauses). A part of ProvinceMarket
## (docs/architecture/KERNEL_INTERNALS.md §4): written on the market that MarketData.market_to_write hands out.

var stock := 0
var price := ProvinceMarket.BASE_PRICE
var before := ProvinceMarket.BASE_PRICE   ## the price as it stood before the last month's step
var causes: Array[MarketCause] = []        ## in the order of MarketCauses._CODES (MarketCauses._note)
