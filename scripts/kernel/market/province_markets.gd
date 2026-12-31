class_name ProvinceMarkets
extends RefCounted
## The month of the markets (state.market): every province of the crown's realm has one, and no other province has.
## In a month a market gets its share of the province's rent, as the province's hands turn it (MarketHands), less of
## what is over the month's need as the market fills with a pool (MarketPrice.taken); the province's people eat of it
## what they need under the laws there (need_of) at the price of the month past, goods go between neighbours from the
## cheap to the dear (MarketTrade), each shelf keeps what moved it (MarketCauses), the price of each pool takes its
## step towards what the stock then asks (MarketPrice), and the hands theirs towards what the two new prices ask. It
## moves nothing but the markets. Units and prices as MarketPrice has them; provinces are walked by code.

## The laws that reach the markets: what a province needs (need_of), and for the tariff what a trip into it costs.
const LAWS: Array[String] = ["grain_ration", "tariff_rate"]


## A month in one province's market, the units by pool (GoodWorth.POOLS): what is needed in it (need_of), worked out
## once, and what the month did. Not saved.
class Month extends RefCounted:
	var need: Dictionary[String, int] = {}
	var plain: Dictionary[String, int] = {}   ## what its people would need with no law on it
	var lost: Dictionary[String, int] = {}    ## would have come of its rent too, and the hazards took it
	var rest: Dictionary[String, int] = {}    ## would come of the province's own rent with its hands at rest
	var brought: Dictionary[String, int] = {} ## comes of it by the hands as they stand, before the market takes its part
	var made: Dictionary[String, int] = {}    ## did come of it, by the hands as they stood and how full the market was
	var eaten: Dictionary[String, int] = {}
	var unruled: Dictionary[String, int] = {}   ## would have been eaten at that price with no law on the need
	var short: Dictionary[String, int] = {}   ## would have been eaten at that price, and was not there
	var came: Dictionary[String, int] = {}    ## came in from other provinces
	var went: Dictionary[String, int] = {}    ## went out to other provinces

	func _init() -> void:
		for pool: String in GoodWorth.POOLS:
			came[pool] = 0
			went[pool] = 0

	## The month of the province `code` as it begins.
	static func of(repo: DataRepository, state: GameState, code: String) -> Month:
		var month := Month.new()
		var people := RealmEconomy.people_of(repo, state, code)
		for pool: String in GoodWorth.POOLS:
			month.need[pool] = ProvinceMarkets.need_of(repo, state, code, pool)
			month.plain[pool] = MarketPrice.need(repo, people, pool)
		return month


## The units of `pool` that the province `code` needs in a month, under the laws in force there: what its people need
## (MarketPrice.need), and of civil goods market_tariff_demand per mille less for each point of its tariff over the
## reign's opening rate (more for each under it), then market_ration_need per mille of that where the grain law is
## `ration`. No law moves the need of strategic goods.
static func need_of(repo: DataRepository, state: GameState, code: String, pool: String) -> int:
	var need := MarketPrice.need(repo, RealmEconomy.people_of(repo, state, code), pool)
	if pool != "civil":
		return need
	@warning_ignore("integer_division")  # whole units
	need = need * (1000 - int(repo.bal("market_tariff_demand")) * _tariff_over_opening(repo, state, code)) / 1000
	if LawSystem.value(repo, state, "grain_ration", code) != "ration":
		return need
	@warning_ignore("integer_division")  # whole units
	return need * int(repo.bal("market_ration_need")) / 1000


## The points by which the tariff in force in the province `code` stands over the rate the reign opened with
## (WorldLedger.opening_rates), negative under it; 0 where there is no tariff law.
static func _tariff_over_opening(repo: DataRepository, state: GameState, code: String) -> int:
	var stands := LawSystem.value(repo, state, "tariff_rate", code)
	if not stands.is_valid_int():
		return 0
	return int(stands) - int(WorldLedger.opening_rates(repo)["tariff_rate"])


