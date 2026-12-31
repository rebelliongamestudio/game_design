extends RefCounted
## A reign played with no order given, and what the markets of its provinces did in each month. Used by
## tools/balance/market_run.gd, which prints it, and tests/simulation/test_market_steadies.gd, which holds the
## markets to it.
##
## The reign is the game's own: the opening month at once, then day by day (but see short_months), each matter of
## the council answered by its first choice and each decision of a battle by the commander
## (tools/balance/chapter0_policies.gd). A month's number is how many months have been settled.
##
## A war may be put on the reign's markets (`war` men, months WAR_FROM to WAR_TO): their gear is made good by the
## game's own rule (ArmyGear.settle_month) on a copy of the state that holds such a host abroad, with gold enough and
## the reign's own stores; what it took from those stores there leaves the reign's, and what left each market leaves
## the reign's (CrownTrade.take). The host is not in the reign: nobody feeds it, pays it or fights it, and what is
## bought for it costs the crown nothing.
##
## What a month made and was short of is not saved. It is read by settling the markets' month on a copy of the
## state as it stood when the month's end began, and the realm's goods after that copy's month must be as many as
## after the reign's (trade only moves them), or the run stops.

const Policies := preload("res://tools/balance/chapter0_policies.gd")
const Months := preload("res://tools/balance/market_months.gd")
const ANSWERS := "first"
## A province's price has turned round when it went one way by more than this, per mille of the base price, and
## then the other way by more than this.
const TURN := 20
const WAR_FROM := 13
const WAR_TO := 18
## The carts of civil goods whose sale and purchase each month is priced at (Month.sale, Month.purchase).
const TRADE_CARTS := 250


## One pool of goods over the realm at a month's end.
class Pool extends RefCounted:
	var cover := 0        ## what all the markets hold against the month's need of all, per mille of a month
	var cover_low := 0    ## of the province where it lasts the shortest
	var cover_high := 0
	var price_low := 0    ## per mille of the base price
	var price_high := 0
	var price := 0        ## the realm's, the provinces' weighed by their needs
	var need := 0         ## units
	var made := 0
	var short := 0


class Month extends RefCounted:
	var number := 0
	var hands_low := 0    ## of the province with the fewest hands at strategic goods, per mille of those at rest
	var hands_high := 0
	var sale := 0       ## the gold TRADE_CARTS carts of civil goods bring today, sold on all the realm's markets
	var purchase := 0   ## the gold as many cost there, whether or not so many are for sale
	var for_sale := 0   ## the carts of civil goods those markets have for sale
	var pools: Dictionary[String, Pool] = {}   ## GoodWorth.POOLS


## What a month's gear of the war came to.
class Gear extends RefCounted:
	var stored := 0   ## the units taken from the crown's stores and the king's own
	var bought := 0   ## the units bought
	var gold := 0     ## what they cost
	var held := 0     ## what both stores held before
	var short := 0    ## the units neither bought nor taken from them
	var food := 0     ## the gold of goods that the army eats in the month


## The way one province's price of one pool has gone.
class Course extends RefCounted:
	var far := 0     ## where the leg under way has got to
	var way := 0     ## 1 up, -1 down, 0 before the first leg
	var turns := 0

	func _init(start: int) -> void:
		begin(start)

	## Goes on from `price` with no leg under way, as of a market opened anew; the turns made stand.
	func begin(price: int) -> void:
		far = price
		way = 0

	func copy() -> Course:
		var out := Course.new(far)
		out.way = way
		out.turns = turns
		return out

	func follow(price: int) -> void:
		var step := signi(price - far)
		if way != 0 and step == way:
			far = price
		elif absi(price - far) > TURN:
			if way != 0:
				turns += 1
			way = step
			far = price


var repo: DataRepository
var war := 0   ## the men of the war put on the markets, 0 for none
## Play each month after the war's last by its last day and its end alone, about ten times quicker: the days passed
## over pay no man, feed none and march no host. The war's months, and those of a peace held beside it, are played day
## by day: what the army eats out of the stores is no longer there for its gear.
var short_months := false
var months: Array[Month] = []
## Month number -> what the war's gear came to in it.
var gears: Dictionary[int, Gear] = {}
## Pool -> province code -> its Course.
var courses: Dictionary[String, Dictionary] = {}
## Month number -> the milliseconds the markets' month took, each time it was timed.
var times: Dictionary[int, PackedFloat64Array] = {}
var __player: Policies
var __timings := 0


func _init(data: DataRepository) -> void:
	repo = data


## Plays `length` months of the reign of `seed_value`; without `lean` the lean year is over before the opening
## month. With `timings` the markets' month of each month is timed so many times. "" or why the run stopped.
func play(seed_value: int, length: int, lean := true, timings := 0) -> String:
	__player = Policies.new(repo)
	__player.start(seed_value)
	__timings = timings
	months.clear()
	gears.clear()
	times.clear()
	if not lean:
		__player.run(&"fixture", [__end_the_lean_year])
	for pool: String in GoodWorth.POOLS:
		courses[pool] = {}
	var before := __player.state().copy()
	if __player.play_month() == null:
		return "the opening month did not close"
	var error := __note(before)
	return go_on(length) if error == "" else error


