class_name ArmyGear
extends RefCounted
## What a month in the field wears out of the army's gear, and how it is made good (docs/design/GAME_RULES.md,
## "Worn gear"). A man of a regiment under the king's orders wears out army_gear_permille thousandths of a unit of
## strategic goods in a month in the field (Regiment.PayDays). It is made good from the crown's stores, then the
## king's own, as far as they hold more than army_gear_food_kept months of the army's food outside the besieged
## towns; then bought on the provinces' markets with what the treasury holds over the pay the month's end will
## ask: what a regiment's own province has for sale first, then what the others have, the cheapest first, and the
## gold is spent in that order; then from the two stores again, as far as they hold more than army_gear_food_least
## months of that food. A province that is besieged or taken by arms sells nothing. What is still not made good
## costs the regiments training. Whole numbers; no RNG.

const _POOL := "strategic"
## The cause under which a market keeps what the army took off it (MarketCauses._CODES).
const _CAUSE := "army"
## The metrics of the crown's stores of strategic goods and of the king's own, in the order they give.
const _STORES: Array[String] = ["strategic", "lord_strategic"]
## The reason of the line that says gear was not made good.
const __SHORT := "world.month.gear_short"


## The units of strategic goods that the days in the field since the month's pay have worn out, rounded down once
## over the whole army.
static func _wanted(repo: DataRepository, state: GameState) -> int:
	return __worn(repo, __men_days(repo, state))


## Makes the month's wear good and returns what moved, for the month's report: out of the stores, bought, and what
## went short. `besieged`: the towns under siege, which the caller hands in: what lies in them is left there, and a
## province whose seat is among them sells nothing.
static func settle_month(repo: DataRepository, state: GameState, besieged: Array[String]) -> Array[Change.OfMetric]:
	var out: Array[Change.OfMetric] = []
	var men_days := __men_days(repo, state)
	var left := __from_stores(repo, state, besieged, "army_gear_food_kept", __worn(repo, men_days), out)
	if left > 0:
		var bought := __buy(repo, state, besieged, TownStores.apportion(left, men_days))
		if bought.x > 0:
			__move(state, out, "treasury", -bought.y,
				Msg.make("world.month.gear_bought", {"goods_as_strategic_carts": bought.x}))
			left -= bought.x
	left = __from_stores(repo, state, besieged, "army_gear_food_least", left, out)
	if left > 0:
		var lost := __go_short(repo, state, TownStores.apportion(left, men_days), left)
		if lost != null:
			out.append(lost)
	return out


## The units of gear that `lines` (settle_month's) say went short and cost the men training; 0 where none.
static func short_in(lines: Array[Change.OfMetric]) -> int:
	for line in lines:
		if Msg.key_of(line.reason) == __SHORT:
			return int(line.reason["params"]["goods_as_strategic_carts"])
	return 0


## Regiment -> its men x its days in the field, of the regiments under the king's orders: a house's that serves him
## among them, whether its free days or his pay keep it.
static func __men_days(repo: DataRepository, state: GameState) -> Dictionary[String, int]:
	var out: Dictionary[String, int] = {}
	for code: String in ArmyTraining.under_orders(repo, state):
		var days := state.force.regiments[code].house_service.pay_days
		var in_field := 0 if days == null else days.crown_field + days.house_field
		out[code] = ArmySystem.living_count(repo, state, code) * in_field
	return out


static func __worn(repo: DataRepository, men_days: Dictionary[String, int]) -> int:
	var sum := 0
	for code: String in men_days:
		sum += men_days[code]
	@warning_ignore("integer_division")  # whole units, the products first
	return sum * int(repo.bal("army_gear_permille")) / (Calendar.DAYS_PER_TICK * 1000)


## The supply units that the regiments under the king's orders eat in a month (ArmyStores.supply_use).
static func _food_a_month(repo: DataRepository, state: GameState) -> int:
	var units := 0
	for code: String in ArmyTraining.under_orders(repo, state):
		units += ArmyStores.supply_use(repo, Units.row(repo, code, state), state)
	return units


## Takes up to `wanted` units of gear out of the _STORES, in their order, leaving in them as many months of the army's
## food as the balance value `kept` says: the units still wanted.
static func __from_stores(repo: DataRepository, state: GameState, besieged: Array[String], kept: String, wanted: int,
		out: Array[Change.OfMetric]) -> int:
	if wanted <= 0:
		return 0
	var spare := __spare_stores(repo, state, besieged, int(repo.bal(kept)))
	for metric: String in _STORES:
		var given := mini(wanted, spare[metric])
		if given > 0:
			__move(state, out, metric, -given, Msg.make("world.month.gear_stores"))
			wanted -= given
	return wanted