## The posted price of `pool` in the province `code`, per mille of the base price; the base price where the province
## has no market.
static func posted_price(state: GameState, code: String, pool: String) -> int:
	var market: ProvinceMarket = state.market.provinces.get(code)
	return ProvinceMarket.BASE_PRICE if market == null else market.shelf(pool).price


## What `pool` fetches today where the province `code` trades, per mille of the base price: its market's posted price;
## where it has no market, the realm's (the mean of its provinces' by their needs), and the base price where the realm
## has none.
static func price_at(repo: DataRepository, state: GameState, code: String, pool: String) -> int:
	var priced := _priced(repo, state, code if state.market.provinces.has(code) else "", pool)
	if priced[1] == 0:
		return ProvinceMarket.BASE_PRICE
	@warning_ignore("integer_division")  # a whole per mille
	return priced[0] / priced[1]


## What the price of `pool` on the market `code` is made of, as [the prices times their weights, the weights]: the
## price, per mille of the base, is the one over the other. A province's own market alone; for "" the mean of the
## realm's by their needs. Both 0 where there is no market, or nobody to need the goods. With `before`, the prices as
## they stood before the last month's step (MarketShelf.before), by today's weights.
static func _priced(repo: DataRepository, state: GameState, code: String, pool: String,
		before := false) -> PackedInt64Array:
	var out := PackedInt64Array([0, 0])
	var weights := _weights(repo, state, code, pool)
	for province: String in weights:
		var shelf := state.market.provinces[province].shelf(pool)
		out[0] += weights[province] * (shelf.before if before else shelf.price)
		out[1] += weights[province]
	return out


## The provinces that the market `code` is made of: itself alone, or for "" every province of the realm that has a
## market, by code.
static func _codes(repo: DataRepository, state: GameState, code: String) -> Array[String]:
	var out: Array[String] = []
	if code != "":
		if state.market.provinces.has(code):
			out.append(code)
		return out
	var realm := repo.resolve_realm("player_realm")
	for province: String in state.market.provinces.keys():
		if state.land.realm_of(province) == realm:
			out.append(province)
	out.sort()
	return out


## The provinces that the market `code` is made of (_codes), and what each weighs: itself alone, or for "" each by its
## need of `pool`.
static func _weights(repo: DataRepository, state: GameState, code: String, pool: String) -> Dictionary[String, int]:
	var out: Dictionary[String, int] = {}
	for province: String in _codes(repo, state, code):
		out[province] = 1 if code != "" else need_of(repo, state, province, pool)
	return out


## How long what lies on the market `code` lasts against its month's need under its laws (need_of), per mille of a
## month (MarketPrice.cover); for "" all the realm's stock against all its need. 0 where there is no market.
static func cover(repo: DataRepository, state: GameState, code: String, pool: String) -> int:
	var stock := 0
	var need := 0
	var provinces := _codes(repo, state, code)
	for province in provinces:
		stock += state.market.provinces[province].shelf(pool).stock
		need += need_of(repo, state, province, pool)
	return 0 if provinces.is_empty() else MarketPrice.cover(repo, stock, need)


## The markets as a reign begins: one in each province of the realm, market_open_cover months of its need in it.
static func open_reign(repo: DataRepository, state: GameState) -> void:
	for code: String in __realm_provinces(repo, state):
		__open(repo, state, code, int(repo.bal("market_open_cover")))


