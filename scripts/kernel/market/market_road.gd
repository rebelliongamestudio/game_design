class_name MarketRoad
extends StateRecord
## What went between the markets of two provinces that touch in the last month (MarketTrade): their codes, `first`
## the earlier, and the units of each pool, the net of the month, positive from the first to the second. A row of
## MarketData.roads.

var first := ""
var second := ""
var civil := 0
var strategic := 0


## The units of `pool` that went from `first` to `second`, negative the other way.
func units(pool: String) -> int:
	return civil if pool == "civil" else strategic