## Plays on until `length` months are told. "" or why the run stopped.
func go_on(length: int) -> String:
	var error := ""
	while error == "" and months.size() < length:
		var number := __player.state().tick + 1
		if war > 0 and number >= WAR_FROM and number <= WAR_TO:
			error = __player.run(&"fixture", [__wear_out_gear])
		if short_months and number > WAR_TO:
			__player.run(&"fixture", [__to_the_last_day])
		if error == "":
			error = __play_month()
	return error


## Takes over `other`'s reign as it stands, on a kernel of its own, to be played on apart from it.
func take_over(other: Months) -> void:
	__player = Policies.new(repo)
	__player.start(0)
	__player.run(&"adopt_state", [other.__player.state().copy()])
	months = other.months.duplicate()
	gears = other.gears.duplicate()
	for pool: String in other.courses:
		courses[pool] = {}
		for code: String in other.courses[pool]:
			courses[pool][code] = (other.courses[pool][code] as Course).copy()


static func __to_the_last_day(state: GameState) -> void:
	state.day = Calendar.DAYS_PER_TICK


## The month's wear of a host of `war` men abroad, taken off the reign's markets. "" or why it could not be.
func __wear_out_gear(state: GameState) -> String:
	var trial := state.copy()
	var error := __raise_host(trial)
	if error != "":
		return error
	trial.realm.treasury = 1.0e9
	var gear := Gear.new()
	gear.food = TownStores.gold_of_units(repo, ArmyGear.food_a_month(repo, trial))
	var worn := ArmyGear.wanted(repo, trial)
	for line in ArmyGear.settle_month(repo, trial, TownPasses.besieged_towns(repo, trial)):
		if Msg.key_of(line.reason) == "world.month.gear_bought":
			gear.bought = int(line.reason["params"]["goods_as_strategic_carts"])
			gear.gold = -int(line.delta)
	for metric: String in ArmyGear.STORES:
		var taken := int(state.realm.figure(metric)) - int(trial.realm.figure(metric))
		gear.held += int(state.realm.figure(metric))
		gear.stored += taken
		if taken > 0:
			Purses.move(state, metric, float(-taken), Msg.make("world.month.gear_stores"))
	TownStores.reconcile(repo, state, TownPasses.besieged_towns(repo, state))
	gear.short = worn - gear.stored - gear.bought
	gears[state.tick + 1] = gear
	for province: String in trial.market.provinces:
		var gone: int = state.market.provinces[province].shelf(ArmyGear.POOL).stock \
			- trial.market.provinces[province].shelf(ArmyGear.POOL).stock
		if gone > 0:
			CrownTrade.take(repo, state, ArmyGear.POOL, province, gone, ArmyGear.CAUSE)
	return ""


## In `state`, `war` men under one regiment of the crown's, abroad the whole month, and no other regiment a day of
## it. "" or why they could not be raised.
func __raise_host(state: GameState) -> String:
	for code: String in state.force.regiments:
		if (state.force.regiments[code] as Regiment).house_service.pay_days != null:
			Regiment.edit_of(state, code).house_service.pay_days = null
	var host := ""
	for code: String in ArmyTraining.under_orders(repo, state):
		if HouseMen.house_of(repo, state, code) == MapManors.crown(state):
			host = code
			break
	var home := MapManors.home_province(repo, state)
	var more := war - ArmySystem.living_count(repo, state, host)
	state.force.unit_to_write(host).set_men("infantry", war * 2)
	state.land.set_people(home, "rural_population", war * 100)
	var recruits: Array[MilitaryCohort] = [MilitaryCohort.of("war_host", host, home, "rural_population", "commoner", more)]
	var cap: Variant = repo.balance["army_living_cap_men"]
	repo.balance["army_living_cap_men"] = float(war) * 2.0   # the copy's host alone is over the game's cap
	var raised := MilitaryRoster.mobilize(repo, state, "raise:war_host", recruits, "The measure's war")
	repo.balance["army_living_cap_men"] = cap
	if not raised.is_ok():
		return "no host of %d men: %s" % [war, raised.error]
	var cell := int(state.land.manors_of(__abroad(state))[0])
	var at := MapCoords.pack_to_metres(repo, MapCoords.cell_center(repo, repo.cells[cell]))
	var entry := Regiment.edit_of(state, host)
	entry.x_m = at.x
	entry.y_m = at.y
	entry.house_service.pay_days = Regiment.PayDays.new()
	entry.house_service.pay_days.crown_field = Calendar.DAYS_PER_TICK
	return ""


## The first province of the neighbour's by code that has land.
func __abroad(state: GameState) -> String:
	var codes: Array = repo.provinces.keys()
	codes.sort()
	for code: String in codes:
		if state.land.realm_of(code) == repo.resolve_realm("neighbor_realm") and not state.land.manors_of(code).is_empty():
			return code
	return ""


