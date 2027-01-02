class_name ManorEconomy
extends RefCounted
## A manor's MONTH in whole gold: tax, the tariff its
## town pays, and the goods it makes — its chief good, its buildings' and
## its settlement's lines — each rounded to whole units and valued at
## goods_economy.csv prices into the strategic or the civil pool. THE ONLY
## ROUNDING IN THE ECONOMY HAPPENS HERE; provinces and the realm are sums.
## Nothing is stored: a line is a pure function of the pack, the state's
## buildings, focus and ledger figures, and the tick. Iteration is by good
## code, ascending, so a line is the same integers on every machine.

## A good's growth index at a tick, per mille: 1000 at tick 0, compounding
## growth_permille a month in INTEGERS (next = round(prev x (1000 + g) /
## 1000)), tabulated once per good as ticks pass. Integer, so a save ticks
## to the same numbers on every machine (invariant 2).
static func _growth_index(repo: DataRepository, good: String, tick: int) -> int:
	var kept := repo.derived_cache.bucket(&"manor_economy")   # good -> its growth, tick by tick
	var table: PackedInt32Array = kept.get(good, PackedInt32Array([1000]))
	if table.size() > tick:
		return table[maxi(tick, 0)]
	var g := repo.goods_economy_of(good).growth_permille
	while table.size() <= tick:
		var prev := table[table.size() - 1]
		@warning_ignore("integer_division")  # whole per-mille, rounded half up (invariant 11)
		table.append((prev * (1000 + g) + 500) / 1000)
	kept[good] = table
	return table[tick]

## A manor's month: `lost_*` is what hazards take from its chief good.
class Line:
	extends MonthYield
	var people := 0
	var tariff := 0                               ## of the tax, its town's tariff
	var road := 0                                 ## of the tax, what the road in its province adds
	var units: Dictionary[String, int] = {}       ## by good, what is left when its buildings have eaten
	var fed: Dictionary[String, Dictionary] = {}  ## working input building -> {good: the manor's own units it ate}


## What a manor's chief good yields in a month.
class Chief:
	extends RefCounted
	var good := ""
	var units := 0
	var lost := 0   ## the units a hazard took


## What the chief good yields this month: people / 1000 x
## yield_per_1000 x land value x the settling-in ramp x (1 + the buildings'
## output bonus) x growth x the hazards' yield there (Hazards._yield_permille),
## rounded; none for land that works nothing.
## For a chief good it might be set to, `works` names that
## good and `settled` says how far it has settled in. `yields`: what its buildings add
## (ManorBuildings.yields_of), from a caller that has it.
static func focus_units(repo: DataRepository, state: GameState, cell: int, people: int,
		tick: int, works := "", settled := 1.0, yields: BuildingRule.Yield = null) -> Chief:
	var out := Chief.new()
	var code := works if works != "" else ManorFocus.focus_of(repo, state, cell)
	var focus: FocusRule = repo.manor_focus.get(code)
	if focus == null:
		return out
	var good := focus.good_code
	if yields == null:
		yields = ManorBuildings.yields_of(repo, state, cell)
	var exact := float(people) / 1000.0 * focus.yield_per_1000 \
		* MapManors.land_value_of(repo, cell) \
		* (settled if works != "" else ManorFocus.focus_ramp(repo, state, cell)) \
		* (1.0 + yields.output) \
		* float(_growth_index(repo, good, tick)) / 1000.0
	var unharmed := int(roundf(exact))
	if state != null:
		exact *= float(Hazards._yield_permille(repo, state, cell, good)) / 1000.0
	out.good = good
	out.units = int(roundf(exact))
	out.lost = maxi(unharmed - out.units, 0)
	return out

## The tax and tariff rates in force in a province, (tax, tariff): each the
## law's value there (`LawSystem.value`), so a province pays at what its
## last courier brought and an annexed one at the default. Ranges are
## whole, so the rates are ints. A bare repository with neither the law nor
## the metric reads tax_rate_base and no tariff. Resolve it ONCE per
## province and pass it to line_of for every manor of it
## (RealmEconomy._recompute_province).
static func rates_of(repo: DataRepository, state: GameState, province: String) -> Vector2i:
	var tax := LawSystem.value(repo, state, "tax_rate", province)
	var tariff := LawSystem.value(repo, state, "tariff_rate", province)
	return Vector2i(int(tax) if tax.is_valid_int() else int(repo.bal("tax_rate_base")),
		int(tariff) if tariff.is_valid_int() else 0)

## A manor's tax before its town's tariff, whole gold: people / 1000 x manor_tax_per_1000 x tax_rate /
## tax_rate_base x (1 + Σ the buildings' tax + `more`).
static func __tax(repo: DataRepository, yields: BuildingRule.Yield, people: int, rates: Vector2i, more: float) -> int:
	return int(roundf(float(people) / 1000.0 * repo.bal("manor_tax_per_1000")
		* float(rates.x) / repo.bal("tax_rate_base")
		* (1.0 + yields.tax + more)))


