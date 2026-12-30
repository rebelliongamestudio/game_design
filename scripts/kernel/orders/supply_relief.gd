class_name SupplyRelief
extends RefCounted
## The next town, when one that feeds supply lines runs low: which towns take over the regiments that draw
## on it, and the one order that sends them all there (`ORDER`). Worked out when the king reads the Marshal's
## letter (ArmyLetters), so it names the regiments and the stores as they are then. Nothing of it is kept.
## Regiments that no town feeds find theirs by the same search and get it by the same order, `from` UNFED.

const ORDER := "SUPPLY_TOWN_CHANGE"  ## params: from, town, regiments; each keeps the load its line has
const UNFED := ""  ## the `from` of the regiments that no town feeds


## A town that takes over some of them.
class Share:
	extends RefCounted
	var town := ""
	var regiments: Array[String] = []
	## How long its stores last with them and all who draw on it already.
	var days := 0
	var km := 0  ## their roads from it, added up


class Plan:
	extends RefCounted
	var from := ""
	## The largest share first.
	var shares: Array[Share] = []
	## Those no town can take, and why (a message).
	var left: Array[String] = []
	var why := {}


## The most a town can do: how many regiments its stores feed were every road open and straight, and those roads.
class Bound:
	extends RefCounted
	var town := ""
	var n := 0
	var km := 0


## A town the search is trying: its roads first, then what each regiment takes of its stores.
class Trial:
	extends RefCounted
	var share := Share.new()
	var away: Dictionary[String, int] = {}  ## regiment -> km: by road once it is looked for, till then as the crow flies
	var most := 0  ## how many of them the stores can feed at the most
	var roads: Array[String] = []  ## still to look for
	var able: Array[String] = []  ## still to be fed
	var units := 0  ## what the share takes in a month