## What each of the _STORES can give, in their order: what its metric holds less what lies in the `besieged` towns,
## and of the two together only what is over `months` months of the army's food (_food_a_month). The food stays in
## the king's own before the crown's.
static func __spare_stores(repo: DataRepository, state: GameState, besieged: Array[String],
		months: int) -> Dictionary[String, int]:
	var out: Dictionary[String, int] = {}
	var sum := 0
	for pool: String in TownStores.METRIC:
		var shut := 0
		for town: String in besieged:
			shut += TownStores.stock_of(state, town).held(pool)
		var metric: String = TownStores.METRIC[pool]
		out[metric] = maxi(int(state.realm.figure(metric)) - TownStores.gold_of_units(repo, shut), 0)
		sum += out[metric]
	var over := maxi(sum - TownStores.gold_of_units(repo, _food_a_month(repo, state) * months), 0)
	for metric: String in _STORES:
		out[metric] = mini(out[metric], over)
		over -= out[metric]
	return out


## Buys what the regiments still lack (`lacking`, regiment -> units) as far as the treasury holds over the pay the
## month's end will ask (ArmyPay._due_at_close) and what is set aside: the units bought, and the gold they cost.
static func __buy(repo: DataRepository, state: GameState, besieged: Array[String], lacking: Dictionary) -> Vector2i:
	var spare := Purses.available_gold(state) - ArmyPay._due_at_close(repo, state)
	var bought := Vector2i.ZERO
	for lots: Dictionary[String, int] in __lots(repo, state, besieged, lacking):
		for province: String in lots:
			var units := mini(lots[province], CrownTrade.affords(repo, state, _POOL, province, spare - bought.y))
			if units > 0:
				bought += Vector2i(units, CrownTrade.cost(repo, state, _POOL, province, units))
				CrownTrade.take(repo, state, _POOL, province, units, _CAUSE)
	return bought


## What to ask of the markets, in the order it is paid for, each a province -> units: first what each regiment's
## own province has for sale of what it lacks; then what is still lacking of what the others have, the cheapest
## first, equal prices by code.
static func __lots(repo: DataRepository, state: GameState, besieged: Array[String],
		lacking: Dictionary) -> Array[Dictionary]:
	var for_sale: Dictionary[String, int] = {}
	for province in ProvinceMarkets.codes(state):
		if CrownTrade.has_market(repo, state, province) and MarketTrade.is_free(repo, state, besieged, province):
			for_sale[province] = CrownTrade.for_sale(repo, state, _POOL, province)
	var at_home: Dictionary[String, int] = {}
	var elsewhere: Dictionary[String, int] = {}
	var still := 0
	var at := Units.provinces_now(repo, state)
	var regiments: Array = lacking.keys()
	regiments.sort()
	for code: String in regiments:
		var own: String = at.get(code, "")
		var there := mini(lacking[code], for_sale.get(own, 0) - at_home.get(own, 0))
		if there > 0:
			at_home[own] = at_home.get(own, 0) + there
		still += lacking[code] - there
	var cheapest: Array = for_sale.keys()
	cheapest.sort_custom(func(a: String, b: String) -> bool:
		var dearer := ProvinceMarkets.posted_price(state, b, _POOL) - ProvinceMarkets.posted_price(state, a, _POOL)
		return dearer > 0 or (dearer == 0 and a < b))
	for province: String in cheapest:
		var more := mini(still, for_sale[province] - at_home.get(province, 0))
		if more > 0:
			elsewhere[province] = more
			still -= more
	return [at_home, elsewhere]


## Each regiment with a part of what is missing (`short`, regiment -> units) loses army_gear_short_training. Null
## where none of them had a point to lose.
static func __go_short(repo: DataRepository, state: GameState, short: Dictionary, missing: int) -> Change.OfMetric:
	var codes: Array[String] = []
	for code: String in short:
		if short[code] > 0:
			codes.append(code)
	return ArmyTraining._slacken(repo, state, codes, int(repo.bal("army_gear_short_training")),
		Msg.make(__SHORT, {"goods_as_strategic_carts": missing}))


## Moves `metric` and tells it in `out`, one line a metric and reason.
static func __move(state: GameState, out: Array[Change.OfMetric], metric: String, delta: int, reason: Variant) -> void:
	Purses.move(state, metric, float(delta), reason)
	for line in out:
		if line.metric == metric and line.reason == reason:
			line.delta += delta
			return
	out.append(Change.OfMetric.new(metric, delta, reason, true))
