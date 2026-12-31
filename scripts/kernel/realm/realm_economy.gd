class_name RealmEconomy
extends RefCounted
## The realm's economy from its manors: every manor's month kept COLUMNAR — five
## PackedInt32Array, people / tax / strategic / civil / units, one entry per manor,
## province-major (provinces by code, manors by cell id), so a province is a contiguous
## slice — with a KEY per province standing in for a dirty flag: the key strings together
## everything a line depends on (the tick, the tax and tariff in force in the province,
## the province's two ledger figures, and its manors' owner, buildings, focus and idle
## buildings), so a province is recomputed exactly when one of those moved and never
## otherwise, and nothing can forget to mark it. The realm's answer is cached on a
## signature of the same state, so a day step and a top-bar refresh are one string
## compare.
##
## The month's work is spread over its days: step_day recomputes the
## provinces of the day's bucket whose key went stale, so the month's end
## has almost nothing left (the bucket count is the calendar's, in the
## save by construction). The buckets are BALANCED BY MANOR COUNT, not
## `province index mod 30` (which gives a 196-manor bucket
## against a 117 mean and an 18 ms day step): layout() walks the
## provinces heaviest first and drops each into the lightest bucket so
## far. Deterministic — pack data, a fixed sort, ties to the lower index
## and the lower bucket; no RNG, nothing stored, so a save is unaffected.

## Everything below is cached per state (StateCache, bucket &"realm_economy"):
## one Cache, rebuilt when the repository or the set of annexations changes.
class Cache extends RefCounted:
	var repo_id := 0
	## The annexations the layout was built under: a manor
	## that moved province moves its slice, so a new set rebuilds the index.
	var annex_sig := 0
	var cells := PackedInt32Array()      # i -> cell id
	var index: Dictionary = {}            # cell id -> i
	var province_codes := PackedStringArray()      # province index -> code
	var province_range: Dictionary = {}            # code -> [start, end)
	var bucket_of := PackedInt32Array()   # province index -> day bucket
	var people := PackedInt32Array()      # i -> the manor's whole people
	var tax := PackedInt32Array()
	var strategic := PackedInt32Array()
	var civil := PackedInt32Array()
	var lost_strategic := PackedInt32Array()   # what hazards take of each pool (ManorEconomy.line_of)
	var lost_civil := PackedInt32Array()
	## i -> how many units of goods the manor ships in the month, every good
	## counted alike: the price input ManorPrice.value_of_line reads.
	var units := PackedInt32Array()
	var keys: Dictionary = {}             # code -> key computed under
	var sums: Dictionary[String, MonthYield] = {}   # by province
	var realm_sig := ""
	var realm: RealmMonth = null

	## One that knows the same and forgets by itself.
	func twin() -> Cache:
		var out := Cache.new()
		for shared: String in ["repo_id", "annex_sig", "cells", "index", "province_codes", "province_range", "bucket_of", "realm_sig", "realm"]:
			out.set(shared, get(shared))
		out.people = people.duplicate()
		out.tax = tax.duplicate()
		out.strategic = strategic.duplicate()
		out.civil = civil.duplicate()
		out.lost_strategic = lost_strategic.duplicate()
		out.lost_civil = lost_civil.duplicate()
		out.units = units.duplicate()
		out.keys = keys.duplicate()
		out.sums = sums.duplicate()
		return out

## The month of the player's realm: every province it holds, those the crown controls
## apart, and the tax of every manor there by the house that holds it now
## (MapManors.owner_of). A manor a foe holds by arms (MapManors.foe_town_of) is in none of them. What the
## crown's own taken land abroad gives (HeldLand) stands apart in `taken`, its tax the crown's house's too.
class RealmMonth extends RefCounted:
	var whole := MonthYield.new()
	var crown := MonthYield.new()
	var taken := MonthYield.new()
	var provinces: Dictionary[String, MonthYield] = {}
	var tax_by_house: Dictionary[String, int] = {}