## One search for the towns that take over from `from`. A road costs far more than all else here, and what is
## lost on it the most of that: each is looked for once, and only while its town may still be the best.
## `step` does at most one road's worth, so that a screen can spread it over its frames.
class Search:
	extends RefCounted
	const TOO_FAR := -1
	const CUT := -2

	## Whole once `step` has said so.
	var plan := Plan.new()
	var __waiting: Array[String] = []
	var __asked: Array[Bound] = []  ## the towns of this round still to try, the most promising first
	var __found: Share  ## the best of this round so far
	var __trial: Trial  ## the town being tried
	var __round := false
	var __repo: DataRepository
	var __state: GameState
	var __foes: SupplyLines.Foes
	var __towns: Array[String] = []
	var __days := 0  ## how long the town must be able to feed them; those with nothing to eat ask for less
	var __pledged: Dictionary[String, int] = {}  ## what the lines take from each town in a month
	var __rate: Dictionary[String, int] = {}  ## the load each regiment's line has
	var __least: Dictionary[String, int] = {}  ## what any town sends him in a month at the least: the road takes nothing
	var __sent: Dictionary[String, Dictionary] = {}  ## town -> regiment -> what it sends him in a month, by an open road (`__month`)
	var __open: Dictionary[String, Dictionary] = {}  ## town -> regiment -> the open road
	var __away: Dictionary[String, Dictionary] = {}  ## town -> regiment -> km as the crow flies, of those the wagons might reach
	var __km: Dictionary[String, Dictionary] = {}  ## town -> regiment -> km by road, TOO_FAR or CUT; the roads looked for

	## `unfed` are those that no town feeds, when `from` is UNFED.
	func _init(repo: DataRepository, state: GameState, from: String, unfed: Array[String] = []) -> void:
		plan.from = from
		__waiting = SupplyRelief.fed_by(repo, state, from) if from != UNFED else unfed.duplicate()
		if __waiting.is_empty():
			return
		__repo = repo
		__state = state
		__pledged = SupplyRelief.pledged(repo, state, from)
		__days = int(repo.bal("supply_warn_town_days" if from == UNFED else "supply_next_town_days"))
		var rear := RealmRear.of(repo, state)
		var km_px := float(MapCoords.metres_per_pack_px(repo)) / 1000.0
		var most := repo.bal("supply_point_max_days") * repo.bal("supply_wagon_km_per_day")
		for town: String in TownStores.realm_towns(repo, state):
			if town != from:
				__towns.append(town)
				__away[town] = {}
				__km[town] = {}
				__sent[town] = {}
				__open[town] = {}
		for code in __waiting:
			__rate[code] = SupplyRelief.rate_of(state, code)
			__least[code] = SupplyLines.month_sent(repo, state, code, __rate[code], 0)
			var at := Units.position_of(repo, state, Units.row(repo, code, state))
			for town in __towns:
				var px := Burg.px_of(repo, town)
				var km := int(px.distance_to(at) * km_px)
				if km <= most and not SupplyLines.is_ahead(repo, rear, at, px):
					__away[town][code] = km

	## Does a little more; true when `plan` is whole. In each round the town that can feed the most of those still
	## waiting takes over from the rest, of two the nearer to them by road.
	func step() -> bool:
		if __trial != null:
			__try_on()
		elif __waiting.is_empty():
			return true
		elif not __round:
			__begin_round()
		else:
			while __trial == null and not __asked.is_empty():
				var most: Bound = __asked.pop_front()
				if __beats(most.n, most.km, __found):
					__trial = Trial.new()
					__trial.share.town = most.town
					__trial.away = __near(most.town, __waiting)
					__trial.most = most.n
					__trial.roads = __trial.away.keys()
			if __trial == null:
				return __end_round()
		return false

	func __begin_round() -> void:
		__round = true
		__found = null
		for town in __towns:
			var most := __at_most(town, __waiting)
			if most.n > 0:
				__asked.append(most)
		__asked.sort_custom(func(a: Bound, b: Bound) -> bool:
			if a.n != b.n:
				return a.n > b.n
			return a.km < b.km if a.km != b.km else a.town < b.town)

	## The best of the round takes over, and its regiments draw on it from now on; true when there was none.
	func __end_round() -> bool:
		__round = false
		if __found == null:
			plan.why = __why(__waiting)
			plan.left = __waiting
			return true
		plan.shares.append(__found)
		for code in __found.regiments:
			__pledged[__found.town] = int(__pledged.get(__found.town, 0)) + int(__sent[__found.town][code])
			__waiting.erase(code)
		return false

	## The town being tried: a road more, then, the nearest first, a regiment more that its stores feed. It is left as
	## soon as its roads show that it is no better than the best; with none found yet every road is looked for (`__why`).
	func __try_on() -> void:
		var town := __trial.share.town
		if not __trial.roads.is_empty():
			var code: String = __trial.roads.pop_front()
			var km := __road(town, code)
			if km >= 0:
				__trial.away[code] = km
			else:
				__trial.away.erase(code)
				__trial.most = __most_of(town, __trial.away.keys())
			if __found != null and not __beats(__trial.most, __least_km(__trial.away, __trial.most), __found):
				__trial = null
			elif __trial.roads.is_empty():
				__trial.able = __trial.away.keys()
				__trial.able.sort_custom(func(a: String, b: String) -> bool:
					return __km[town][a] < __km[town][b] if __km[town][a] != __km[town][b] else a < b)
			return
		var share := __trial.share
		if not __trial.able.is_empty():
			var code: String = __trial.able.pop_front()
			if __holds(town, __trial.units + __least[code]) and __holds(town, __trial.units + __month(town, code)):
				__trial.units += __month(town, code)
				share.regiments.append(code)
				share.km += int(__km[town][code])
			return
		share.days = TownStores.days_of_stock(__state, town, int(__pledged.get(town, 0)) + __trial.units)
		if __beats(share.regiments.size(), share.km, __found):
			__found = share
		__trial = null

	## Whether a town that feeds `n` regiments by roads of `km` together is better than `found` (null: any is).
	func __beats(n: int, km: int, found: Share) -> bool:
		if found == null or n != found.regiments.size():
			return n > (0 if found == null else found.regiments.size())
		return km < found.km

	## Why no town takes over the regiments `left`, whose roads have all been looked for: a road the king can clear
	## comes first, then stores he can fill, then that there is no other town.
	func __why(left: Array[String]) -> Dictionary:
		var cut := ""
		var nearest := 0
		for town in __towns:
			for code in left:
				if __km[town].get(code, TOO_FAR) == CUT and (cut == "" or __away[town][code] < nearest):
					cut = town
					nearest = __away[town][code]
		if cut != "":
			return Msg.make("letter.supply.no_town_cut", {"town": cut})
		for code in left:
			for town in __towns:
				if __away[town].has(code) and __road(town, code) != TOO_FAR:
					return Msg.make("letter.supply.no_town_small")
		return Msg.make("letter.supply.no_town_far")

	func __holds(town: String, more: int) -> bool:
		return TownStores.days_of_stock(__state, town, int(__pledged.get(town, 0)) + more) >= __days

	func __at_most(town: String, waiting: Array[String]) -> Bound:
		var away := __near(town, waiting)
		var out := Bound.new()
		out.town = town
		out.n = __most_of(town, away.keys())
		out.km = __least_km(away, out.n)
		return out

	## Those of `waiting` the wagons might reach from `town` -> km as the crow flies.
	func __near(town: String, waiting: Array[String]) -> Dictionary[String, int]:
		var out: Dictionary[String, int] = {}
		for code in waiting:
			if __away[town].has(code):
				out[code] = __away[town][code]
		return out

	## How many of `codes` the stores feed at the most: the road takes nothing.
	func __most_of(town: String, codes: Array[String]) -> int:
		var months: Array = codes.map(func(code: String) -> int: return __least[code])
		months.sort()
		var n := 0
		var units := 0
		for month: int in months:
			units += month
			if not __holds(town, units):
				break
			n += 1
		return n

	## The shortest that the roads to `n` of those in `away` (regiment -> km) can be together.
	func __least_km(away: Dictionary[String, int], n: int) -> int:
		var kms := away.values()
		kms.sort()
		return kms.slice(0, n).reduce(func(sum: int, km: int) -> int: return sum + km, 0)

	func __road(town: String, code: String) -> int:
		if not __km[town].has(code):
			var road := SupplyLines.road_px(__repo, __state, code, town)
			var km := SupplyLines.road_km(__repo, road)
			if SupplyLines.wagon_days(__repo, km) > int(__repo.bal("supply_point_max_days")):
				km = TOO_FAR
			else:
				if __foes == null:
					__foes = SupplyLines.Foes.of(__repo, __state)
				if not SupplyLines.siege_cut(__repo, __state, code, road).is_empty() \
						or not SupplyLines.cut_point(__repo, __state, road, __foes).is_empty():
					km = CUT
				else:
					__open[town][code] = road
			__km[town][code] = km
		return __km[town][code]

	## What `town` sends `code` in a month by the open road that `__road` found.
	func __month(town: String, code: String) -> int:
		if not __sent[town].has(code):
			__sent[town][code] = SupplyLines.month_sent(__repo, __state, code, __rate[code],
				SupplyRoad.along(__repo, __state, code, town, __open[town][code]).loss_permille)
		return __sent[town][code]


