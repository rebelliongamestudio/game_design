class_name MarketCauses
extends RefCounted
## Why a price is what it is. Each shelf of a province's market (MarketShelf.causes) keeps what has moved its stock
## of late, in thousandths of a unit, more goods positive, under a code of _CODES: `fields` what the hazards took of
## its own rent, `hands` what its hands turn over what comes with them at rest, `trade` what came in over the roads
## less what went, `thrift` what the price holds back of the need (less than nothing where it has more eaten), `law`
## what the laws take off what would be eaten, `king` and `army` what the crown and its army put on the market or take
## off it (_note). Each month every cause is first kept at market_cause_kept per mille (data/economy/balance.csv), then
## gets the month's units.
##
## What a price stands over or under the base is told in lines (of). A cause's goods are worth what they move the
## cover, at the slope of the price line on the side of the normal cover where the stock now lies. The line _LAND is
## what is left of the price that the stock asks: what this land has long made and eaten. The line _STEP is what the
## posted price has still to go, a price moving one step a month. Units and prices as MarketPrice has them.

const _CODES: Array[String] = ["fields", "hands", "trade", "thrift", "law", "king", "army"]
const _LAND := "land"
const _STEP := "step"


## One line of a price: what it comes of (a code of _CODES, _LAND or _STEP) and the gold by which it makes a cart
## dearer, negative for cheaper.
class Line extends RefCounted:
	var cause := ""
	var gold := 0

	func _init(of_cause: String, of_gold: int) -> void:
		cause = of_cause
		gold = of_gold

	## The words of what this line says pulls at the price of `pool` on the market `code`, "" for the realm, over
	## which the merchants, the land and the king's and the army's buying are told otherwise than in a province.
	func told(code: String, pool: String) -> Dictionary:
		var table := "economy.why"
		if code == "" and cause in ["trade", _LAND, "king", "army"]:
			table = "economy.why_realm"
		return Msg.make("%s.%s.%s.%s" % [table, cause, pool, "dearer" if gold > 0 else "cheaper"])


## Adds `brought` units of `cause` to what `shelf` keeps, at once and without fading; a cause that comes to nothing
## leaves the list, which is in the order of _CODES. `shelf` is of a market taken to be written
## (MarketData.market_to_write).
static func _note(shelf: MarketShelf, cause: String, brought: int) -> void:
	assert(cause in _CODES, "no such cause of a price: " + cause)
	if brought == 0:
		return
	var at := 0
	while at < shelf.causes.size() and _CODES.find(shelf.causes[at].code) < _CODES.find(cause):
		at += 1
	if at == shelf.causes.size() or shelf.causes[at].code != cause:
		var added := MarketCause.new()
		added.code = cause
		shelf.causes.insert(at, added)
	shelf.causes[at].thousandths += brought * 1000
	if shelf.causes[at].thousandths == 0:
		shelf.causes.remove_at(at)


## The whole units that `shelf` keeps under `cause`, what is less than one left out.
static func _units(shelf: MarketShelf, cause: String) -> int:
	for held in shelf.causes:
		if held.code == cause:
			@warning_ignore("integer_division")  # whole units, towards nothing from either side
			return held.thousandths / 1000
	return 0


## A month on the shelf of `pool`: what it keeps fades, and it gets the causes of what `month` did.
static func _settle_month(repo: DataRepository, shelf: MarketShelf, month: ProvinceMarkets.Month, pool: String) -> void:
	__fade(shelf, int(repo.bal("market_cause_kept")))
	var wanted := month.eaten[pool] + month.short[pool]   # what would have been eaten, there or not
	_note(shelf, "fields", -month.lost[pool])
	_note(shelf, "hands", month.brought[pool] - month.rest[pool])
	_note(shelf, "trade", month.came[pool] - month.went[pool])
	_note(shelf, "thrift", month.need[pool] - wanted)
	_note(shelf, "law", month.unruled[pool] - wanted)


## The gold a cart of `pool` fetches on the market of province `code`; for "" over the realm, the mean of its
## provinces' prices by their needs. To the nearest whole, a half up; 0 where there is no market, or nobody to need it.
static func gold_a_cart(repo: DataRepository, state: GameState, code: String, pool: String) -> int:
	return __whole_gold(repo, pool, ProvinceMarkets._priced(repo, state, code, pool))


## The gold a cart more than it fetched there a month ago, negative for less.
static func trend(repo: DataRepository, state: GameState, code: String, pool: String) -> int:
	return gold_a_cart(repo, state, code, pool) \
		- __whole_gold(repo, pool, ProvinceMarkets._priced(repo, state, code, pool, true))


## The gold a cart of `pool` fetches at the base price: a unit of goods is worth one gold there.
static func base_gold(repo: DataRepository, pool: String) -> int:
	return GoodsFigure.units_a_cart(pool, repo)