## The month by the purse it goes to: the lord's, the crown's, and each house's of the realm.
class PurseSplit extends RefCounted:
	var lord := MonthYield.new()
	var crown := MonthYield.new()
	## What an empty Steward's seat loses of the tax: already off `lord.tax` and `crown.tax`.
	var lord_uncounted := 0
	var crown_uncounted := 0
	var houses: Dictionary[String, HouseContract.Month] = {}

## Provinces recomputed in this process: a test and bench seam, never read by
## the simulation (compare before and after).
static var compute_count := 0

## The state's cache, its manors indexed province-major: once per repository
## and set of annexations. `state` may be null (no annexations, nothing kept).
static func layout(repo: DataRepository, state: GameState) -> Cache:
	var bucket := StateCache.of(state, &"realm_economy")
	var c: Cache = bucket.get("cache", null)
	var sig := 0 if state == null else state.land.manors_revision
	if c != null and c.repo_id == repo.get_instance_id() and c.annex_sig == sig and not c.cells.is_empty():
		return c
	c = Cache.new()
	bucket["cache"] = c
	c.repo_id = repo.get_instance_id()
	c.annex_sig = sig
	var codes: Array = []
	for code: String in repo.provinces:
		if not LandMap.land(repo, state).manors_of(code).is_empty():
			codes.append(code)
	codes.sort()
	for code: String in codes:
		var start := c.cells.size()
		for id: int in LandMap.land(repo, state).manors_of(code):
			c.index[id] = c.cells.size()
			c.cells.append(id)
		c.province_range[code] = [start, c.cells.size()]
		c.province_codes.append(code)
	c.people.resize(c.cells.size())
	c.tax.resize(c.cells.size())
	c.strategic.resize(c.cells.size())
	c.civil.resize(c.cells.size())
	c.lost_strategic.resize(c.cells.size())
	c.lost_civil.resize(c.cells.size())
	c.units.resize(c.cells.size())
	_assign_buckets(c)
	return c

## For a look at how the month would be (LawAhead): until `put_back`, what is worked out for `state` or for a transaction's
## work on it is kept beside the month as it is, which would else have to be worked out anew. Returns that month.
static func set_aside(state: GameState) -> Cache:
	var bucket := StateCache.of(state, &"realm_economy")
	var kept: Cache = bucket.get("cache", null)
	if kept != null:
		bucket["cache"] = kept.twin()
	return kept


static func put_back(state: GameState, kept: Cache) -> void:
	if kept != null:
		StateCache.of(state, &"realm_economy")["cache"] = kept


## The day bucket of every province: the heaviest province goes into the
## lightest bucket, so no day of the month carries much more than the mean
## (1/DAYS_PER_TICK of the pack's manors). Pure pack data, fixed order.
static func _assign_buckets(c: Cache) -> void:
	var order: Array[int] = []
	for pi in c.province_codes.size():
		order.append(pi)
	# Heaviest first; ties by province index ascending, so the order is one
	# order on every machine.
	order.sort_custom(func(a: int, b: int) -> bool:
		var wa := _manor_count(c, a)
		var wb := _manor_count(c, b)
		return wa > wb if wa != wb else a < b)
	var bucket_load := PackedInt32Array()
	bucket_load.resize(Calendar.DAYS_PER_TICK)
	c.bucket_of = PackedInt32Array()
	c.bucket_of.resize(c.province_codes.size())
	for pi: int in order:
		var best := 0
		for b in bucket_load.size():
			if bucket_load[b] < bucket_load[best]:
				best = b
		c.bucket_of[pi] = best
		bucket_load[best] += _manor_count(c, pi)

static func _manor_count(c: Cache, province_index: int) -> int:
	var r: Array = c.province_range[c.province_codes[province_index]]
	return int(r[1]) - int(r[0])


