class_name ProvinceMarket
extends StateRecord
## A province's market: the units of each pool of goods (GoodWorth.POOLS) that lie there for sale, and what each
## pool fetches, per mille of its base price. A row of MarketData.provinces. A StateRecord
## (docs/architecture/KERNEL_INTERNALS.md §4).

## The base price of a pool, per mille.
const BASE_PRICE := 1000

var civil_stock := 0
var strategic_stock := 0
var civil_price := BASE_PRICE
var strategic_price := BASE_PRICE


## The units of `pool` that lie there.
func stock(pool: String) -> int:
	return civil_stock if pool == "civil" else strategic_stock


## What `pool` fetches, per mille of its base price.
func price(pool: String) -> int:
	return civil_price if pool == "civil" else strategic_price


## Has `units` of `pool` lie there.
func set_stock(pool: String, units: int) -> void:
	touch()
	if pool == "civil":
		civil_stock = units
	else:
		strategic_stock = units


## Has `pool` fetch `permille` of its base price.
func set_price(pool: String, permille: int) -> void:
	touch()
	if pool == "civil":
		civil_price = permille
	else:
		strategic_price = permille
