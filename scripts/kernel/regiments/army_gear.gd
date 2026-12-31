class_name ArmyGear
extends RefCounted
## What a month in the field wears out of the army's gear, and how it is made good (docs/design/GAME_RULES.md,
## "Worn gear"). A man of a regiment under the king's orders wears out army_gear_permille thousandths of a unit of
## strategic goods in a month in the field (Regiment.PayDays). It is made good from the crown's stores, then the
## king's own, then bought on the provinces' markets with what the treasury holds over the month's pay: what a
## regiment's own province has for sale first, then what the others have, the cheapest first. A province that is
## besieged or taken by arms sells nothing. What is not made good costs the regiments training. Whole numbers; no RNG.

const POOL := "strategic"
## The cause under which a market keeps what the army took off it (MarketCauses.CODES).
const CAUSE := "army"
## The metrics of the crown's stores of strategic goods and of the king's own, in the order they give.
const STORES: Array[String] = ["strategic", "lord_strategic"]


## The units of strategic goods that the days in the field since the month's pay have worn out, rounded down once
## over the whole army.
static func wanted(repo: DataRepository, state: GameState) -> int:
	return __worn(repo, __men_days(repo, state))


## Makes the month's wear good and returns what moved, for the month's report: out of the stores, bought, and what
## went short. `besieged`: the towns under siege, which the caller hands in.
static func settle_month(repo: DataRepository, state: GameState, besieged: Array[String]) -> Array[Change.OfMetric]:
	var out: Array[Change.OfMetric] = []
	var men_days := __men_days(repo, state)
	var left := __worn(repo, men_days)
	for metric: String in STORES:
		var given := mini(left, maxi(int(state.realm.figure(metric)), 0))
		if given > 0:
			__move(state, out, metric, -given, Msg.make("world.month.gear_stores"))
			left -= given
	if left > 0:
		var bought := __buy(repo, state, besieged, TownStores.apportion(left, men_days))
		if bought.x > 0:
			__move(state, out, "treasury", -bought.y,
				Msg.make("world.month.gear_bought", {"goods_as_strategic_carts": bought.x}))
			left -= bought.x
	if left > 0:
		out.append(__go_short(repo, state, TownStores.apportion(left, men_days), left))
	return out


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


## Buys what the regiments still lack (`lacking`, regiment -> units) as far as the treasury holds over the month's
## pay (ArmyPay.month_bill) and what is set aside: the units bought, and the gold they cost.
static func __buy(repo: DataRepository, state: GameState, besieged: Array[String], lacking: Dictionary) -> Vector2i:
	var lots := __lots(repo, state, besieged, lacking)
	var spare := Purses.available_gold(state) - ArmyPay.month_bill(repo, state)
	var bought := Vector2i.ZERO
	for province: String in lots:
		var units := mini(lots[province], CrownTrade.affords(repo, state, POOL, province, spare - bought.y))
		if units > 0:
			bought += Vector2i(units, CrownTrade.cost(repo, state, POOL, province, units))
			CrownTrade.take(repo, state, POOL, province, units, CAUSE)
	return bought


## Province -> the units to ask of its market, in the order they are paid for: first what each regiment's own
## province has for sale of what it lacks, then what is still lacking of what the others have, the cheapest first,
## equal prices by code.
static func __lots(repo: DataRepository, state: GameState, besieged: Array[String],
		lacking: Dictionary) -> Dictionary[String, int]:
	var for_sale: Dictionary[String, int] = {}
	for province: String in state.market.provinces:
		if CrownTrade.has_market(repo, state, province) and MarketTrade.is_free(repo, state, besieged, province):
			for_sale[province] = CrownTrade.for_sale(repo, state, POOL, province)
	var lots: Dictionary[String, int] = {}
	var still := 0
	var at := Units.provinces_now(repo, state)
	var regiments: Array = lacking.keys()
	regiments.sort()
	for code: String in regiments:
		var own: String = at.get(code, "")
		var there := mini(lacking[code], for_sale.get(own, 0) - lots.get(own, 0))
		if there > 0:
			lots[own] = lots.get(own, 0) + there
		still += lacking[code] - there
	var cheapest: Array = for_sale.keys()
	cheapest.sort_custom(func(a: String, b: String) -> bool:
		var dearer := ProvinceMarkets.posted_price(state, b, POOL) - ProvinceMarkets.posted_price(state, a, POOL)
		return dearer > 0 or (dearer == 0 and a < b))
	for province: String in cheapest:
		var more := mini(still, for_sale[province] - lots.get(province, 0))
		if more > 0:
			lots[province] = lots.get(province, 0) + more
			still -= more
	return lots


## Each regiment with a part of what is missing (`short`, regiment -> units) loses army_gear_short_training.
static func __go_short(repo: DataRepository, state: GameState, short: Dictionary, missing: int) -> Change.OfMetric:
	var codes: Array[String] = []
	for code: String in short:
		if short[code] > 0:
			codes.append(code)
	return ArmyTraining.slacken(repo, state, codes, int(repo.bal("army_gear_short_training")),
		Msg.make("world.month.gear_short", {"goods_as_strategic_carts": missing}))


static func __move(state: GameState, out: Array[Change.OfMetric], metric: String, delta: int, reason: Variant) -> void:
	Purses.move(state, metric, float(delta), reason)
	out.append(Change.OfMetric.new(metric, delta, reason, true))