## Everything a province's lines depend on, as one string.
static func province_key(repo: DataRepository, state: GameState, code: String) -> String:
	var parts := PackedStringArray()
	parts.append(str(state.tick))
	# the tax and tariff in force HERE (laws): a
	# courier's arrival recomputes his province alone
	var rates := ManorEconomy.rates_of(repo, state, code)
	parts.append(str(rates.x))
	parts.append(str(rates.y))
	parts.append(str(WorldFigures.whole(repo, state, "economy.provinces.%s.rural_population" % code)))
	parts.append(str(WorldFigures.whole(repo, state, "economy.provinces.%s.urban_population" % code)))
	if state.land.province(code).road != Place.NONE:   # its crown manors pay more (ProvinceRoads)
		parts.append("road")
	for id: int in state.land.manors_of(code):
		var here := state.land.manor(id)
		if here.house != "":
			parts.append("o%d=%s" % [id, here.house])
		if not here.buildings.is_empty():
			parts.append("b%d=%s" % [id, here.buildings])
		if here.focus != "":
			parts.append("f%d=%s,%d" % [id, here.focus, here.focus_since])
		# An idle building makes and eats nothing: its line moves.
		if not here.idle.is_empty():
			parts.append("i%d=%s" % [id, here.idle])
		# A hazard there may cut its yield (Hazards.yield_permille): the
		# tick above catches one ending, this one beginning.
		var hazards := Hazards.at_cell(state, id)
		if not hazards.is_empty():
			parts.append("h%d=%s" % [id, ",".join(hazards)])
	return "|".join(parts)

## `key`: the province's, from a caller that has just worked it out.
static func recompute_province(repo: DataRepository, state: GameState, code: String, key := "") -> void:
	var c := layout(repo, state)
	compute_count += 1
	var r: Array = c.province_range[code]
	var sum := MonthYield.new()
	var rates := ManorEconomy.rates_of(repo, state, code)
	var people := MapManors.people_table(repo, state, code)
	for i in range(int(r[0]), int(r[1])):
		var line := ManorEconomy.line_of(repo, state, c.cells[i], state.tick, rates, int(people.get(c.cells[i], 0)))
		c.people[i] = int(line["people"])
		c.tax[i] = int(line["tax"])
		c.strategic[i] = int(line["strategic"])
		c.civil[i] = int(line["civil"])
		c.lost_strategic[i] = int(line["lost_strategic"])
		c.lost_civil[i] = int(line["lost_civil"])
		c.units[i] = 0
		for good: String in (line["units"] as Dictionary):
			c.units[i] += int((line["units"] as Dictionary)[good])
		sum.add(MonthYield.new(c.tax[i], c.strategic[i], c.civil[i], c.lost_strategic[i], c.lost_civil[i]))
	c.sums[code] = sum
	c.keys[code] = key if key != "" else province_key(repo, state, code)

## A province's month, current: recomputed when its key moved.
static func province(repo: DataRepository, state: GameState, code: String) -> MonthYield:
	var c := layout(repo, state)
	if not c.province_range.has(code):
		return MonthYield.new()
	var key := province_key(repo, state, code)
	if String(c.keys.get(code, "")) != key:
		recompute_province(repo, state, code, key)
	return c.sums[code]

## A manor's cached line, current.
static func line_of(repo: DataRepository, state: GameState, cell: int) -> Dictionary:
	province(repo, state, state.land.province_of(cell))
	var c := layout(repo, state)
	if not c.index.has(cell):
		return {"people": 0, "tax": 0, "strategic": 0, "civil": 0, "units": 0}
	var i: int = c.index[cell]
	return {"people": c.people[i], "tax": c.tax[i], "strategic": c.strategic[i],
		"civil": c.civil[i], "units": c.units[i]}

## Every manor of a province at once: cell -> {people, tax, strategic,
## civil, units}. The province's key is checked ONCE and the answers come
## off the columnar arrays, so a table of a thousand rows (the Manor
## Master) costs one key build, not one per row.
static func lines_of_province(repo: DataRepository, state: GameState, code: String) -> Dictionary:
	var c := layout(repo, state)
	if not c.province_range.has(code):
		return {}
	province(repo, state, code)
	var out: Dictionary = {}
	var r: Array = c.province_range[code]
	for i in range(int(r[0]), int(r[1])):
		out[c.cells[i]] = {"people": c.people[i], "tax": c.tax[i], "strategic": c.strategic[i],
			"civil": c.civil[i], "units": c.units[i]}
	return out

