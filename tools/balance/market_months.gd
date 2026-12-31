extends RefCounted
## A reign played with no order given, and what the markets of its provinces did in each month. Used by
## tools/balance/market_run.gd, which prints it, and tests/simulation/test_market_steadies.gd, which holds the
## markets to it.
##
## The reign is the game's own: the opening month at once, then day by day, each matter of the council answered
## by its first choice and each decision of a battle by the commander (tools/balance/chapter0_policies.gd). A
## month's number is how many months have been settled.
##
## What a month made and was short of is not saved. It is read by settling the markets' month on a copy of the
## state as it stood when the month's end began, and the realm's goods after that copy's month must be as many as
## after the reign's (trade only moves them), or the run stops.

const Policies := preload("res://tools/balance/chapter0_policies.gd")
const ANSWERS := "first"
## A province's price has turned round when it went one way by more than this, per mille of the base price, and
## then the other way by more than this.
const TURN := 20


## One pool of goods over the realm at a month's end.
class Pool extends RefCounted:
	var cover := 0        ## what all the markets hold against the month's need of all, per mille of a month
	var cover_low := 0    ## of the province where it lasts the shortest
	var cover_high := 0
	var price_low := 0    ## per mille of the base price
	var price_high := 0
	var need := 0         ## units
	var made := 0
	var short := 0


class Month extends RefCounted:
	var number := 0
	var pools: Dictionary[String, Pool] = {}   ## GoodWorth.POOLS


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
var months: Array[Month] = []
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
	if not lean:
		__player.run(&"fixture", [__end_the_lean_year])
	for pool: String in GoodWorth.POOLS:
		courses[pool] = {}
	var before := __player.state().copy()
	if __player.play_month() == null:
		return "the opening month did not close"
	var error := __note(before)
	while error == "" and months.size() < length:
		error = __play_month()
	return error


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
		for code: String in settled:
			on_the_copy += before.market.provinces[code].shelf(pool).stock
			here.need += settled[code].need[pool]
			here.made += settled[code].made[pool]
			here.short += settled[code].short[pool]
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
		month.pools[pool] = here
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