## A month of every market: province code -> what it did there. `besieged`: the towns under siege, which the caller
## hands in. `rents`: the realm's rents of the month by province (RealmEconomy.RealmMonth.provinces), from a caller
## that settles the same month many times over and asks them once; left out, they are asked here.
static func settle_month(repo: DataRepository, state: GameState, besieged: Array[String],
		rents: Dictionary[String, MonthYield] = {}) -> Dictionary[String, Month]:
	var provinces := __realm_provinces(repo, state)
	__follow_the_realm(repo, state, provinces)
	if rents.is_empty():
		rents = RealmEconomy.realm(repo, state).provinces   # asked once: each asking reads the realm over
	var shares: Dictionary[String, int] = {}
	for pool: String in GoodWorth.POOLS:
		shares[pool] = int(repo.bal("market_share_%s" % pool))
	var months: Dictionary[String, Month] = {}
	for code: String in provinces:
		months[code] = Month.of(repo, state, code)
		__make_and_eat(repo, state.market.market_to_write(code), rents.get(code, MonthYield.new()), shares, months[code])
	MarketTrade.settle(repo, state, besieged, months)   # once every province has made and eaten
	for code: String in provinces:   # once the goods have gone where they go
		var market := state.market.market_to_write(code)
		for pool: String in GoodWorth.POOLS:
			MarketCauses.settle_month(repo, market.shelf(pool), months[code], pool)
		__step_prices(repo, market, months[code])
		market.hands = MarketHands.next(repo, market.hands,
			MarketHands.asked(repo, market.civil.price, market.strategic.price))
	return months


static func __realm_provinces(repo: DataRepository, state: GameState) -> Array[String]:
	var out := state.land.provinces_of(repo.resolve_realm("player_realm"))
	out.sort()
	return out


## A province the realm has lost has its market no more; one it has gained opens one at the normal cover.
static func __follow_the_realm(repo: DataRepository, state: GameState, provinces: Array[String]) -> void:
	var open: Array[String] = state.market.provinces.keys()
	open.sort()
	for code: String in open:
		if not code in provinces:
			state.market.close(code)
	for code: String in provinces:
		if not state.market.provinces.has(code):
			__open(repo, state, code, int(repo.bal("market_cover_normal")))


## A market at the base price with `cover` per mille of a month's need of each pool in it.
static func __open(repo: DataRepository, state: GameState, code: String, cover: int) -> void:
	var market := ProvinceMarket.new()
	for pool: String in GoodWorth.POOLS:
		@warning_ignore("integer_division")  # whole units
		market.shelf(pool).stock = need_of(repo, state, code, pool) * cover / 1000
	state.market.open(code, market)


## The province's share of its `rent`, as its hands turn it, comes on the market, and its people eat of it.
static func __make_and_eat(repo: DataRepository, market: ProvinceMarket, rent: MonthYield,
		shares: Dictionary[String, int], month: Month) -> void:
	for pool: String in GoodWorth.POOLS:
		@warning_ignore("integer_division")  # whole units
		month.rest[pool] = rent.of(pool) * shares[pool] / 1000
		@warning_ignore("integer_division")  # whole units
		month.lost[pool] = rent.lost_of(pool) * shares[pool] / 1000
	var comes := MarketHands.shifted(repo, month.rest["civil"], month.rest["strategic"], market.hands)
	for pool: String in GoodWorth.POOLS:
		var shelf := market.shelf(pool)
		var lasts := MarketPrice.cover(repo, shelf.stock, month.need[pool])   # before the month's goods
		month.brought[pool] = comes.x if pool == "civil" else comes.y
		var made := MarketPrice.taken(repo, month.brought[pool], month.need[pool], lasts)
		var wanted := MarketPrice.eaten(repo, month.need[pool], shelf.price)
		var eaten := mini(wanted, shelf.stock + made)
		shelf.stock += made - eaten
		month.made[pool] = made
		month.eaten[pool] = eaten
		month.short[pool] = wanted - eaten
		month.unruled[pool] = MarketPrice.eaten(repo, month.plain[pool], shelf.price)


static func __step_prices(repo: DataRepository, market: ProvinceMarket, month: Month) -> void:
	for pool: String in GoodWorth.POOLS:
		var shelf := market.shelf(pool)
		var lasts := MarketPrice.cover(repo, shelf.stock, month.need[pool])
		shelf.before = shelf.price
		shelf.price = MarketPrice.next(repo, shelf.price, MarketPrice.asked(repo, lasts))