## The month of many manors at once: cell -> {people, tax, strategic,
## civil, units}.
## The cells are grouped by province first, so each province's key is built
## and compared ONCE however the caller ordered them — a table of a thousand
## rows must never go through `line_of` per row, which is O(the province's
## manors) each time. Cells that are no manor are left out.
static func lines_table(repo: DataRepository, state: GameState, cells: Array) -> Dictionary:
	var c := layout(repo, state)
	var by_province: Dictionary = {}
	for cell: int in cells:
		var code := state.land.province_of(cell)
		if code == "" or not c.province_range.has(code):
			continue
		if not by_province.has(code):
			by_province[code] = []
		(by_province[code] as Array).append(cell)
	var out: Dictionary = {}
	for code: String in by_province:
		var lines := lines_of_province(repo, state, code)
		for cell: int in by_province[code]:
			if lines.has(cell):
				out[cell] = lines[cell]
	return out

## The month's tax alone: cell -> whole gold.
static func tax_table(repo: DataRepository, state: GameState, cells: Array) -> Dictionary:
	var out: Dictionary = {}
	var lines := lines_table(repo, state, cells)
	for cell: int in lines:
		out[cell] = int((lines[cell] as Dictionary)["tax"])
	return out

## What the realm's answer depends on, cheaply: the dictionaries that hold
## only what moved hash in C++ — ownership included, so a conquest that
## moves no manor and touches no ledger figure still turns the signature;
## the laws in force too, so a courier's arrival turns it.
static func realm_signature(state: GameState) -> String:
	return "%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d" % [state.tick, state.country.hazards_revision, state.land.houses_revision,
		state.land.yields_revision, state.land.roads_revision,
		state.world.hash(), state.land.people_revision,
		state.land.tree_revision, StateRecord.revision_of_list(state.country.law_in_force.values()),
		Occupation.key_of(state), HeldLand.key_of(state)]

## Whether realm() (and so purses()) would answer from its cache: the realm
## is cut for this state and none of its provinces has gone stale since — a
## UI that can wait asks this before a read that would recompute (the
## first read after a month's settlement costs ~9 ms).
static func is_warm(repo: DataRepository, state: GameState) -> bool:
	var c: Cache = StateCache.of(state, &"realm_economy").get("cache", null)
	return c != null and repo.get_instance_id() == c.repo_id and c.realm != null \
		and realm_signature(state) == c.realm_sig


## The month of the player's realm (live ownership).
static func realm(repo: DataRepository, state: GameState) -> RealmMonth:
	var c := layout(repo, state)
	var sig := realm_signature(state)
	if sig == c.realm_sig and c.realm != null:
		return c.realm
	var mine := MapManors.controlled_provinces(repo, state)
	var out := RealmMonth.new()
	var codes: Array = Array(state.land.provinces_of(repo.resolve_realm("player_realm")))
	codes.sort()
	for code: String in codes:
		if not c.province_range.has(code):
			continue
		var p := province_rent(repo, state, code, out.tax_by_house)
		out.provinces[code] = p
		out.whole.add(p)
		if code in mine:
			out.crown.add(p)
	for town in HeldLand.crowns_towns(repo, state):
		out.taken.add(HeldLand.month_of(repo, state, town))
	if out.taken.tax > 0:
		var family := MapManors.crown(state)
		out.tax_by_house[family] = out.tax_by_house.get(family, 0) + out.taken.tax
	c.realm = out
	c.realm_sig = sig
	return out

## The rent of the province `code` this month: all its manors make but what a foe holds of them, their tax told in
## `tax_by_house` by the house that holds each. One province's part of realm(), for who asks them one at a time.
static func province_rent(repo: DataRepository, state: GameState, code: String,
		tax_by_house: Dictionary[String, int] = {}) -> MonthYield:
	var out := MonthYield.new()
	var c := layout(repo, state)
	if not c.province_range.has(code):
		return out
	province(repo, state, code)
	var r: Array = c.province_range[code]
	for i in range(int(r[0]), int(r[1])):
		if MapManors.foe_town_of(repo, state, c.cells[i]) != "":
			continue
		var family := MapManors.owner_of(repo, state, c.cells[i])
		tax_by_house[family] = tax_by_house.get(family, 0) + c.tax[i]
		out.add(MonthYield.new(c.tax[i], c.strategic[i], c.civil[i], c.lost_strategic[i], c.lost_civil[i]))
	return out


