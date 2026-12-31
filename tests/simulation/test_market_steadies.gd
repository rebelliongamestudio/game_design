extends GutTest
## Explicit opt-in: every province's market steadies itself over the years (docs/design/ECONOMY_SYSTEM.md §13),
## held to reigns with no order given (tools/balance/market_months.gd). Four reigns are played day by day to month
## LENGTH, with the lean year and without it. Two of them (LONG) are also played on from the month before a war,
## once in peace and once with a great war's gear bought off their markets for half a year; the months after that half
## year are each month's last day and its end alone, for the time, in the peace as in the war. Each reign is played
## once for the file. tools/balance/market_run.gd prints whole reigns for any seed.

const SuiteData := preload("res://tests/suite_data.gd")
const Months := preload("res://tools/balance/market_months.gd")

const SEEDS := [44, 45]
const LENGTH := 24
## Without the lean year, from month STEADY_FROM on the realm's civil goods last between these (per mille of a
## month), no province's under the least, and nobody is short.
const STEADY_FROM := 6
const COVER_LEAST := 2500
const COVER_MOST := 4000
const PROVINCE_LEAST := 1500
## With it: the realm's cover at the end is over this and over what it was at month LEAN_OVER, the lean year's
## last.
const COVER_AGAIN := 2000
const LEAN_OVER := 8
## With it or without, no province's price of either pool turns round more often than this in those months.
const TURNS_MOST := 4
## The reigns played on, each [seed, with the lean year].
const LONG: Array[Array] = [[44, true], [45, false]]
## In peace to month FAR, no province's market holds more of either pool than this.
const FAR := 48
const COVER_CEILING := 9000
## A war of WAR men (market_months.gd says how it is put on the markets): at month WAR_AT the realm's strategic price
## is at least WAR_DEARER per mille of what it is in peace, and at month WAR_OVER within WAR_GONE per mille of it.
const WAR := 20000
const WAR_AT := 18
const WAR_OVER := 36
const WAR_DEARER := 1150
const WAR_GONE := 50

var __reigns: Dictionary = {}
var __before_war: Dictionary = {}   ## the same reigns as they stood the month before the war's first
var __played_on: Dictionary = {}    ## those taken on from there, in peace or at war


## The reign of `seed_value` to month LENGTH, played the first time a test asks for it, so its time falls in a test
## and GUT's report counts it (tools/suite_times.py).
func __reign(seed_value: int, lean: bool) -> Months:
	var key := "%d %s" % [seed_value, lean]
	if not __reigns.has(key):
		var reign := Months.new(SuiteData.loaded())
		assert_eq(reign.play(seed_value, Months.WAR_FROM - 1, lean), "", "the reign of seed %d plays" % seed_value)
		var taken := Months.new(SuiteData.loaded())
		taken.take_over(reign)
		__before_war[key] = taken
		assert_eq(reign.go_on(LENGTH), "", "the reign of seed %d plays" % seed_value)
		assert_eq(reign.months.size(), LENGTH, "and to its end")
		__reigns[key] = reign
	return __reigns[key]


## The same reign taken on from the month before the war's first, told to month `months`: in peace (`war` 0), or
## with `war` men in the war's months.
func __on(seed_value: int, lean: bool, war: int, months: int) -> Months:
	__reign(seed_value, lean)
	var key := "%d %s" % [seed_value, lean]
	var apart := "%s %d" % [key, war]
	if not __played_on.has(apart):
		var reign := Months.new(SuiteData.loaded())
		reign.take_over(__before_war[key])
		reign.war = war
		reign.short_months = true
		__played_on[apart] = reign
	var told: Months = __played_on[apart]
	assert_eq(told.go_on(months), "", "the reign of seed %d plays on" % seed_value)
	assert_gte(told.months.size(), months, "and to month %d" % months)
	return told


## The realm's strategic price at month `month`.
func __arms(reign: Months, month: int) -> int:
	return reign.months[month - 1].pools["strategic"].price


func test_a_price_turns_round_only_by_more_than_twenty_each_way() -> void:
	var course := Months.Course.new(1000)
	for price: int in [1100, 1080, 1120, 1099, 1100, 1020, 1040, 1041]:
		course.follow(price)
	# up to 1100; back by 20, which is no turn; up to 1120; down by 21, a turn, and on to 1020; up by 20 and then 21, another
	assert_eq(course.turns, 2)
	course.begin(1000)   # a market opened anew: the way down from here is a first leg, not a turn
	course.follow(900)
	assert_eq(course.turns, 2)


func test_without_the_lean_year_the_markets_stay_in_store() -> void:
	for seed_value: int in SEEDS:
		var reign := __reign(seed_value, false)
		for month in reign.months:
			if month.number < STEADY_FROM:
				continue
			var civil := month.pools["civil"]
			var told := "seed %d, month %d" % [seed_value, month.number]
			assert_between(civil.cover, COVER_LEAST, COVER_MOST, told + ": the realm's cover")
			assert_gte(civil.cover_low, PROVINCE_LEAST, told + ": the province with the least")
			assert_eq(civil.short, 0, told + ": short")


func test_after_the_lean_year_the_markets_fill_again() -> void:
	for seed_value: int in SEEDS:
		var reign := __reign(seed_value, true)
		assert_lt(reign.months[0].pools["civil"].made, __reign(seed_value, false).months[0].pools["civil"].made,
			"seed %d: the year is lean, and without it is not" % seed_value)
		var at_end := reign.months[LENGTH - 1].pools["civil"].cover
		assert_gt(at_end, COVER_AGAIN, "seed %d" % seed_value)
		assert_gt(at_end, reign.months[LEAN_OVER - 1].pools["civil"].cover, "seed %d" % seed_value)


func test_no_price_goes_to_and_fro() -> void:
	for seed_value: int in SEEDS:
		for lean: bool in [false, true]:
			for pool: String in GoodWorth.POOLS:
				var turned := __reign(seed_value, lean).turns(pool)
				assert_lte(int(turned["most"]), TURNS_MOST,
					"seed %d, lean year %s, %s: %s" % [seed_value, lean, pool, turned["where"]])


func test_a_war_makes_arms_dear_and_the_price_comes_back() -> void:
	for one: Array in LONG:
		var war := __on(one[0], one[1], WAR, WAR_OVER)
		var peace := __on(one[0], one[1], 0, WAR_OVER)
		var told := "seed %d, lean year %s" % [one[0], one[1]]
		assert_gte(__arms(war, WAR_AT) * 1000, __arms(peace, WAR_AT) * WAR_DEARER, told + ": dearer at war")
		assert_between(__arms(war, WAR_OVER) * 1000, __arms(peace, WAR_OVER) * (1000 - WAR_GONE),
			__arms(peace, WAR_OVER) * (1000 + WAR_GONE), told + ": and back")


func test_no_market_fills_without_end() -> void:
	for one: Array in LONG:
		for month in __on(one[0], one[1], 0, FAR).months:
			for pool: String in GoodWorth.POOLS:
				assert_lte(month.pools[pool].cover_high, COVER_CEILING,
					"seed %d, lean year %s, month %d, %s" % [one[0], one[1], month.number, pool])