## Whether `town` can feed the lines that draw on it for fewer than supply_warn_town_days.
static func runs_low(repo: DataRepository, state: GameState, town: String) -> bool:
	var draw := 0
	for code: String in state.march.supply_lines:
		var line: SupplyLine = state.march.supply_lines[code]
		if line.town == town and line.state == SupplyLines.FLOWING:
			draw += SupplyLines.month_sent(repo, state, code, line.rate, SupplyRoad.of(repo, state, code).loss_permille)
	return draw > 0 and TownStores.days_of_stock(state, town, draw) < int(repo.bal("supply_warn_town_days"))


## The king's regiments whose open line draws on `town`, with no other town on its way to them.
static func fed_by(repo: DataRepository, state: GameState, town: String) -> Array[String]:
	var out: Array[String] = []
	for code: String in state.march.supply_lines:
		var line: SupplyLine = state.march.supply_lines[code]
		if line.town == town and line.state == SupplyLines.FLOWING and line.pending == null \
				and state.regiments.has(code) and HouseMen.is_kings(repo, state, code):
			out.append(code)
	out.sort()
	return out


## Whether a supply order can help `code`: a regiment of the king's with men in the field whose line is broken or
## that has none, with no order for one on its way.
static func is_unfed(repo: DataRepository, state: GameState, code: String) -> bool:
	if not state.regiments.has(code) or Units.is_naval(repo, code, state) or not HouseMen.is_kings(repo, state, code) \
			or ArmySystem.fit_count(repo, state, code) <= 0 or SupplyLines.home_town(repo, state, code) != "":
		return false
	var line := SupplyLines.line(state, code)
	return line == null or (line.state in [SupplyLines.CUT, SupplyLines.FRONT] and line.pending == null)


