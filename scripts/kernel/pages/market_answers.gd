class_name MarketAnswers
extends KernelAnswers
## What the kernel answers about the markets of the provinces (docs/architecture/KERNEL_INTERFACE.md §6):
## `kernel.market`, by a province's code and a pool (GoodWorth.POOLS); "" is the realm where a price is asked. A
## province without a market answers 0 or nothing. Worked out when asked: who keeps an answer keeps it until `key`
## moves.


## The provinces of the realm that have a market, by code. A province lost since the last month's turn, whose market
## still stands, is not one.
func provinces() -> Array[String]:
	return _provinces(_repo, _state())


static func _provinces(repo: DataRepository, state: GameState) -> Array[String]:
	var out: Array[String] = []
	out.assign(ProvinceMarkets.codes(state).filter(func(code: String) -> bool:
		return CrownTrade.has_market(repo, state, code)))
	return out


## What a cart of the pool fetches at the base price, whole gold (MarketCauses.base_gold).
func base_gold(pool: String) -> int:
	return MarketCauses.base_gold(_repo, pool)


## How long what lies there lasts against the month's need under the laws, per mille of a month; "" for all the
## realm's stock against all its need (ProvinceMarkets.cover_of).
func cover(code: String, pool: String) -> int:
	return ProvinceMarkets.cover_of(_repo, _state(), code, pool)


## The gold a cart of the pool fetches there, "" for the realm at the mean of its provinces' prices by their needs
## (MarketCauses.gold_a_cart).
func gold_a_cart(code: String, pool: String) -> int:
	return MarketCauses.gold_a_cart(_repo, _state(), code, pool)


## The gold a cart more than it fetched a month ago, negative for less.
func trend(code: String, pool: String) -> int:
	return gold_a_cart(code, pool) - MarketCauses.gold_a_month_ago(_repo, _state(), code, pool)


## What the price is made of, line by line (MarketCauses.of).
func why(code: String, pool: String) -> Array[MarketCauses.Line]:
	return MarketCauses.of(_repo, _state(), code, pool)


## What the king can do about the price there (MarketLever._of).
func levers(code: String, pool: String) -> Array[MarketLever]:
	return MarketLever._of(_repo, _state(), code, pool)


## What a cart would fetch there two month's ends on, as things stand and with each of `of_levers`, still to be
## worked out: it reads a copy of the state as it is now, a little at each `step` (MarketAhead). The levers are those
## `levers` gave at the same `key`. A caller finishes the reading under way before it begins the next (`key`).
func ahead(code: String, pool: String, of_levers: Array[MarketLever]) -> MarketAhead:
	return MarketAhead.new(_repo, _state(), code, pool, of_levers)


## Moves with anything the answers here read of the reign: a change key (KERNEL_INTERFACE.md §6.3). The markets and
## the factor's barns; the month, the land and what lies on it, the laws; the crown's purses and goods; who stands
## where, and what keeps an order waiting. 0 with no reign. It moves far more often than the prices do, every day
## of a running clock among them: a reading begun anew at each move, and the one under way dropped, would never be
## told.
func key() -> int:
	var state := _state()
	if state == null:
		return 0
	return hash([state.get_instance_id(), state.tick, state.family_name, state.world.hash(), state.story_hold.put_down,
		state.market.revision, state.land.revision, state.country.revision, state.realm.revision,
		state.people.revision, state.force.revision, state.siege.revision, state.orders.revision])