## The lines of the price of `pool` in the province `code`, "" for the realm, its provinces' weighed by their needs:
## the dearest first, equal gold in the order of _CODES, _LAND, _STEP. They add up to gold_a_cart over the gold of a
## cart at the base price, and a line of no gold is left out. Where nothing is needed there are none.
static func of(repo: DataRepository, state: GameState, code: String, pool: String) -> Array[Line]:
	var parts: Dictionary[String, int] = {}   # cause -> per mille of the base price, times the weight it has
	var priced := 0
	var weight := 0
	var weights := ProvinceMarkets._weights(repo, state, code, pool)
	for province: String in weights:
		# the realm's weights are its provinces' needs already
		var need := weights[province] if code == "" else ProvinceMarkets.need_of(repo, state, province, pool)
		if need == 0:
			continue
		var shelf := state.market.provinces[province].shelf(pool)
		var here := __per_mille(repo, shelf, need)
		for cause: String in here:
			parts[cause] = parts.get(cause, 0) + weights[province] * here[cause]
		priced += weights[province] * shelf.price
		weight += weights[province]
	if weight == 0:
		return []
	var base := base_gold(repo, pool)
	return __in_gold(parts, base, weight, __gold(base, priced, weight) - base)


static func __fade(shelf: MarketShelf, kept: int) -> void:
	for i in range(shelf.causes.size() - 1, -1, -1):
		@warning_ignore("integer_division")  # whole thousandths, towards nothing from either side
		shelf.causes[i].thousandths = shelf.causes[i].thousandths * kept / 1000
		if shelf.causes[i].thousandths == 0:
			shelf.causes.remove_at(i)


## The gold a cart of a price as ProvinceMarkets._priced gives it; 0 where nothing is weighed.
static func __whole_gold(repo: DataRepository, pool: String, priced: PackedInt64Array) -> int:
	return 0 if priced[1] == 0 else __gold(base_gold(repo, pool), priced[0], priced[1])


## The gold a cart of a price of `priced` / `weight` per mille of the base, which is `base` gold, to the nearest
## whole, a half up.
static func __gold(base: int, priced: int, weight: int) -> int:
	@warning_ignore("integer_division")  # whole gold, the products first
	return (base * priced + 500 * weight) / (1000 * weight)


## The lines of one shelf against a month's need of `need`, cause -> per mille of the base price: they add up to what
## its price stands over the base.
static func __per_mille(repo: DataRepository, shelf: MarketShelf, need: int) -> Dictionary[String, int]:
	var normal := int(repo.bal("market_cover_normal"))
	var lasts := MarketPrice._cover(repo, shelf.stock, need)
	var slope := int(repo.bal("market_price_ceiling")) - ProvinceMarket.BASE_PRICE if lasts <= normal \
		else ProvinceMarket.BASE_PRICE - int(repo.bal("market_price_floor"))
	var asked := MarketPrice._asked(repo, lasts)
	var out: Dictionary[String, int] = {}
	var land := asked - ProvinceMarket.BASE_PRICE
	for held in shelf.causes:
		@warning_ignore("integer_division")  # whole per mille, the products first; _LAND takes what is left
		out[held.code] = -held.thousandths * slope / (need * normal)
		land -= out[held.code]
	out[_LAND] = land
	out[_STEP] = shelf.price - asked
	return out


## `parts` (cause -> thousandths of the base price, times `weight`) in whole gold that adds up to `total`: each is
## rounded down, and the gold still to give goes by the largest remainder, ties to the earlier of _CODES, _LAND, _STEP.
static func __in_gold(parts: Dictionary[String, int], base: int, weight: int, total: int) -> Array[Line]:
	var order: Array[String] = _CODES.duplicate()
	order.append_array([_LAND, _STEP])
	var out: Array[Line] = []
	var left: Dictionary[String, int] = {}   # what rounding down left of each, of `scale`
	var scale := 1000 * weight
	var still := total
	for cause in order:
		if not parts.has(cause):
			continue
		var exact := base * parts[cause]
		left[cause] = posmod(exact, scale)
		@warning_ignore("integer_division")  # it divides exactly, the remainder taken off
		var line := Line.new(cause, (exact - left[cause]) / scale)
		still -= line.gold
		out.append(line)
	var by_remainder := out.duplicate()
	by_remainder.sort_custom(func(a: Line, b: Line) -> bool:
		if left[a.cause] != left[b.cause]:
			return left[a.cause] > left[b.cause]
		return order.find(a.cause) < order.find(b.cause))
	for i in still:
		by_remainder[i].gold += 1
	out = out.filter(func(line: Line) -> bool: return line.gold != 0)
	out.sort_custom(func(a: Line, b: Line) -> bool:
		return a.gold > b.gold or (a.gold == b.gold and order.find(a.cause) < order.find(b.cause)))
	return out
