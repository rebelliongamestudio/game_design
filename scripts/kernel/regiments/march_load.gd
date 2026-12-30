class_name MarchLoad
extends RefCounted
## One row of the march confirm, read only: a carried load of
## data/army/army_carry_loads.csv and what it means for this march. The column
## arrives after the courier's ride and the march at that load's pace along its
## route. It sets out with the full load when it stands in a realm town (the town
## tops it up, SupplyLines), else with what it holds now, and the realm's towns on the way
## top it up again (TownsOnTheWay.Ahead); a supply line is not counted.

## The load: the days its train is packed for.
var days := 0
## Its name in the table (a message, or the table's own words).
var label: Variant = ""
var pace_permille := 1000
## Days until the column arrives, the courier's ride among them; MarchForecast.NEVER, and then `never` says why.
var arrive := 0
var never := {}
## Days of the march alone.
var march := 0
## The supplies the train holds, and the days they last.
var units := 0
var lasts := 0
## The days of supplies it sets out with.
var set_out := 0
## The days of the march it has nothing to eat.
var short := 0
## The towns on the way that feed it, in the order it passes them.
var fed_by: Array[String] = []


## One a load, in the table's order. `waypoints` in pack px. `beside`: the units that march with it, which share
## what the towns on the way have to give; itself may be among them.
static func of(repo: DataRepository, state: GameState, code: String, dest_px: Vector2,
		waypoints: Array, beside: Array = []) -> Array[MarchLoad]:
	var out: Array[MarchLoad] = []
	var reg := Units.row(repo, code, state)
	var entry := Units.record_or_start(repo, state, code)
	if reg == null or entry == null:
		return out
	var use := ArmyStores.supply_use(repo, reg, state)
	var ride := CourierSystem.eta_days(repo, state, CourierKind.ORDINARY, code) \
		if CourierSystem.carries_orders(reg) and not CourierSystem.needs_none(state, code) else 0
	var topped := SupplyLines.home_town(repo, state, code) != ""
	var held := entry.supplies
	var all_use := use
	for other: String in beside:
		if other != code:
			all_use += ArmyStores.supply_use(repo, Units.row(repo, other, state), state)
	for load in repo.army_carry_loads:
		var carried := MarchLoad.new()
		carried.days = load.days
		carried.label = load.named()
		carried.pace_permille = load.pace_permille
		var way: Array[Vector2i] = []
		carried.arrive = MarchForecast.arrival_days(repo, state, code, dest_px, Vector2(-1, -1), ride, waypoints, carried.days, way)
		carried.march = maxi(0, carried.arrive - ride)
		if carried.arrive == MarchForecast.NEVER:
			carried.never = MarchForecast.never_word(state, [code])
		@warning_ignore("integer_division")  # whole units, rounded UP as the town's top-up rounds them
		carried.units = (use * carried.days + Calendar.DAYS_PER_TICK - 1) / Calendar.DAYS_PER_TICK
		carried.lasts = ArmyStores.days_in_hand(carried.units, use)
		carried.set_out = ArmyStores.days_in_hand(carried.units if topped else held, use)
		if use > 0 and not reg.is_naval and carried.arrive != MarchForecast.NEVER:
			var fed := TownsOnTheWay.Ahead.of(repo, state, way, carried.units if topped else held, carried.units, use, all_use)
			carried.short = fed.short
			carried.fed_by = fed.towns
		out.append(carried)
	return out


## The rows of a march drawn for SEVERAL regiments, `per` code -> its rows
## (`of`): one a load. The regiments' own rows say each, and are left as they are.
static func together(per: Dictionary) -> Array[MarchLoad]:
	var codes: Array = per.keys()
	codes.sort()
	var out: Array[MarchLoad] = []
	for code: String in codes:
		var rows: Array[MarchLoad] = per[code]
		for i in rows.size():
			if i < out.size():
				out[i] = out[i].with(rows[i])
			else:
				out.append(rows[i])
	return out


## This load carried by two: the LAST of them to arrive, the trains' supplies
## summed, the worst shortfall, every town that feeds either.
func with(other: MarchLoad) -> MarchLoad:
	var both := MarchLoad.new()
	both.days = days
	both.label = label
	both.pace_permille = pace_permille
	both.never = never if not never.is_empty() else other.never
	both.arrive = maxi(arrive, other.arrive) if both.never.is_empty() else MarchForecast.NEVER
	both.march = maxi(march, other.march)
	both.units = units + other.units
	both.lasts = mini(lasts, other.lasts)
	both.set_out = mini(set_out, other.set_out)
	both.short = maxi(short, other.short)
	both.fed_by = fed_by.duplicate()
	both.fed_by.append_array(other.fed_by.filter(func(town: String) -> bool: return not town in fed_by))
	return both