## What a province of the realm gives it this month (province_rent), as realm() keeps it.
static func realm_province(repo: DataRepository, state: GameState, code: String) -> MonthYield:
	return realm(repo, state).provinces.get(code, MonthYield.new())

## The month's tax of the manors a family holds in the realm, 0 for one that holds none.
static func tax_of_house(repo: DataRepository, state: GameState, family: String) -> int:
	return realm(repo, state).tax_by_house.get(family, 0)

## The month split by PURSE. Tax goes to the house that holds each manor:
## the crown's house's manors pay the LORD's purse in full, and every other
## house of the realm (HouseContract.houses) owes the crown its dues
## (HouseContract.month), which make up the crown treasury's tax; what an
## enemy holds pays nobody. Strategic and civil goods split by who controls the province: the
## provinces the crown controls in full to the lord, crown_share_permille of
## the rest to the crown; a manor a foe holds by occupation (MapManors.foe_town_of)
## counts in neither, and what the crown's own taken land abroad gives is the lord's.
## Whole gold; the settlement and the top bar both read it here, so they never
## disagree. A house with no record reads as a purse of 0 and its regard from
## opinion alone; a read never seeds.
static func purses(repo: DataRepository, state: GameState) -> PurseSplit:
	var month := realm(repo, state)
	var share := repo.bal("crown_share_permille") / 1000.0
	var out := PurseSplit.new()
	out.lord.tax = month.tax_by_house.get(MapManors.crown(state), 0)
	var regards := HouseContract.regards(repo, state, HouseContract.houses(repo, state))
	var obstructing := FactionSystem.obstructing(repo, state)
	for family: String in regards:
		var m := HouseContract.month(repo, month.tax_by_house.get(family, 0),
			HouseContract.purse_of(state, family), regards[family],
			obstructing[family].dues_withheld_permille if obstructing.has(family) else 0)
		out.houses[family] = m
		out.crown.tax += m.paid
	var lost := -int(EmptySeats.vacancy_cost(repo, state, "tax_income"))
	@warning_ignore("integer_division")  # whole gold
	out.lord_uncounted = out.lord.tax * lost / 100
	@warning_ignore("integer_division")
	out.crown_uncounted = out.crown.tax * lost / 100
	out.lord.tax -= out.lord_uncounted
	out.crown.tax -= out.crown_uncounted
	out.lord.strategic = month.crown.strategic + month.taken.strategic
	out.lord.civil = month.crown.civil + month.taken.civil
	out.crown.strategic = int(roundf(share * float(month.whole.strategic - month.crown.strategic)))
	out.crown.civil = int(roundf(share * float(month.whole.civil - month.crown.civil)))
	return out

## The day's bucket: recompute the stale provinces whose index falls on
## today. Returns how many were recomputed.
static func step_day(repo: DataRepository, state: GameState) -> int:
	var c := layout(repo, state)
	var n := 0
	var bucket := (state.day - 1) % Calendar.DAYS_PER_TICK
	for pi: int in c.province_codes.size():
		if c.bucket_of[pi] != bucket:
			continue
		var code := c.province_codes[pi]
		var key := province_key(repo, state, code)
		if String(c.keys.get(code, "")) != key:
			recompute_province(repo, state, code, key)
			n += 1
	return n

## Every province from scratch, no cache, by code.
static func recompute_all(repo: DataRepository, state: GameState) -> Dictionary[String, MonthYield]:
	var c := layout(repo, state)
	var out: Dictionary[String, MonthYield] = {}
	for code: String in c.province_codes:
		var r: Array = c.province_range[code]
		var sum := MonthYield.new()
		var rates := ManorEconomy.rates_of(repo, state, code)
		for i in range(int(r[0]), int(r[1])):
			var line := ManorEconomy.line_of(repo, state, c.cells[i], state.tick, rates)
			sum.add(MonthYield.new(int(line["tax"]), int(line["strategic"]), int(line["civil"]),
				int(line["lost_strategic"]), int(line["lost_civil"])))
		out[code] = sum
	return out