## The whole gold a month that a road in its province adds to a crown manor's tax, whether or not one
## stands there (ProvinceRoads).
static func _road_tax(repo: DataRepository, state: GameState, cell: int, people: int, rates: Vector2i) -> int:
	var yields := ManorBuildings.yields_of(repo, state, cell)
	return __tax(repo, yields, people, rates, repo.bal("road_tax_bonus")) - __tax(repo, yields, people, rates, 0.0)


## The manor's month.
## `tax` INCLUDES the tariff and what the province's road adds to a manor of the crown
## (both are also given on their own for the card). tariff = round(town goods' gold x
## tariff_rate x tariff_per_sales_tax / 100); a town's lines are the pack's
## production rows for its burg, each x growth x (1 + Σ their output).
## The rates are the manor's province's in force (`rates_of`); a caller that
## walks a province's manors passes them as `rates`, resolved once, and each
## manor's `people` from the province's table (MapManors.people_table). `works` and `settled` as in focus_units.
static func line_of(repo: DataRepository, state: GameState, cell: int, tick: int,
		rates := Vector2i(-1, -1), people := -1, works := "", settled := 1.0) -> Line:
	if rates.x < 0:
		rates = rates_of(repo, state, LandMap.land(repo, state).province_of(cell))
	if people < 0:
		people = MapManors.people_of(repo, state, cell)
	# asked once: a month walks every manor, and most have no building
	var standing: Array = ManorBuildings.buildings_of(state, cell)
	var yields := BuildingRule.Yield.new() if standing.is_empty() else ManorBuildings.yields_of(repo, state, cell)
	var tax := __tax(repo, yields, people, rates, 0.0)
	var road := 0
	if state != null and not state.land.roads.is_empty() \
			and ProvinceRoads.stands(state, state.land.province_of(cell)) and MapManors.is_crowns(repo, state, cell):
		road = _road_tax(repo, state, cell, people, rates)
	var units: Dictionary[String, int] = {}
	var f := focus_units(repo, state, cell, people, tick, works, settled, yields)
	if f.units > 0:
		units[f.good] = f.units
	var made := {} if standing.is_empty() else ManorBuildings._building_output_of(repo, state, cell)
	var made_codes: Array = made.keys()
	made_codes.sort()
	for good: String in made_codes:
		var u := int(roundf(float(made[good]) * float(_growth_index(repo, good, tick)) / 1000.0))
		if u > 0:
			units[good] = int(units.get(good, 0)) + u
	var out_bonus := 1.0 + yields.output
	var town := MapEconomy._made_at(repo, cell)
	var town_codes: Array = town.keys()
	town_codes.sort()
	var town_gold := 0
	for good: String in town_codes:
		var u := int(roundf(float(town[good]) * float(_growth_index(repo, good, tick)) / 1000.0 * out_bonus))
		if u <= 0:
			continue
		units[good] = int(units.get(good, 0)) + u
		town_gold += repo.goods_economy_of(good).worth_of(u)
	var tariff := 0
	if town_gold > 0:
		tariff = int(roundf(float(town_gold) * float(rates.y)
			* repo.bal("tariff_per_sales_tax") / 100.0))
	# Buildings eat: each standing, working input building is fed from this
	# manor's own units first — so the pools below count only what is left,
	# and a forge's own iron is not sold as well as eaten; what it still
	# needs the lord's stores sell it at the month's end (IndustrySystem).
	# Buildings in code order, inputs in file order: one order on every
	# machine.
	var fed: Dictionary[String, Dictionary] = {}
	standing.sort()
	for code: String in standing:
		if ManorBuildings.is_idle(state, cell, code) or not IndustrySystem._eats(repo, code):
			continue
		var eaten: Dictionary = {}
		for inp in repo.manor_buildings[code].inputs:
			var good := inp.good
			var own := mini(int(units.get(good, 0)), inp.units)
			if own > 0:
				units[good] = int(units[good]) - own
				if int(units[good]) == 0:
					units.erase(good)
			eaten[good] = own
		fed[code] = eaten
	var strategic := 0
	var civil := 0
	var codes: Array = units.keys()
	codes.sort()
	for good: String in codes:
		var ge := repo.goods_economy_of(good)
		var gold := ge.worth_of(int(units[good]))
		if ge.pool == "strategic":
			strategic += gold
		else:
			civil += gold
	var out := Line.new(tax + road + tariff, strategic, civil)
	out.people = people
	out.tariff = tariff
	out.road = road
	out.units = units
	out.fed = fed
	if f.lost > 0:
		var chief := repo.goods_economy_of(f.good)
		if chief.pool == "strategic":
			out.lost_strategic = chief.worth_of(f.lost)
		else:
			out.lost_civil = chief.worth_of(f.lost)
	return out
