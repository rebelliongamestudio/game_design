extends SceneTree
## The markets of the provinces measured over a reign with no order given (tools/balance/market_months.gd):
##   Godot --headless --path . -s tools/balance/market_run.gd [-- --months 48 --seed 44 --no-lean --time]
## `--no-lean` ends the lean year before the opening month. Prints one CSV line a month, for each pool: the realm's
## cover (what all the markets hold against all the need, per mille of a month), the lowest and the highest
## province's cover, the lowest and the highest price (per mille of the base price), the units the month needed,
## made and was short of. Then, for each pool, how often a province's price turned round (went one way by more
## than 20, then the other by more than 20): all provinces together, and the province that did it most.
## `--time` prints after that what the markets' month alone takes, in milliseconds, for each of the twelve months
## of a year of the reign (the opening month is the first): mean and worst of every time it was taken.
## A tool: it reads the clock, the kernel never does.

const Months := preload("res://tools/balance/market_months.gd")
const TIMINGS := 7


func _init() -> void:
	var length := 48
	var seed_value := 44
	var args := OS.get_cmdline_user_args()
	for i in range(args.size() - 1):
		if args[i] == "--months":
			length = int(args[i + 1])
		if args[i] == "--seed":
			seed_value = int(args[i + 1])
	var repo := DataRepository.load_all("res://data")
	if repo == null:
		push_error("market_run: %s" % DataRepository.last_error)
		quit(1)
		return
	var reign := Months.new(repo)
	var error := reign.play(seed_value, length, not "--no-lean" in args, TIMINGS if "--time" in args else 0)
	__print_months(reign)
	for pool: String in GoodWorth.POOLS:
		var turned := reign.turns(pool)
		print("turns,%s,all %d,most %d,%s" % [pool, turned["all"], turned["most"], turned["where"]])
	if "--time" in args:
		__print_times(reign)
	if error != "":
		push_error("market_run: %s" % error)
	quit(1 if error != "" else 0)


func __print_months(reign: Months) -> void:
	var heads := PackedStringArray(["month"])
	for pool: String in GoodWorth.POOLS:
		for column: String in ["cover", "cover_low", "cover_high", "price_low", "price_high", "need", "made", "short"]:
			heads.append("%s_%s" % [pool, column])
	print(",".join(heads))
	for month in reign.months:
		var row := PackedStringArray([str(month.number)])
		for pool: String in GoodWorth.POOLS:
			var here := month.pools[pool]
			for figure: int in [here.cover, here.cover_low, here.cover_high, here.price_low, here.price_high,
					here.need, here.made, here.short]:
				row.append(str(figure))
		print(",".join(row))


func __print_times(reign: Months) -> void:
	print("month_of_year,mean_ms,worst_ms,times")
	var every := PackedFloat64Array()
	var of_year: Dictionary[int, PackedFloat64Array] = {}
	for number: int in reign.times:
		var month := (number - 1) % Calendar.TICKS_PER_YEAR + 1
		var taken: PackedFloat64Array = of_year.get(month, PackedFloat64Array())
		taken.append_array(reign.times[number])
		of_year[month] = taken
		every.append_array(reign.times[number])
	for month in range(1, Calendar.TICKS_PER_YEAR + 1):
		if of_year.has(month):
			__print_time(str(month), of_year[month])
	__print_time("all", every)


func __print_time(label: String, taken: PackedFloat64Array) -> void:
	var sum := 0.0
	var worst := 0.0
	for ms in taken:
		sum += ms
		worst = maxf(worst, ms)
	print("%s,%.2f,%.2f,%d" % [label, sum / maxi(taken.size(), 1), worst, taken.size()])
