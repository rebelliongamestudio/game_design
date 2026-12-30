class_name Carts
extends RefCounted
## Amounts of goods as the player reads them: in carts. The kernel keeps both pools in units (one
## gold's worth); a cart holds cart_<pool>_units of them (data/economy/balance.csv). 100 carts and more
## are written whole, fewer to one decimal, and a little is "<0.1", never nothing. A store or an income
## is rounded down and a cost up. All by whole-number division.
## Words shows a line's cart params through here (its _as_civil_carts and like endings).

const __WHOLE_FROM_TENTHS := 1000   # 100 carts


## A store or an income: rounded down.
static func stored(units: int, pool: String, data: DataRepository) -> String:
	return __written(units, pool, data, false)


## A cost: rounded up.
static func cost(units: int, pool: String, data: DataRepository) -> String:
	return __written(units, pool, data, true)


## A change with its sign (a real minus sign): a gain's size rounded down as an income is, a loss's up as
## a cost is, so that a price reads the same when it is offered and once it is paid.
static func signed(units: int, pool: String, data: DataRepository) -> String:
	return ("−" if units < 0 else "+") + __written(absi(units), pool, data, units < 0)


static func __written(units: int, pool: String, data: DataRepository, up: bool) -> String:
	var size := GoodsFigure.units_a_cart(pool, data)
	var held := absi(units)
	var sign := "−" if units < 0 else ""
	@warning_ignore("integer_division")
	var tenths := (held * 10 + (size - 1 if up else 0)) / size
	if tenths >= __WHOLE_FROM_TENTHS:
		@warning_ignore("integer_division")
		return sign + UiPalette.format_int((held + (size - 1 if up else 0)) / size)
	if tenths == 0:
		return sign + "<0.1" if held > 0 else "0"
	@warning_ignore("integer_division")
	var whole := tenths / 10
	return sign + (str(whole) if tenths % 10 == 0 else "%d.%d" % [whole, tenths % 10])
