class_name ProvinceMarkets
extends RefCounted
## The month of the markets (state.market): every province of the crown's realm has one, and no other province has.
## In a month a market gets its share of the province's rent, the province's people eat of it at the price of the
## month past, goods go between neighbours from the cheap to the dear (MarketTrade), and the price of each pool takes
## its step towards what the stock then asks (MarketPrice). It moves nothing but the markets. Units and prices as
## MarketPrice has them; provinces are walked by code.


## What a month did in one province's market, the units by pool (GoodWorth.POOLS). Not saved.
class Month extends RefCounted:
	var made: Dictionary[String, int] = {}    ## came of the province's own rent
	var eaten: Dictionary[String, int] = {}
	var short: Dictionary[String, int] = {}   ## would have been eaten at that price, and was not there
	var came: Dictionary[String, int] = {}    ## came in from other provinces
	var went: Dictionary[String, int] = {}    ## went out to other provinces

	func _init() -> void:
		for pool: String in GoodWorth.POOLS:
			came[pool] = 0
			went[pool] = 0


## The markets as a reign begins: one in each province of the realm, market_open_cover months of its need in it.
static func open_reign(repo: DataRepository, state: GameState) -> void:
	for code: String in __realm_provinces(repo, state):
		__open(repo, state, code, int(repo.bal("market_open_cover")))


## A month of every market: province code -> what it did there. `besieged`: the towns under siege, which the caller
## hands in.
static func settle_month(repo: DataRepository, state: GameState, besieged: Array[String]) -> Dictionary[String, Month]:
	var provinces := __realm_provinces(repo, state)
	__follow_the_realm(repo, state, provinces)
	var months: Dictionary[String, Month] = {}
	for code: String in provinces:
		months[code] = __make_and_eat(repo, state, code)
	MarketTrade.settle(repo, state, besieged, months)   # once every province has made and eaten
	for code: String in provinces:   # once the goods have gone where they go
		__step_prices(repo, state, code)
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
	var people := RealmEconomy.people_of(repo, state, code)
	var market := ProvinceMarket.new()
	for pool: String in GoodWorth.POOLS:
		@warning_ignore("integer_division")  # whole units
		market.set_stock(pool, MarketPrice.need(repo, people, pool) * cover / 1000)
	state.market.open(code, market)


static func __make_and_eat(repo: DataRepository, state: GameState, code: String) -> Month:
	var month := Month.new()
	var market := state.market.market_to_write(code)
	var people := RealmEconomy.people_of(repo, state, code)
	var rent := RealmEconomy.realm_province(repo, state, code)
	for pool: String in GoodWorth.POOLS:
		@warning_ignore("integer_division")  # whole units
		var made := rent.of(pool) * int(repo.bal("market_share_%s" % pool)) / 1000
		var wanted := MarketPrice.eaten(repo, MarketPrice.need(repo, people, pool), market.price(pool))
		var eaten := mini(wanted, market.stock(pool) + made)
		market.set_stock(pool, market.stock(pool) + made - eaten)
		month.made[pool] = made
		month.eaten[pool] = eaten
		month.short[pool] = wanted - eaten
	return month


static func __step_prices(repo: DataRepository, state: GameState, code: String) -> void:
	var market := state.market.market_to_write(code)
	var people := RealmEconomy.people_of(repo, state, code)
	for pool: String in GoodWorth.POOLS:
		var lasts := MarketPrice.cover(repo, market.stock(pool), MarketPrice.need(repo, people, pool))
		market.set_price(pool, MarketPrice.next(repo, market.price(pool), MarketPrice.asked(repo, lasts)))