## The load that `code`'s line has, whole where it has none.
static func rate_of(state: GameState, code: String) -> int:
	var line := SupplyLines.line(state, code)
	return line.rate if line != null else 1000


## Who takes over the regiments that draw on `from`: the nearest town that can feed them all for
## supply_next_town_days, else the one that can feed the most, and so on for the rest.
static func plan(repo: DataRepository, state: GameState, from: String) -> Plan:
	return __whole(Search.new(repo, state, from))


## Who feeds `codes`, which no town feeds (`is_unfed`): as `plan`, but supply_warn_town_days will do.
static func plan_unfed(repo: DataRepository, state: GameState, codes: Array[String]) -> Plan:
	return __whole(Search.new(repo, state, UNFED, codes))


static func __whole(search: Search) -> Plan:
	while not search.step():
		pass
	return search.plan


## The order that sends a share's regiments to its town, unchecked.
static func order_of(from: String, share: Share) -> ActionRequest:
	return ActionRequest.make(ORDER, {"from": from, "town": share.town, "regiments": share.regiments.duplicate()})


## What the order takes from the treasury now: a warrant to the town and a courier for each regiment.
static func gold_of(repo: DataRepository, state: GameState, regiments: Array) -> int:
	var gold := 0
	for code: String in regiments:
		gold += int(OrderCost.gold_of(repo, "SUPPLY_POINT_SET")) + ActionValidators.fee_for(repo, state, code, false)
	return gold


## Why the order `req` cannot be given now, or Msg.ok().
static func refusal(repo: DataRepository, state: GameState, req: ActionRequest) -> Dictionary:
	var from := str(req.params.get("from", ""))
	var town := str(req.params.get("town", ""))
	var regiments: Variant = req.params.get("regiments", [])
	if not regiments is Array or (regiments as Array).is_empty():
		return Msg.make("order.refused.none_draw_on", {"town": from if from != UNFED else town})
	if not TownStores.is_realm_town(repo, state, town):
		return Msg.make("order.refused.not_realm_town", {"town": town})
	var drawing := fed_by(repo, state, from)
	for code: Variant in regiments:
		if from == UNFED:
			if not is_unfed(repo, state, str(code)):
				return Msg.make("order.refused.is_fed", {"regiment": str(code)})
		elif not str(code) in drawing:
			return Msg.make("order.refused.not_drawing", {"regiment": str(code), "town": from})
		var why := SupplyLines.may_supply(repo, state, str(code), town)
		if not Msg.is_ok(why):
			return why
	var gold := gold_of(repo, state, regiments)
	if Purses.available_gold(state) < gold:
		return Purses.too_dear(state, gold, Msg.make("order.refused.no_gold", {"action": repo.action_named(ORDER), "gold": gold}))
	return Msg.ok()


## What the lines take from each town but `from` in a month, one that is to change counted at its new town.
static func pledged(repo: DataRepository, state: GameState, from: String) -> Dictionary[String, int]:
	var out: Dictionary[String, int] = {}
	for code: String in state.march.supply_lines:
		if Units.row(repo, code, state) == null:
			continue
		var line: SupplyLine = state.march.supply_lines[code]
		var town := line.pending.town if line.pending != null else line.town
		if town == from:
			continue
		var road := SupplyRoad.along(repo, state, code, town, SupplyLines.road_px(repo, state, code, town))
		out[town] = int(out.get(town, 0)) + SupplyLines.month_sent(repo, state, code,
			line.pending.rate if line.pending != null else line.rate, road.loss_permille)
	return out