## The most turns of one province's price of `pool`, and all provinces' together: {most, where, all}.
func turns(pool: String) -> Dictionary:
	var out := {"most": 0, "where": "", "all": 0}
	for code: String in courses[pool]:
		var course: Course = courses[pool][code]
		out["all"] += course.turns
		if course.turns > int(out["most"]):
			out["most"] = course.turns
			out["where"] = code
	return out


static func __end_the_lean_year(state: GameState) -> void:
	for id: String in state.country.hazards.keys():
		if state.country.hazards[id].kind == "Dearth":
			Hazards.end_now(state, id)


## The days to the next month's end, and that month noted.
func __play_month() -> String:
	var month := __player.state().tick
	var before: GameState = null
	while __player.state().tick == month or __player.state().day_resolution != null:
		if __player.state().day_resolution == null:   # an answer given in mid-day would run out the day
			__player.answer_council(ANSWERS)
		# the last day goes in parts, so that the state can be copied as the month's end begins
		var last_day := __player.state().day >= Calendar.DAYS_PER_TICK
		var reply: DayReply = __player.run(&"advance_day", [1 if last_day else 0])
		if reply.status == Progress.RUNNING:
			if before == null and __player.state().day_resolution.phase == "MONTH_END_IF_NEEDED":
				before = __player.state().copy()
		elif reply.status == Progress.BLOCKED:
			var answered: DecisionReply = __player.run(&"resolve_battle_decision", [String(reply.decision["token"]),
				DevOrders.unattended_choice(repo, __player.state(), reply.decision)])
			if answered.status != DecisionReply.ACCEPTED:
				return "month %d: a decision of a battle was not taken" % (month + 1)
		elif reply.status != Progress.COMPLETE:
			return "month %d stopped: %s" % [month + 1, reply.error]
	return __note(before)


## The month that has just been settled, from the reign's markets and from `before`, the state as its month's end
## began, which this settles.
func __note(before: GameState) -> String:
	var state := __player.state()
	var month := Month.new()
	month.number = state.tick
	if __timings > 0:
		times[month.number] = __time(before)
	var stood: Array[String] = []   # a market that was not there is opened anew, at the base price
	stood.assign(before.market.provinces.keys())
	# no road cut: what a province makes and lacks hangs on none
	var settled := ProvinceMarkets.settle_month(repo, before, [] as Array[String])
	for pool: String in GoodWorth.POOLS:
		var here := Pool.new()
		var stock := 0
		var on_the_copy := 0
		var covers: Array[int] = []
		var prices: Array[int] = []
		var weighed := 0
		for code: String in settled:
			on_the_copy += before.market.provinces[code].shelf(pool).stock
			here.need += settled[code].need[pool]
			here.made += settled[code].made[pool]
			here.short += settled[code].short[pool]
			weighed += state.market.provinces[code].shelf(pool).price * settled[code].need[pool]
		for code: String in __player.kernel.market.provinces():
			var shelf := state.market.provinces[code].shelf(pool)
			var price := shelf.price
			covers.append(__player.kernel.market.cover(code, pool))
			prices.append(price)
			stock += shelf.stock
			var course: Course = courses[pool].get_or_add(code, Course.new(ProvinceMarket.BASE_PRICE))
			if not code in stood:
				course.begin(ProvinceMarket.BASE_PRICE)
			course.follow(price)
		if stock != on_the_copy:
			return "month %d: the copy's %s goods are %d, the reign's %d" % [month.number, pool, on_the_copy, stock]
		here.cover = MarketPrice.cover(repo, stock, here.need)
		here.cover_low = covers.min()
		here.cover_high = covers.max()
		here.price_low = prices.min()
		here.price_high = prices.max()
		@warning_ignore("integer_division")  # a whole per mille
		here.price = weighed / maxi(here.need, 1)
		month.pools[pool] = here
	var hands: Array[int] = []
	for code: String in __player.kernel.market.provinces():
		hands.append(state.market.provinces[code].hands)
	month.hands_low = hands.min()
	month.hands_high = hands.max()
	var cart := GoodsFigure.units_a_cart("civil", repo)
	month.sale = CrownTrade.brings(repo, state, "civil", CrownTrade.REALM, TRADE_CARTS * cart)
	month.purchase = CrownTrade.cost(repo, state, "civil", CrownTrade.REALM, TRADE_CARTS * cart)
	@warning_ignore("integer_division")  # whole carts
	month.for_sale = CrownTrade.for_sale(repo, state, "civil", CrownTrade.REALM) / cart
	months.append(month)
	return ""


## The markets' month settled on a copy of `before`, timed: once the rents are read, as they are by the time a
## reign's month comes to its markets, and with every road open, the most there is to walk.
func __time(before: GameState) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	for i in __timings:
		var work := before.copy()
		RealmEconomy.realm(repo, work)
		var t0 := Time.get_ticks_usec()
		ProvinceMarkets.settle_month(repo, work, [] as Array[String])
		out.append((Time.get_ticks_usec() - t0) / 1000.0)
	return out