## The provinces whose cached sum differs from a fresh one:
## [{province, cached, fresh}]. Empty is the only right answer.
static func check_full(repo: DataRepository, state: GameState) -> Array:
	var fresh := recompute_all(repo, state)
	var c := layout(repo, state)
	var out: Array = []
	for code: String in c.province_codes:
		var cached := province(repo, state, code)
		if not cached.same_as(fresh[code]):
			out.append({"province": code, "cached": cached, "fresh": fresh[code]})
	return out

## The one number the military reads as the army's capacity and reach.
static func strategic_stock(state: GameState) -> int:
	return int(state.realm.strategic)


## A province's people: rural plus urban, the figures `RealmEconomy.court_people`
## sums. The weight of `weighted_number` and of the one-shots' shares.
static func people_of(repo: DataRepository, state: GameState, code: String) -> int:
	var land := LandMap.land(repo, state)   # the land holds both fields
	return maxi(land.people_of(code, "rural_population"), 0) + maxi(land.people_of(code, "urban_population"), 0)


## The in-force numbers of the realm's provinces weighted by each province's
## people (rural plus urban, the figures `RealmEconomy.court_people` sums).
## With no people anywhere, what a place with no entry reads (the default;
## the metric with no law state).
static func weighted_number(repo: DataRepository, state: GameState, law: String) -> float:
	var weighted := 0
	var people := 0
	for code: String in state.land.provinces_of(repo.resolve_realm("player_realm")):
		var here := people_of(repo, state, code)
		weighted += here * LawSystem.number(repo, state, law, code)
		people += here
	if people == 0:
		return float(LawSystem.number(repo, state, law, ""))
	return float(weighted) / float(people)


## What the tax in force adds to the realm's unrest in a month, less what the villages forget in one: the
## rate each province pays, weighted by its people, and not the decree still on the road.
static func tax_unrest(repo: DataRepository, state: GameState) -> float:
	return (weighted_number(repo, state, "tax_rate") - repo.bal("unrest_tax_pivot")) * repo.bal("unrest_tax_pressure") \
		- repo.bal("unrest_decay")


## The people of the provinces the crown controls — the mouths the court's
## ration feeds and the harvest is counted by. Also read by the LEDGER.
static func court_people(repo: DataRepository, state: GameState) -> int:
	var people := 0
	for code: String in MapManors.controlled_provinces(repo, state):
		people += WorldFigures.whole(repo, state, "economy.provinces.%s.rural_population" % code)
		people += WorldFigures.whole(repo, state, "economy.provinces.%s.urban_population" % code)
	return people


## The province the court sits in, whose grain law rations its table: the
## realm's capital's province while the realm holds it, else the crown's
## home province (MapManors.home_province).
static func court_province(repo: DataRepository, state: GameState) -> String:
	var realm := repo.resolve_realm("player_realm")
	var capital := repo.capital_of(realm)
	if capital != null and state.land.realm_of_town(capital.code) == realm:
		return state.land.province_of_town(capital.code)
	return MapManors.home_province(repo, state)


## The court's ration of civil goods this month, halved while the grain law
## in force where the court sits is `ration` (`market` and `release` feed it
## in full). Whole gold (invariant 11).
static func ration_of(repo: DataRepository, state: GameState) -> int:
	return ration_under(repo, state, LawSystem.value(repo, state, "grain_ration", court_province(repo, state)))


## The same, were `grain_law` in force there.
static func ration_under(repo: DataRepository, state: GameState, grain_law: String) -> int:
	var ration := int(roundf(float(court_people(repo, state)) / 1000.0 * repo.bal("ration_gold_per_1000")))
	if grain_law == "ration":
		@warning_ignore("integer_division")  # whole gold (invariant 11)
		ration = ration / 2
	return ration


## What the seated ministers draw from the treasury a month.
static func salaries(repo: DataRepository, state: GameState) -> int:
	var out := 0
	for seat: String in state.people.council:
		out += repo.seats[seat].salary_gold if repo.seats.has(seat) else 0
	return out
